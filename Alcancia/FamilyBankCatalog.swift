#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import CryptoKit
  import Foundation

  @MainActor
  struct FamilyBankCatalog {
    struct Snapshot {
      var banks: [FamilyBank] = []
      var members: [FamilySharingStore.ConfirmedMember] = []
      var memberPhotos: [String: Data]? = nil
      var sharedPhotos: [String: Data]? = nil
      var portraitStatus: String? = nil
      var ownerBankID: String? = nil
      var ledgerGeneration: Int? = nil
      var contributionGrant: String? = nil
    }

    struct Contribution: Codable, Equatable {
      let bankID: String
      let grant: String
      let generation: Int
      let movement: FamilyBank.Movement

      var isValid: Bool {
        movement.amount != 0 && (-100_000_000...100_000_000).contains(movement.amount)
          && !movement.concept.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
          && movement.concept.count <= 120
      }
    }

    typealias Failure = FamilyBank.Failure

    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    var expectedAccountKey: String? = nil
    var expectedGeneration: Int? = nil

    private func verifySession() async throws -> CKRecord.ID {
      try await verifiedSession().account
    }

    private func verifiedSession() async throws -> (account: CKRecord.ID, generation: Int) {
      try Task.checkCancellation()
      let session = try await store.verifyBankSessionState(family)
      guard expectedAccountKey == nil
        || expectedAccountKey == FamilySharingStore.ledgerKey(for: session.account)
      else { throw Failure.invalidAccess }
      guard expectedGeneration == nil || expectedGeneration == session.generation
      else { throw Failure.invalidAccess }
      try Task.checkCancellation()
      return session
    }

    private var database: CKDatabase {
      family.isOwner ? store.container.privateCloudDatabase : store.container.sharedCloudDatabase
    }

    private let inboxSuffix = "-expenses"

    private var zonePrefix: String { "FamilyBank-" + family.familyID.uuidString + "-" }

    static func memberKey(_ user: CKRecord.ID, familyID: UUID) -> String {
      let value = "\(familyID.uuidString):\(user.recordName)"
      return SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func load(
      showReadable: (Snapshot) -> Void, showPersonal: (FamilyBank, Int) -> Void
    ) async throws -> Snapshot {
      let session = try await verifiedSession()
      let account = session.account
      var checkedCatalog = self
      checkedCatalog.expectedGeneration = session.generation
      guard family.isOwner else {
        async let grant = store.contributionGrant(for: account, in: family)
        var snapshot = try await checkedCatalog.loadMemberBanks(account: account) { bank in
          showPersonal(bank, session.generation)
        } showAuthorized: {
          showReadable(.init(banks: $0, ledgerGeneration: session.generation))
        }
        snapshot.contributionGrant = try await grant
        snapshot.ledgerGeneration = session.generation
        return snapshot
      }

      async let familyMembers = store.confirmedMembers(in: family)
      async let currentZones = zones()
      let (members, knownZones) = try await (familyMembers, currentZones)
      async let legacy = store.legacyBankMember(in: family, among: members)
      let ownerKey = Self.memberKey(account, familyID: family.familyID)
      let activeKeys = Set(members.map { Self.memberKey($0.id, familyID: family.familyID) })
        .union([ownerKey])
      let currentBanks = try await readBanks(in: knownZones)
      let readable = currentBanks.values.filter { bank in
        bank.personalOwner.map { activeKeys.contains($0) } ?? true
      }
      let visibleBanks = sorted(readable)
      async let sharedPhotos = readSharedPhotos(in: visibleBanks, author: account)
      showReadable(.init(
        banks: visibleBanks, members: members, ownerBankID: ownerKey,
        ledgerGeneration: session.generation))
      for bank in visibleBanks where bank.personalOwner == nil {
        try Task.checkCancellation()
        if let currentShare = try await share(in: zoneID(bank.id)),
          currentShare.currentUserParticipant?.role == .owner
        {
          let recipients = readOnlyRecipients(in: currentShare).filter {
            activeKeys.contains(Self.memberKey($0, familyID: family.familyID))
          }
          try await publishAccess(bankID: bank.id, share: currentShare, recipients: Array(recipients))
        }
      }

      let memberPhotos: [String: Data]?
      let portraitStatus: String
      do {
        let photos = try await readMemberPortraits(members, in: Set(knownZones))
        memberPhotos = photos
        portraitStatus = AppLanguage.format("Fotos de miembros recibidas: %lld.", photos.count)
      } catch {
        memberPhotos = nil
        if let cloud = error as? CKError {
          portraitStatus = AppLanguage.format("No se pudieron leer las fotos. Código iCloud %lld.", cloud.code.rawValue)
        } else {
          portraitStatus = AppLanguage.format("No se pudieron leer las fotos: %@", error.localizedDescription)
        }
      }
      let bankPhotos = await sharedPhotos
      showReadable(.init(
        banks: visibleBanks, members: members, memberPhotos: memberPhotos, sharedPhotos: bankPhotos,
        portraitStatus: portraitStatus, ownerBankID: ownerKey,
        ledgerGeneration: session.generation))

      if currentBanks[ownerKey] == nil { try await checkedCatalog.prepareOwnerBank(key: ownerKey) }
      let legacyMember = try await legacy
      for member in members {
        try Task.checkCancellation()
        let key = Self.memberKey(member.id, familyID: family.familyID)
        let bank = currentBanks[key] ?? FamilyBank(
          id: key, name: member.name, currency: "DOP", personalOwner: key, movements: [])
        if member.id != legacyMember {
          try await checkedCatalog.prepare(bank, recipients: [member.id])
        } else if !knownZones.contains(zoneID(key + inboxSuffix)),
          try await store.contributionGrant(for: member.id, in: family) == nil
        {
          continue
        }
        try await checkedCatalog.prepareExpenseInbox(key: key, member: member.id)
        try await checkedCatalog.applyMemberRequests(
          for: bank, member: member.id, generation: session.generation,
          existingBanks: currentBanks, contributionsOnly: member.id == legacyMember)
      }

      let refreshedZones = try await zones()
      let refreshedBanks = try await readBanks(in: refreshedZones)
      var banks: [FamilyBank] = []
      var sharedAccess: [String: Set<String>] = [:]
      for zone in refreshedZones {
        try Task.checkCancellation()
        let id = String(zone.zoneName.dropFirst(zonePrefix.count))
        if id.hasSuffix(inboxSuffix) {
          let key = String(id.dropLast(inboxSuffix.count))
          if !activeKeys.contains(key) { try await deleteZone(zone) }
          continue
        }
        guard let bank = refreshedBanks[id] else { continue }
        if let owner = bank.personalOwner, !activeKeys.contains(owner) {
          try await deleteZone(zone)
        } else {
          if let share = try await removeInactiveGuests(in: zone, activeKeys: activeKeys) {
            let approved = readOnlyRecipients(in: share)
            if bank.personalOwner == nil {
              sharedAccess[bank.id] = Set(approved.map { Self.memberKey($0, familyID: family.familyID) })
            } else {
              try await publishAccess(bankID: bank.id, share: share, recipients: Array(approved))
            }
          }
          banks.append(bank)
        }
      }

      let activeBanks = Set(banks.flatMap { [$0.id, $0.id + inboxSuffix] })
      for entry in try await accessRecords(for: nil) {
        try Task.checkCancellation()
        guard let key = entry["memberKey"] as? String,
          let id = entry["bankID"] as? String, activeKeys.contains(key), activeBanks.contains(id),
          sharedAccess[id]?.contains(key) != false
        else {
          _ = try await database.deleteRecord(withID: entry.recordID)
          continue
        }
      }
      _ = try await checkedCatalog.verifySession()
      return Snapshot(
        banks: sorted(banks), members: members, memberPhotos: memberPhotos,
        sharedPhotos: bankPhotos, portraitStatus: portraitStatus, ownerBankID: ownerKey,
        ledgerGeneration: session.generation)
    }

    struct PortraitAccessFailure: LocalizedError {
      let step: String
      let underlying: Error

      var errorDescription: String? {
        let detail: String
        if let cloud = underlying as? CKError {
          detail = AppLanguage.format("Código iCloud %lld.", cloud.code.rawValue)
        } else {
          detail = underlying.localizedDescription
        }
        return AppLanguage.text(step) + ". " + detail
      }
    }

    func submitMemberPortrait(
      _ thumbnail: Data, selectedAt: Date?
    ) async throws -> Bool {
      guard !family.isOwner, FamilyBankPortrait.accepts(thumbnail) else {
        throw PortraitAccessFailure(step: "Preparación de la foto", underlying: Failure.invalidAccess)
      }
      let account: CKRecord.ID
      do {
        account = try await verifySession()
      } catch {
        throw PortraitAccessFailure(step: "Comprobación de familia", underlying: error)
      }
      let key = Self.memberKey(account, familyID: family.familyID)

      let zone: CKRecordZone.ID
      do {
        zone = try await openMemberInbox(key: key, account: account)
      } catch {
        throw PortraitAccessFailure(step: "Acceso al buzón", underlying: error)
      }
      let version = selectedAt?.timeIntervalSince1970.bitPattern ?? 0
      let digest = SHA256.hash(data: thumbnail).map { String(format: "%02x", $0) }.joined()
      let recordID = CKRecord.ID(recordName: "ProfilePhoto-\(version)-\(digest)", zoneID: zone)
      if let previous = try await optionalRecord(recordID) {
        guard previous.recordType == "FamilyBankProfilePhoto",
          previous["thumbnail"] as? Data == thumbnail,
          previous["selectedAt"] as? Date == selectedAt
        else { throw PortraitAccessFailure(step: "Versión de la foto", underlying: Failure.invalidAccess) }
        return true
      }
      let record = CKRecord(recordType: "FamilyBankProfilePhoto", recordID: recordID)
      record["thumbnail"] = thumbnail
      record["selectedAt"] = selectedAt
      do {
        _ = try await save(record)
      } catch {
        throw PortraitAccessFailure(step: "Guardar foto en iCloud", underlying: error)
      }
      return true
    }

    private func readMemberPortraits(
      _ members: [FamilySharingStore.ConfirmedMember], in zones: Set<CKRecordZone.ID>
    ) async throws -> [String: Data] {
      var photos: [String: Data] = [:]
      for member in members {
        let key = Self.memberKey(member.id, familyID: family.familyID)
        let zone = zoneID(key + inboxSuffix)
        guard zones.contains(zone) else { continue }
        photos[key] = try await latestPortrait(in: zone, from: member.id)
      }
      return photos
    }

    private func latestPortrait(in zone: CKRecordZone.ID, from author: CKRecord.ID) async throws
      -> Data?
    {
      var token: CKServerChangeToken?
      var latest: (date: Date, created: Date, name: String, data: Data)?
      repeat {
        let page = try await database.recordZoneChanges(
          inZoneWith: zone, since: token, desiredKeys: ["thumbnail", "selectedAt"], resultsLimit: 100)
        for (id, result) in page.modificationResultsByID
          where id.recordName == "ProfilePhoto" || id.recordName.hasPrefix("ProfilePhoto-")
        {
          let record = try result.get().record
          guard record.recordType == "FamilyBankProfilePhoto",
            record.creatorUserRecordID == author, record.lastModifiedUserRecordID == author,
            let data = record["thumbnail"] as? Data, FamilyBankPortrait.accepts(data)
          else { continue }
          let created = record.creationDate ?? .distantPast
          let date = record["selectedAt"] as? Date
            ?? (id.recordName == "ProfilePhoto" ? record.modificationDate : nil) ?? .distantPast
          if let current = latest,
            (date, created, id.recordName) <= (current.date, current.created, current.name)
          { continue }
          latest = (date, created, id.recordName, data)
        }
        token = page.moreComing ? page.changeToken : nil
      } while token != nil
      return latest?.data
    }

    private func loadMemberBanks(
      account: CKRecord.ID, showPersonal: (FamilyBank) -> Void,
      showAuthorized: ([FamilyBank]) -> Void
    ) async throws -> Snapshot {
      let key = Self.memberKey(account, familyID: family.familyID)
      let personalZone = zoneID(key)
      async let linkedZones = memberBankLinks(for: key)
      async let acceptedShares = discoverSharedBanks()

      let personal = try? await confirmedBank(in: personalZone)
      var banks: [FamilyBank] = []
      var photoAuthors: [CKRecord.ID: (bankID: String, author: CKRecord.ID)] = [:]
      if let personal, personal.personalOwner == key {
        banks.append(personal)
        showPersonal(personal)
      }

      let discovered = await acceptedShares
      for (zone, bank) in discovered where bank.personalOwner == nil {
        banks.append(bank)
        photoAuthors[sharedPhotoID(zone)] = (bank.id, CKRecord.ID(recordName: zone.ownerName))
      }
      if !photoAuthors.isEmpty { showAuthorized(sorted(banks)) }

      let links: [CKRecordZone.ID: URL]
      do {
        links = try await linkedZones
      } catch {
        guard !discovered.isEmpty else { throw error }
        links = [:]
      }
      var knownIDs = Set(banks.map(\.id))
      let remainingLinks = links.filter { zone, _ in
        !knownIDs.contains(String(zone.zoneName.dropFirst(zonePrefix.count)))
      }
      for (zone, url) in remainingLinks {
        do {
          let share = try await acceptIfNeeded(url, zone: zone, account: account)
          guard let bank = try await readBank(in: zone), bank.personalOwner == nil || bank.personalOwner == key,
            knownIDs.insert(bank.id).inserted
          else { continue }
          banks.append(bank)
          if bank.personalOwner == key {
            showPersonal(bank)
          } else if share.recordID.zoneID == zone, zone.ownerName != CKCurrentUserDefaultName {
            photoAuthors[sharedPhotoID(zone)] = (bank.id, CKRecord.ID(recordName: zone.ownerName))
            showAuthorized(sorted(banks))
          }
        } catch let error as CKError where
          error.code == .permissionFailure || error.code == .unknownItem || error.code == .zoneNotFound
        {
          continue
        } catch Failure.invalidAccess {
          continue
        }
      }
      var photos: [String: Data]?
      if let results = try? await fetchRecords(Array(photoAuthors.keys)) {
        photos = [:]
        for (id, source) in photoAuthors {
          photos?[source.bankID] = readSharedPhoto(results[id], author: source.author)
        }
      }
      guard try await verifySession() == account else { throw Failure.invalidAccess }
      return Snapshot(banks: sorted(banks), sharedPhotos: photos)
    }

    private func discoverSharedBanks() async -> [CKRecordZone.ID: FamilyBank] {
      let candidates = (try? await zones())?.filter { zone in
        zone.ownerName == family.id.ownerName && zone.ownerName != CKCurrentUserDefaultName
          && UUID(uuidString: String(zone.zoneName.dropFirst(zonePrefix.count))) != nil
      } ?? []
      guard let records = try? await fetchRecords(candidates.flatMap { [bankRecordID($0), shareID($0)] })
      else { return [:] }
      var banks: [CKRecordZone.ID: FamilyBank] = [:]
      for zone in candidates {
        banks[zone] = try? confirmedBank(in: zone, records: records)
      }
      return banks
    }

    private func memberBankLinks(for key: String) async throws -> [CKRecordZone.ID: URL] {
      var links: [CKRecordZone.ID: URL] = [:]
      for record in try await accessRecords(for: key) {
        guard let bankID = record["bankID"] as? String, !bankID.hasSuffix(inboxSuffix),
          record.recordID == accessID(bankID: bankID, key: key),
          let link = record["shareLink"] as? String, let url = URL(string: link),
          url.scheme == "https", url.host == "www.icloud.com" || url.host == "icloud.com"
        else { continue }
        links[zoneID(bankID)] = url
      }
      return links
    }

    private func confirmedBank(in zone: CKRecordZone.ID) async throws -> FamilyBank? {
      let records = try await fetchRecords([bankRecordID(zone), shareID(zone)])
      return try confirmedBank(in: zone, records: records)
    }

    private func confirmedBank(
      in zone: CKRecordZone.ID, records: [CKRecord.ID: Result<CKRecord, any Error>]
    ) throws -> FamilyBank? {
      guard let share = try? records[shareID(zone)]?.get() as? CKShare, allowsRead(share),
        let record = try? records[bankRecordID(zone)]?.get()
      else { return nil }
      return try decodeBank(record, in: zone)
    }

    private func sorted(_ banks: [FamilyBank]) -> [FamilyBank] {
      banks.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

    private func sharedPhotoID(_ zone: CKRecordZone.ID) -> CKRecord.ID {
      CKRecord.ID(recordName: "SharedBankPhoto", zoneID: zone)
    }

    private func readSharedPhotos(in banks: [FamilyBank], author: CKRecord.ID) async
      -> [String: Data]?
    {
      let ids = banks.filter { $0.personalOwner == nil }.map(\.id)
      guard let records = try? await fetchRecords(ids.map { sharedPhotoID(zoneID($0)) })
      else { return nil }
      var photos: [String: Data] = [:]
      for id in ids {
        photos[id] = readSharedPhoto(records[sharedPhotoID(zoneID(id))], author: author)
      }
      return photos
    }

    private func readSharedPhoto(
      _ result: Result<CKRecord, any Error>?, author: CKRecord.ID
    ) -> Data? {
      guard let record = try? result?.get(), record.recordType == "FamilyBankProfilePhoto"
      else { return nil }
      var ownerNames: Set<String> = [author.recordName]
      if family.isOwner, record.recordID.zoneID.ownerName == CKCurrentUserDefaultName {
        ownerNames.insert(CKCurrentUserDefaultName)
      }
      guard let creator = record.creatorUserRecordID?.recordName,
        let editor = record.lastModifiedUserRecordID?.recordName,
        ownerNames.contains(creator), ownerNames.contains(editor),
        let photo = record["thumbnail"] as? Data, FamilyBankPortrait.accepts(photo)
      else { return nil }
      return photo
    }

    func saveSharedPhoto(_ photo: Data, bankID: String) async throws -> Data {
      guard family.isOwner, FamilyBankPortrait.accepts(photo) else { throw Failure.invalidAccess }
      let author: CKRecord.ID
      do {
        author = try await verifySession()
        let zone = zoneID(bankID)
        async let currentShare = share(in: zone)
        guard let bank = try await readBank(in: zone), bank.personalOwner == nil
        else { throw Failure.invalidAccess }
        if let share = try await currentShare {
          guard share.publicPermission == .none, share.currentUserParticipant?.role == .owner
          else { throw Failure.invalidAccess }
        }
      } catch {
        throw PortraitAccessFailure(step: "Comprobación de la alcancía compartida", underlying: error)
      }

      let id = sharedPhotoID(zoneID(bankID))
      let existing = try await optionalRecord(id)
      if let existing, readSharedPhoto(.success(existing), author: author) == nil {
        throw PortraitAccessFailure(step: "Autoría de la foto anterior", underlying: Failure.invalidAccess)
      }
      let record = existing ?? CKRecord(recordType: "FamilyBankProfilePhoto", recordID: id)
      record["thumbnail"] = photo
      try Task.checkCancellation()
      let saved: CKRecord
      do {
        saved = try await save(record)
      } catch {
        throw PortraitAccessFailure(step: "Guardar foto en iCloud", underlying: error)
      }
      if let confirmed = readSharedPhoto(.success(saved), author: author) { return confirmed }
      let stored = try await database.record(for: id)
      guard let confirmed = readSharedPhoto(.success(stored), author: author)
      else {
        throw PortraitAccessFailure(step: "Autoría de la foto guardada", underlying: Failure.invalidAccess)
      }
      return confirmed
    }

    func createShared(
      id: UUID, name: String, currency: String, symbol: String,
      amount: Int, recipients: Set<CKRecord.ID>
    ) async throws -> FamilyBank {
      guard family.isOwner, !name.isEmpty, name.count <= 60, ["DOP", "USD"].contains(currency),
        FamilyBank.symbols.contains(symbol),
        (0...100_000_000).contains(amount), !recipients.isEmpty
      else { throw Failure.invalidBank }
      async let session = verifySession()
      let active = Set(try await store.confirmedMembers(in: family).map(\.id))
      _ = try await session
      guard recipients.isSubset(of: active) else { throw Failure.invalidAccess }
      let movement = FamilyBank.Movement(id: id, amount: amount, concept: "Saldo inicial")
      let bank = FamilyBank(
        id: id.uuidString, name: name, currency: currency, personalOwner: nil,
        movements: amount == 0 ? [] : [movement], symbol: symbol)
      return try await prepare(bank, recipients: Array(recipients))
    }

    func rename(
      id: UUID, bankID: String, name: String
    ) async throws -> FamilyBank? {
      guard let name = FamilyBank.validatedName(name) else { throw Failure.invalidName }
      let account = try await verifySession()
      if family.isOwner {
        return try await applyRename(name, bankID: bankID, requestID: id)
      }

      let key = Self.memberKey(account, familyID: family.familyID)
      guard bankID == key, try await readBank(in: zoneID(bankID))?.personalOwner == key
      else { throw Failure.invalidAccess }
      let zone = try await openMemberInbox(key: key, account: account)
      let recordID = CKRecord.ID(recordName: "Rename-\(id.uuidString)", zoneID: zone)
      let change = FamilyBank.RenameRequest(id: id, name: name)
      if let existing = try await optionalRecord(recordID) {
        guard let data = existing["payload"] as? Data,
          try JSONDecoder().decode(FamilyBank.RenameRequest.self, from: data) == change
        else { throw Failure.invalidName }
        return nil
      }

      let record = CKRecord(recordType: "FamilyBankRenameRequest", recordID: recordID)
      record["payload"] = try JSONEncoder().encode(change)
      _ = try await save(record)
      return nil
    }

    @discardableResult
    private func applyRename(
      _ value: String, bankID: String, requestID: UUID, madeByMember: Bool = false
    ) async throws -> FamilyBank {
      guard family.isOwner else { throw Failure.invalidAccess }
      let generation = try await verifiedSession().generation
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var bank = try decode(record)
      guard bank.acceptsLedgerWrites(in: generation) else { throw Failure.invalidAccess }
      guard bank.id == bankID, !madeByMember || bank.personalOwner == bankID
      else { throw Failure.invalidAccess }
      if try bank.rename(to: value, memberRequestID: requestID) {
        try await saveBank(bank, in: record)
      }
      return bank
    }

    func saveAllowance(_ change: FamilyBankPendingChange) async throws {
      guard family.isOwner, case .allowance = change.action else { throw Failure.invalidAccess }
      let generation = try await verifiedSession().generation
      let record = try await database.record(for: bankRecordID(zoneID(change.bankID)))
      var bank = try decodeBank(record, in: zoneID(change.bankID))
      guard bank.acceptsLedgerWrites(in: generation) else { throw Failure.invalidAccess }
      guard !change.isConfirmed(in: bank) else { return }
      try change.apply(to: &bank, isOwner: true)
      try await saveBank(bank, in: record)
    }

    func addMovement(
      id: UUID, to bank: FamilyBank, amount: Int, concept: String, date: Date? = nil,
      fromMember: Bool? = nil
    ) async throws -> FamilyBank {
      try await addMovement(
        id: id, bankID: bank.id, amount: amount, concept: concept, date: date,
        fromMember: fromMember, verifyRecipient: false)
    }

    func publishQueuedOwnerMovements(
      _ pending: [FamilyBankPendingChange], isActive: () -> Bool,
      onConfirmed: (FamilyBank) throws -> Void
    ) async throws {
      guard family.isOwner, pending.contains(where: \.isOwnerLedgerWrite), isActive() else { return }
      let generation = try await verifiedSession().generation
      var catalog = self
      catalog.expectedGeneration = generation
      var blockedBanks = Set<String>()
      for change in pending where change.ledgerGeneration == generation {
        guard isActive() else { return }
        guard !blockedBanks.contains(change.bankID) else { continue }
        guard change.isOwnerLedgerWrite else {
          blockedBanks.insert(change.bankID)
          continue
        }
        do {
          let bank: FamilyBank
          switch change.action {
          case .movement(let amount, let concept, let date):
            bank = try await catalog.addMovement(
              id: change.id, bankID: change.bankID, amount: amount, concept: concept, date: date,
              fromMember: nil, verifyRecipient: true, isActive: isActive)
          case .correction(let original, let replacement, let replacementID, let concept, let date):
            bank = try await catalog.correctMovement(
              original, in: change.bankID, reversalID: change.id, replacement: replacement,
              replacementID: replacementID, concept: concept, date: date,
              verifyRecipient: true, isActive: isActive)
          default:
            continue
          }
          guard isActive() else { return }
          try onConfirmed(bank)
        } catch is FamilyBank.Failure {
          blockedBanks.insert(change.bankID)
        } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
          blockedBanks.insert(change.bankID)
        }
      }
    }

    private func addMovement(
      id: UUID, bankID: String, amount: Int, concept: String, date: Date?,
      fromMember: Bool?, verifyRecipient: Bool, isActive: () -> Bool = { true }
    ) async throws -> FamilyBank {
      let (account, generation) = try await verifiedSession()
      guard family.isOwner, amount != 0, (-100_000_000...100_000_000).contains(amount),
        !concept.isEmpty, concept.count <= 120
      else { throw Failure.invalidBank }
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var latest = try decode(record)
      guard latest.acceptsLedgerWrites(in: generation) else { throw Failure.invalidAccess }
      guard latest.id == bankID else { throw Failure.invalidBank }
      if verifyRecipient, let recipient = latest.personalOwner,
        recipient != Self.memberKey(account, familyID: family.familyID)
      {
        let members = try await store.confirmedMembers(in: family)
        guard members.contains(where: { Self.memberKey($0.id, familyID: family.familyID) == recipient })
        else { throw Failure.invalidAccess }
      }
      guard latest.rejectedRequests?.contains(id) != true else { throw Failure.invalidBank }
      if let existing = latest.movements.first(where: { $0.id == id }) {
        guard existing.amount == amount, existing.concept == concept else {
          throw Failure.invalidBank
        }
        return latest
      }
      guard latest.balance + amount >= 0 else { throw Failure.insufficientFunds }
      latest.movements.append(.init(
        id: id, amount: amount, concept: concept, date: date, fromMember: fromMember))
      latest.markReachedGoals()
      guard isActive() else { throw CancellationError() }
      try await saveBank(latest, in: record)
      return latest
    }

    @discardableResult
    func correctMovement(
      _ id: UUID, in bankID: String, reversalID: UUID, replacement: UInt?,
      replacementID: UUID, concept: String?, date: Date?, verifyRecipient: Bool = false,
      isActive: () -> Bool = { true }
    ) async throws -> FamilyBank {
      let (account, generation) = try await verifiedSession()
      guard family.isOwner else { throw Failure.invalidAccess }
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var bank = try decode(record)
      guard bank.acceptsLedgerWrites(in: generation) else { throw Failure.invalidAccess }
      guard bank.id == bankID else { throw Failure.invalidBank }
      if verifyRecipient, let recipient = bank.personalOwner,
        recipient != Self.memberKey(account, familyID: family.familyID)
      {
        let members = try await store.confirmedMembers(in: family)
        guard members.contains(where: { Self.memberKey($0.id, familyID: family.familyID) == recipient })
        else { throw Failure.invalidAccess }
      }
      if bank.handledMovementEdits?.contains(reversalID) == true
        || bank.movements.contains(where: { $0.id == reversalID })
      { return bank }
      try bank.correct(
        id, reversalID: reversalID, replacement: replacement, replacementID: replacementID,
        concept: concept, date: date)
      guard isActive() else { throw CancellationError() }
      try await saveBank(bank, in: record)
      return bank
    }

    private func saveBank(_ bank: FamilyBank, in record: CKRecord) async throws {
      var bank = bank
      bank.markReachedGoals()
      let data = try JSONEncoder().encode(bank)
      guard data.count <= 256_000 else { throw Failure.invalidBank }
      record["payload"] = data
      _ = try await save(record)
    }

    func changeGoal(_ change: FamilyBank.GoalChange, in bank: FamilyBank) async throws -> FamilyBank? {
      let account = try await verifySession()
      if family.isOwner {
        return try await applyGoal(change, bankID: bank.id, member: nil)
      } else {
        let key = Self.memberKey(account, familyID: family.familyID)
        guard bank.id == key, bank.personalOwner == key else { throw Failure.invalidAccess }
        if change.action == .complete {
          guard let goal = bank.goals?.first(where: { $0.id == change.goalID }),
            !goal.completed, goal.target <= bank.balance
          else { throw Failure.insufficientFunds }
        }
        let zone = try await openMemberInbox(key: key, account: account)
        let id = CKRecord.ID(recordName: "Goal-\(change.requestID.uuidString)", zoneID: zone)
        if try await optionalRecord(id) != nil { return nil }
        let request = CKRecord(recordType: "FamilyBankGoalRequest", recordID: id)
        request["payload"] = try JSONEncoder().encode(change)
        _ = try await save(request)
        return nil
      }
    }

    @discardableResult
    private func applyGoal(
      _ change: FamilyBank.GoalChange, bankID: String, member: CKRecord.ID?
    ) async throws -> FamilyBank {
      let generation = try await verifiedSession().generation
      guard family.isOwner else { throw Failure.invalidAccess }
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var bank = try decode(record)
      guard bank.acceptsLedgerWrites(in: generation) else { throw Failure.invalidAccess }
      guard bank.id == bankID else { throw Failure.invalidBank }
      if let member {
        let key = Self.memberKey(member, familyID: family.familyID)
        guard bankID == key, bank.personalOwner == key else { throw Failure.invalidAccess }
        guard bank.rejectedRequests?.contains(change.requestID) != true else {
          throw Failure.invalidBank
        }
      }
      if try bank.apply(change, madeByMember: member != nil) {
        try await saveBank(bank, in: record)
      }
      bank.markReachedGoals()
      return bank
    }

    private func openMemberInbox(
      key: String, account: CKRecord.ID
    ) async throws -> CKRecordZone.ID {
      let inboxID = key + inboxSuffix
      let zone = zoneID(inboxID)
      guard let link = try await optionalRecord(accessID(bankID: inboxID, key: key)),
        let value = link["shareLink"] as? String, let url = URL(string: value),
        url.scheme == "https", url.host == "www.icloud.com" || url.host == "icloud.com"
      else { throw Failure.invalidAccess }
      _ = try await acceptIfNeeded(url, zone: zone, account: account, permission: .readWrite)
      return zone
    }

    func submitExpense(
      id: UUID, bank: FamilyBank, amount: Int, concept: String, date: Date
    ) async throws {
      let account = try await verifySession()
      let key = Self.memberKey(account, familyID: family.familyID)
      let name = concept.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !family.isOwner, bank.personalOwner == key, bank.id == key,
        (1...100_000_000).contains(amount),
        !name.isEmpty, name.count <= 120
      else { throw Failure.invalidBank }
      let zone = try await openMemberInbox(key: key, account: account)
      let recordID = CKRecord.ID(recordName: "Expense-\(id.uuidString)", zoneID: zone)
      let movement = FamilyBank.Movement(id: id, amount: -amount, concept: name, date: date)
      if let existing = try await optionalRecord(recordID) {
        guard let payload = existing["payload"] as? Data,
          try JSONDecoder().decode(FamilyBank.Movement.self, from: payload) == movement
        else { throw Failure.invalidBank }
        return
      }
      guard let current = try await readBank(in: zoneID(bank.id)),
        current.personalOwner == key, amount <= current.balance
      else { throw Failure.insufficientFunds }
      let request = CKRecord(recordType: "FamilyBankExpense", recordID: recordID)
      request["payload"] = try JSONEncoder().encode(movement)
      _ = try await save(request)
    }

    func submitContribution(_ request: Contribution) async throws {
      let session = try await verifiedSession()
      let account = session.account
      let key = Self.memberKey(account, familyID: family.familyID)
      guard !family.isOwner, request.isValid, request.generation == session.generation,
        try await store.contributionGrant(for: account, in: family) == request.grant,
        let bank = try await confirmedBank(in: zoneID(request.bankID)),
        bank.personalOwner == nil || (bank.personalOwner == key && bank.id == key
          && request.movement.amount > 0)
      else { throw Failure.invalidAccess }
      let zone = try await openMemberInbox(key: key, account: account)
      let recordID = CKRecord.ID(
        recordName: "Contribution-\(request.movement.id.uuidString)", zoneID: zone)
      if let existing = try await optionalRecord(recordID) {
        guard let data = existing["payload"] as? Data,
          try JSONDecoder().decode(Contribution.self, from: data) == request
        else { throw Failure.invalidBank }
        return
      }
      guard bank.balance + request.movement.amount >= 0 else { throw Failure.insufficientFunds }
      let record = CKRecord(recordType: "FamilyBankContribution", recordID: recordID)
      record["payload"] = try JSONEncoder().encode(request)
      _ = try await save(record)
    }

    private func applyContribution(
      _ request: Contribution, from member: CKRecord.ID, generation: Int
    ) async throws {
      let key = Self.memberKey(member, familyID: family.familyID)
      guard request.isValid, request.generation == generation,
        request.bankID == key || UUID(uuidString: request.bankID) != nil,
        let bank = try await readBank(in: zoneID(request.bankID)),
        bank.personalOwner == nil || (bank.personalOwner == key && bank.id == key
          && request.movement.amount > 0),
        let share = try await share(in: zoneID(bank.id)), share.publicPermission == .none,
        share.currentUserParticipant?.role == .owner,
        share.participants.contains(where: {
          $0.role == .privateUser && $0.permission == .readOnly
            && $0.acceptanceStatus == .accepted && $0.userIdentity.userRecordID == member
        })
      else { return }
      let movement = request.movement
      guard !bank.movements.contains(where: { $0.id == movement.id }),
        bank.rejectedRequests?.contains(movement.id) != true,
        try await verifiedSession().generation == generation,
        try await store.approveCotitularContribution(request, from: member, in: family)
      else { return }
      do {
        var catalog = self
        catalog.expectedGeneration = generation
        _ = try await catalog.addMovement(
          id: movement.id, to: bank, amount: movement.amount,
          concept: movement.concept, date: movement.date, fromMember: true)
      } catch Failure.insufficientFunds {
        try await rejectMemberRequest(movement.id, bankID: bank.id)
      } catch Failure.invalidBank {
        // Un identificador ya procesado o en conflicto no puede volver a aplicarse.
        return
      }
    }

    private func prepareExpenseInbox(key: String, member: CKRecord.ID) async throws {
      let id = key + inboxSuffix
      let zone = zoneID(id)
      if let existing = try await share(in: zone) {
        guard existing.publicPermission == .none, existing.currentUserParticipant?.role == .owner,
          existing.participants.allSatisfy({
            $0.role == .owner || $0.acceptanceStatus == .removed
              || $0.userIdentity.userRecordID == member
          }), existing.participants.contains(where: {
          $0.role == .privateUser && $0.permission == .readWrite
            && $0.userIdentity.userRecordID == member && $0.acceptanceStatus != .removed
        }) else { throw Failure.invalidAccess }
        try await publishAccess(bankID: id, share: existing, recipients: [member])
        return
      }
      try await store.verifyExpenseTrialRecipient(member, in: family, allowPending: false)
      _ = try await verifySession()
      _ = try await database.save(CKRecordZone(zoneID: zone))
      let share = CKShare(recordZoneID: zone)
      share.publicPermission = .none
      let participant = try await store.container.shareParticipant(forUserRecordID: member)
      guard participant.userIdentity.userRecordID == member else { throw Failure.invalidAccess }
      participant.role = .privateUser
      participant.permission = .readWrite
      share.addParticipant(participant)
      _ = try await verifySession()
      guard let saved = try await save(share) as? CKShare else { throw Failure.invalidAccess }
      try await publishAccess(bankID: id, share: saved, recipients: [member])
    }

    private func applyMemberRequests(
      for bank: FamilyBank, member: CKRecord.ID, generation: Int,
      existingBanks: [String: FamilyBank], contributionsOnly: Bool
    ) async throws {
      let zone = zoneID(bank.id + inboxSuffix)
      let rejected = bank.rejectedRequests ?? []
      var confirmed = Set(bank.movements.map(\.id)).union(rejected)
      var renamed = bank.handledRenameRequests ?? []
      var goalsHandled = (bank.handledGoalRequests ?? []).union(rejected)
      var token: CKServerChangeToken?
      repeat {
        let page = try await database.recordZoneChanges(
          inZoneWith: zone, since: token, desiredKeys: ["payload"], resultsLimit: 100)
        let requests = try page.modificationResultsByID.values.map { try $0.get().record }
          .sorted {
            ($0.creationDate ?? .distantPast, $0.recordID.recordName)
              < ($1.creationDate ?? .distantPast, $1.recordID.recordName)
          }
        for request in requests {
          let id = request.recordID
          guard request.creatorUserRecordID == member, request.lastModifiedUserRecordID == member,
            let data = request["payload"] as? Data, data.count <= 4096
          else { continue }
          if request.recordType == "FamilyBankContribution",
            let contribution = try? JSONDecoder().decode(Contribution.self, from: data),
            id.recordName == "Contribution-\(contribution.movement.id.uuidString)"
          {
            let movementID = contribution.movement.id
            if let target = existingBanks[contribution.bankID],
              target.rejectedRequests?.contains(movementID) == true
                || target.movements.contains(where: { $0.id == movementID })
            { continue }
            try await applyContribution(contribution, from: member, generation: generation)
            continue
          }
          guard !contributionsOnly else { continue }
          if request.recordType == "FamilyBankRenameRequest",
            let change = try? JSONDecoder().decode(FamilyBank.RenameRequest.self, from: data),
            id.recordName == "Rename-\(change.id.uuidString)", !renamed.contains(change.id),
            let name = FamilyBank.validatedName(change.name)
          {
            try await applyRename(name, bankID: bank.id, requestID: change.id, madeByMember: true)
            renamed.insert(change.id)
            continue
          }
          if request.recordType == "FamilyBankGoalRequest",
            let goal = try? JSONDecoder().decode(FamilyBank.GoalChange.self, from: data),
            id.recordName == "Goal-\(goal.requestID.uuidString)", !goalsHandled.contains(goal.requestID)
          {
            do {
              let updated = try await applyGoal(goal, bankID: bank.id, member: member)
              if updated.handledGoalRequests?.contains(goal.requestID) != true {
                try await rejectMemberRequest(goal.requestID, bankID: bank.id)
              }
              goalsHandled.insert(goal.requestID)
            }
            catch Failure.insufficientFunds {
              try await rejectMemberRequest(goal.requestID, bankID: bank.id)
              goalsHandled.insert(goal.requestID)
            }
            catch Failure.invalidBank {
              try await rejectMemberRequest(goal.requestID, bankID: bank.id)
              goalsHandled.insert(goal.requestID)
            }
            continue
          }
          guard request.recordType == "FamilyBankExpense",
            let movement = try? JSONDecoder().decode(FamilyBank.Movement.self, from: data),
            id.recordName == "Expense-\(movement.id.uuidString)", !confirmed.contains(movement.id),
            (-100_000_000 ..< 0).contains(movement.amount),
            !movement.concept.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
            movement.concept.count <= 120
          else { continue }
          do {
            _ = try await addMovement(
              id: movement.id, to: bank, amount: movement.amount, concept: movement.concept,
              date: movement.date, fromMember: true)
            confirmed.insert(movement.id)
          } catch Failure.insufficientFunds {
            try await rejectMemberRequest(movement.id, bankID: bank.id)
            confirmed.insert(movement.id)
          }
        }
        token = page.moreComing ? page.changeToken : nil
      } while token != nil
    }

    private func rejectMemberRequest(_ id: UUID, bankID: String) async throws {
      let generation = try await verifiedSession().generation
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var bank = try decode(record)
      guard bank.acceptsLedgerWrites(in: generation) else { throw Failure.invalidAccess }
      var rejected = bank.rejectedRequests ?? []
      guard rejected.insert(id).inserted else { return }
      bank.rejectedRequests = rejected
      try await saveBank(bank, in: record)
    }

    func removeMemberAccess(_ member: CKRecord.ID) async throws {
      guard family.isOwner else { throw Failure.invalidAccess }
      let key = Self.memberKey(member, familyID: family.familyID)
      try await deleteZone(zoneID(key + inboxSuffix))
      for zone in try await zones() {
        if try await readBank(in: zone)?.personalOwner == key {
          try await deleteZone(zone)
        } else if let share = try await share(in: zone) {
          for participant in share.participants where participant.userIdentity.userRecordID == member {
            share.removeParticipant(participant)
          }
          _ = try await save(share)
        }
      }
      for record in try await accessRecords(for: key) {
        _ = try await database.deleteRecord(withID: record.recordID)
      }
    }

    func revokeAllShares() async throws {
      guard family.isOwner else { throw Failure.invalidAccess }
      for zone in try await zones() {
        if let share = try await share(in: zone) {
          _ = try await database.deleteRecord(withID: share.recordID)
        }
      }
    }

    struct SharedAccess {
      let members: [FamilySharingStore.ConfirmedMember]
      let selected: Set<CKRecord.ID>
    }

    func sharedAccess(for bankID: String) async throws -> SharedAccess {
      _ = try await verifySession()
      async let members = store.confirmedMembers(in: family)
      let share = try await ownedSharedBankShare(for: bankID)
      let active = try await members
      return .init(members: active, selected: readOnlyRecipients(in: share).intersection(active.map(\.id)))
    }

    func updateSharedAccess(
      for bankID: String, previous: Set<CKRecord.ID>, selected: Set<CKRecord.ID>
    ) async throws -> SharedAccess {
      _ = try await verifySession()
      let share = try await ownedSharedBankShare(for: bankID)
      let members = try await store.confirmedMembers(in: family)
      let active = Set(members.map(\.id))
      let removed = previous.subtracting(selected)
      let current = readOnlyRecipients(in: share)
      let added = selected.subtracting(previous).subtracting(current)
      guard selected.isSubset(of: active) else { throw Failure.invalidAccess }

      if !added.isEmpty {
        let participants = try await store.container.shareParticipants(forUserRecordIDs: Array(added))
        for id in added {
          guard let participant = try participants[id]?.get(), participant.userIdentity.userRecordID == id
          else { throw Failure.invalidAccess }
          participant.role = .privateUser
          participant.permission = .readOnly
          share.addParticipant(participant)
        }
      }
      let revoked = share.participants.filter {
        guard $0.role == .privateUser, let id = $0.userIdentity.userRecordID else { return false }
        return removed.contains(id)
      }
      for participant in revoked { share.removeParticipant(participant) }

      _ = try await verifySession()
      let confirmedShare: CKShare
      if !added.isEmpty || !revoked.isEmpty {
        guard let saved = try await save(share) as? CKShare else { throw Failure.invalidAccess }
        confirmedShare = saved
      } else {
        confirmedShare = share
      }
      let confirmed = readOnlyRecipients(in: confirmedShare)
      try await publishAccess(bankID: bankID, share: confirmedShare, recipients: Array(confirmed))
      for id in removed.subtracting(confirmed) {
        let key = Self.memberKey(id, familyID: family.familyID)
        do {
          _ = try await database.deleteRecord(withID: accessID(bankID: bankID, key: key))
        } catch let error as CKError where error.code == .unknownItem {
          continue
        }
      }
      return .init(members: members, selected: confirmed.intersection(active))
    }

    private func ownedSharedBankShare(for bankID: String) async throws -> CKShare {
      guard family.isOwner, UUID(uuidString: bankID) != nil else { throw Failure.invalidAccess }
      let zone = zoneID(bankID)
      async let bank = readBank(in: zone)
      guard let share = try await share(in: zone), share.publicPermission == .none,
        share.currentUserParticipant?.role == .owner,
        let bank = try await bank, bank.id == bankID, bank.personalOwner == nil
      else { throw Failure.invalidAccess }
      return share
    }

    private func readOnlyRecipients(in share: CKShare) -> Set<CKRecord.ID> {
      Set(share.participants.compactMap { participant in
        guard participant.role == .privateUser, participant.permission == .readOnly,
          participant.acceptanceStatus != .removed
        else { return nil }
        return participant.userIdentity.userRecordID
      })
    }

    func removeSharedBank(_ bankID: String) async throws {
      guard family.isOwner, UUID(uuidString: bankID) != nil else { throw Failure.invalidAccess }
      _ = try await verifySession()
      let zone = zoneID(bankID)
      guard let bank = try await readBank(in: zone) else { return }
      guard bank.id == bankID, bank.personalOwner == nil else { throw Failure.invalidAccess }
      _ = try await verifySession()
      try await deleteZone(zone)
    }

    func resetBanks(
      account: CKRecord.ID, generation: Int, checkReset: () async throws -> Void
    ) async throws -> Snapshot {
      guard family.isOwner else { throw Failure.invalidAccess }
      async let confirmed = store.confirmedMembers(in: family)
      async let zoneList = zones()
      let (members, zones) = try await (confirmed, zoneList)
      let ownerKey = Self.memberKey(account, familyID: family.familyID)
      let recipients = Dictionary(uniqueKeysWithValues: members.map {
        (Self.memberKey($0.id, familyID: family.familyID), $0.id)
      })
      let candidates = ([ownerKey] + Array(recipients.keys)).map(zoneID).filter { zones.contains($0) }
      let records = try await fetchRecords(candidates.flatMap { [bankRecordID($0), shareID($0)] })

      var kept: [String: FamilyBank] = [:]
      var updates: [CKRecord] = []
      for zone in candidates {
        guard let record = try Self.resetRecord(records[bankRecordID(zone)]) else { continue }
        let bank = try decodeBank(record, in: zone)
        guard bank.personalOwner == bank.id else { continue }
        let share = try Self.resetRecord(records[shareID(zone)]) as? CKShare
        if bank.id == ownerKey {
          guard share == nil else { continue }
        } else {
          guard let recipient = recipients[bank.id], let share,
            share.publicPermission == .none, share.currentUserParticipant?.role == .owner
          else { continue }
          let guests = share.participants.filter {
            $0.role != .owner && $0.acceptanceStatus != .removed
          }
          guard let guest = guests.first, guests.count == 1, guest.role == .privateUser,
            guest.permission == .readOnly, guest.userIdentity.userRecordID == recipient
          else { continue }
        }

        if let empty = bank.emptied(for: generation) {
          record["payload"] = try JSONEncoder().encode(empty)
          updates.append(record)
          kept[bank.id] = empty
        } else {
          guard bank.resetGeneration == generation else { throw Failure.invalidAccess }
          kept[bank.id] = bank
        }
      }

      let personalZones = Set(kept.keys.map(zoneID))
      let obsoleteZones = zones.filter { !personalZones.contains($0) }
      // Los buzones se eliminan para que las solicitudes antiguas no regresen.
      for offset in stride(from: 0, to: obsoleteZones.count, by: 100) {
        let batch = Array(obsoleteZones.dropFirst(offset).prefix(100))
        try await checkReset()
        let result = try await database.modifyRecordZones(saving: [], deleting: batch)
        for zone in batch {
          guard let deletion = result.deleteResults[zone] else { throw Failure.invalidAccess }
          do { try deletion.get() }
          catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {}
        }
      }

      let obsoleteLinks = try await accessRecords(for: nil).filter { record in
        guard let id = record["bankID"] as? String, let key = record["memberKey"] as? String
        else { return true }
        return kept[id] == nil || recipients[id] == nil || id != key
      }.map(\.recordID)
      for offset in stride(from: 0, to: obsoleteLinks.count, by: 100) {
        let batch = Array(obsoleteLinks.dropFirst(offset).prefix(100))
        try await checkReset()
        let result = try await database.modifyRecords(saving: [], deleting: batch, atomically: false)
        for id in batch {
          guard let deletion = result.deleteResults[id] else { throw Failure.invalidAccess }
          do { try deletion.get() }
          catch let error as CKError where error.code == .unknownItem {}
        }
      }

      for offset in stride(from: 0, to: updates.count, by: 100) {
        let batch = Array(updates.dropFirst(offset).prefix(100))
        try await checkReset()
        let result = try await database.modifyRecords(
          saving: batch, deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: false)
        for record in batch {
          guard let saved = result.saveResults[record.recordID] else { throw Failure.invalidAccess }
          _ = try saved.get()
        }
      }
      return .init(
        banks: sorted(Array(kept.values)), members: members, ownerBankID: ownerKey,
        ledgerGeneration: generation)
    }

    private static func resetRecord(_ result: Result<CKRecord, any Error>?) throws -> CKRecord? {
      guard let result else { throw Failure.invalidAccess }
      do { return try result.get() }
      catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
        return nil
      }
    }

    private func prepareOwnerBank(key: String) async throws {
      let zone = zoneID(key)
      guard try await readBank(in: zone) == nil else { return }
      _ = try await verifySession()
      _ = try await database.save(CKRecordZone(zoneID: zone))
      let bank = FamilyBank(
        id: key, name: family.ownerNickname ?? "Mi alcancía", currency: "DOP",
        personalOwner: key, movements: [])
      let record = CKRecord(recordType: "FamilyBank", recordID: bankRecordID(zone))
      record["payload"] = try JSONEncoder().encode(bank)
      do {
        _ = try await save(record)
      } catch let error as CKError where error.code == .serverRecordChanged {
        guard try await readBank(in: zone)?.personalOwner == key else { throw error }
      }
    }

    @discardableResult
    private func prepare(_ bank: FamilyBank, recipients: [CKRecord.ID]) async throws
      -> FamilyBank
    {
      let zone = zoneID(bank.id)
      async let savedBank = readBank(in: zone)
      async let savedShare = share(in: zone)
      let (existing, currentShare) = try await (savedBank, savedShare)
      if let existing {
        guard existing.personalOwner == bank.personalOwner, existing.name == bank.name
          || bank.personalOwner != nil else { throw Failure.invalidBank }
      } else {
        _ = try await database.save(CKRecordZone(zoneID: zone))
      }
      let share = currentShare ?? CKShare(recordZoneID: zone)
      if currentShare == nil { share.publicPermission = .none }
      let existingRecipients = Set(share.participants.compactMap {
        $0.role == .privateUser && $0.acceptanceStatus != .removed ? $0.userIdentity.userRecordID : nil
      })
      var records: [CKRecord] = []
      if existing == nil {
        let record = CKRecord(recordType: "FamilyBank", recordID: bankRecordID(zone))
        record["payload"] = try JSONEncoder().encode(bank)
        records.append(record)
      }
      let retryingSharedCreation = bank.personalOwner == nil && existing != nil && currentShare != nil
      let newRecipients = retryingSharedCreation ? [] : Set(recipients).subtracting(existingRecipients)
      if !newRecipients.isEmpty {
        async let lookup = store.container.shareParticipants(
          forUserRecordIDs: Array(newRecipients))
        let eligible = Set(try await store.confirmedMembers(in: family).map(\.id))
        guard newRecipients.isSubset(of: eligible) else { throw Failure.invalidAccess }
        let participants = try await lookup
        for user in newRecipients {
          guard let participant = try participants[user]?.get(),
            participant.userIdentity.userRecordID == user
          else { throw Failure.invalidAccess }
          participant.role = .privateUser
          participant.permission = .readOnly
          share.addParticipant(participant)
        }
      }
      if currentShare == nil || !newRecipients.isEmpty { records.append(share) }
      if !records.isEmpty { _ = try await verifySession() }
      let saved: CKShare
      if records.isEmpty {
        saved = share
      } else {
        let result = try await database.modifyRecords(
          saving: records, deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
        for record in records {
          guard let result = result.saveResults[record.recordID] else { throw Failure.invalidAccess }
          _ = try result.get()
        }
        guard let resultShare = try result.saveResults[share.recordID]?.get() as? CKShare
        else { throw Failure.invalidAccess }
        saved = resultShare
      }
      let confirmedRecipients = readOnlyRecipients(in: saved).intersection(recipients)
      try await publishAccess(bankID: bank.id, share: saved, recipients: Array(confirmedRecipients))
      return existing ?? bank
    }

    private func publishAccess(
      bankID: String, share: CKShare, recipients: [CKRecord.ID]
    ) async throws {
      guard !recipients.isEmpty else { return }
      guard share.publicPermission == .none, let url = share.url else { throw Failure.invalidAccess }
      let keys = recipients.map { Self.memberKey($0, familyID: family.familyID) }
      let existing = try await fetchRecords(keys.map { accessID(bankID: bankID, key: $0) })
      var changes: [CKRecord] = []
      for key in keys {
        let id = accessID(bankID: bankID, key: key)
        let current: CKRecord?
        do {
          current = try existing[id]?.get()
        } catch let error as CKError where error.code == .unknownItem {
          current = nil
        }
        if current?["shareLink"] as? String == url.absoluteString { continue }
        let access = current ?? CKRecord(recordType: "FamilyBankAccess", recordID: id)
        access["bankID"] = bankID
        access["memberKey"] = key
        access["shareLink"] = url.absoluteString
        changes.append(access)
      }
      guard !changes.isEmpty else { return }
      let result = try await database.modifyRecords(
        saving: changes, deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
      for change in changes {
        guard let saved = result.saveResults[change.recordID] else { throw Failure.invalidAccess }
        _ = try saved.get()
      }
    }

    private func removeInactiveGuests(
      in zone: CKRecordZone.ID, activeKeys: Set<String>
    ) async throws -> CKShare? {
      guard let share = try await share(in: zone) else { return nil }
      let inactive = share.participants.filter { participant in
        guard participant.role == .privateUser, let id = participant.userIdentity.userRecordID
        else { return false }
        return !activeKeys.contains(Self.memberKey(id, familyID: family.familyID))
      }
      guard !inactive.isEmpty else { return share }
      for participant in inactive { share.removeParticipant(participant) }
      guard let saved = try await save(share) as? CKShare else { throw Failure.invalidAccess }
      return saved
    }

    private func allowsRead(_ share: CKShare) -> Bool {
      share.publicPermission == .none && share.currentUserParticipant?.permission == .readOnly
        && share.currentUserParticipant?.acceptanceStatus == .accepted
    }

    private func accessID(bankID: String, key: String) -> CKRecord.ID {
      CKRecord.ID(recordName: "BankAccess-\(bankID)-\(key)", zoneID: family.id)
    }

    private func acceptIfNeeded(
      _ url: URL, zone: CKRecordZone.ID, account: CKRecord.ID,
      permission: CKShare.ParticipantPermission = .readOnly
    ) async throws -> CKShare {
      do {
        if let existing = try await share(in: zone),
          existing.publicPermission == .none,
          existing.currentUserParticipant?.permission == permission,
          existing.currentUserParticipant?.acceptanceStatus == .accepted
        { return existing }
      } catch let error as CKError where error.code == .permissionFailure {
        // Pending shares can reject direct reads until acceptance.
      }
      let results = try await store.container.shareMetadatas(for: [url])
      guard let metadata = try results[url]?.get(),
        metadata.containerIdentifier == store.container.containerIdentifier,
        metadata.share.recordID.zoneID == zone, metadata.share.publicPermission == .none,
        metadata.participantRole == .privateUser, metadata.participantPermission == permission,
        try await verifySession() == account
      else { throw Failure.invalidAccess }
      if metadata.participantStatus == .pending {
        let result = try await store.container.accept([metadata])
        guard let accepted = result[metadata] else { throw Failure.invalidAccess }
        _ = try accepted.get()
      }
      guard let existing = try await share(in: zone),
        existing.publicPermission == .none, existing.currentUserParticipant?.permission == permission,
        existing.currentUserParticipant?.acceptanceStatus == .accepted
      else { throw Failure.invalidAccess }
      return existing
    }

    private func accessRecords(for key: String?) async throws -> [CKRecord] {
      var token: CKServerChangeToken?
      var records: [CKRecord.ID: CKRecord] = [:]
      repeat {
        let page = try await database.recordZoneChanges(
          inZoneWith: family.id, since: token, desiredKeys: ["bankID", "memberKey", "shareLink"],
          resultsLimit: 100)
        for (id, result) in page.modificationResultsByID where id.recordName.hasPrefix("BankAccess-") {
          let record = try result.get().record
          if record.recordType == "FamilyBankAccess", key == nil || record["memberKey"] as? String == key {
            records[id] = record
          }
        }
        for deletion in page.deletions { records.removeValue(forKey: deletion.recordID) }
        token = page.moreComing ? page.changeToken : nil
      } while token != nil
      return Array(records.values)
    }

    private func zones() async throws -> [CKRecordZone.ID] {
      try await database.allRecordZones().map(\.zoneID).filter { $0.zoneName.hasPrefix(zonePrefix) }
    }

    private func zoneID(_ id: String) -> CKRecordZone.ID {
      family.isOwner
        ? CKRecordZone.ID(zoneName: zonePrefix + id)
        : CKRecordZone.ID(zoneName: zonePrefix + id, ownerName: family.id.ownerName)
    }

    private func bankRecordID(_ zone: CKRecordZone.ID) -> CKRecord.ID {
      CKRecord.ID(recordName: "Bank", zoneID: zone)
    }

    private func readBank(in zone: CKRecordZone.ID) async throws -> FamilyBank? {
      guard let record = try await optionalRecord(bankRecordID(zone)) else { return nil }
      return try decodeBank(record, in: zone)
    }

    private func readBanks(in zones: [CKRecordZone.ID]) async throws -> [String: FamilyBank] {
      let bankIDs = zones.filter { !$0.zoneName.hasSuffix(inboxSuffix) }.map(bankRecordID)
      let results = try await fetchRecords(bankIDs)
      var banks: [String: FamilyBank] = [:]
      for (id, result) in results {
        do {
          let bank = try decodeBank(result.get(), in: id.zoneID)
          banks[bank.id] = bank
        } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
          continue
        }
      }
      return banks
    }

    private func fetchRecords(_ ids: [CKRecord.ID]) async throws
      -> [CKRecord.ID: Result<CKRecord, any Error>]
    {
      var records: [CKRecord.ID: Result<CKRecord, any Error>] = [:]
      for offset in stride(from: 0, to: ids.count, by: 100) {
        let batch = Array(ids[offset..<min(offset + 100, ids.count)])
        let results = try await database.records(for: batch)
        records.merge(results) { _, latest in latest }
      }
      return records
    }

    private func decodeBank(_ record: CKRecord, in zone: CKRecordZone.ID) throws -> FamilyBank {
      let bank = try decode(record)
      guard zone.zoneName == zonePrefix + bank.id else { throw Failure.invalidBank }
      return bank
    }

    private func decode(_ record: CKRecord) throws -> FamilyBank {
      guard record.recordType == "FamilyBank", let data = record["payload"] as? Data,
        data.count <= 256_000
      else { throw Failure.invalidBank }
      return try JSONDecoder().decode(FamilyBank.self, from: data)
    }

    private func shareID(_ zone: CKRecordZone.ID) -> CKRecord.ID {
      CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone)
    }

    private func share(in zone: CKRecordZone.ID) async throws -> CKShare? {
      try await optionalRecord(shareID(zone)) as? CKShare
    }

    private func optionalRecord(_ id: CKRecord.ID) async throws -> CKRecord? {
      do { return try await database.record(for: id) }
      catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
        return nil
      }
    }

    private func deleteZone(_ zone: CKRecordZone.ID) async throws {
      do { _ = try await database.deleteRecordZone(withID: zone) }
      catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {}
    }

    private func save(_ record: CKRecord) async throws -> CKRecord {
      let result = try await database.modifyRecords(
        saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
      guard let saved = result.saveResults[record.recordID] else { throw Failure.invalidAccess }
      return try saved.get()
    }
  }
#endif
