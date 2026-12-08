#if DEBUG
  import CloudKit
  import CryptoKit
  import Foundation

  @MainActor
  struct FamilyBankCatalog {
    struct Snapshot {
      var banks: [FamilyBank] = []
      var members: [FamilySharingStore.ConfirmedMember] = []
    }

    typealias Failure = FamilyBank.Failure

    let store: FamilySharingStore
    let family: FamilySharingStore.Membership

    private var database: CKDatabase {
      family.isOwner ? store.container.privateCloudDatabase : store.container.sharedCloudDatabase
    }

    private let inboxSuffix = "-expenses"

    private var zonePrefix: String { "FamilyBank-" + family.familyID.uuidString + "-" }

    static func memberKey(_ user: CKRecord.ID, familyID: UUID) -> String {
      let value = "\(familyID.uuidString):\(user.recordName)"
      return SHA256.hash(data: Data(value.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    func load(showReadable: (Snapshot) -> Void) async throws -> Snapshot {
      let account = try await store.verifyBankSession(family)
      guard family.isOwner else { return try await loadMemberBanks(account: account) }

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
      showReadable(.init(banks: sorted(readable), members: members))

      if currentBanks[ownerKey] == nil { try await prepareOwnerBank(key: ownerKey) }
      let legacyMember = try await legacy
      for member in members where member.id != legacyMember {
        let key = Self.memberKey(member.id, familyID: family.familyID)
        let bank = currentBanks[key] ?? FamilyBank(
          id: key, name: member.name, currency: "DOP", personalOwner: key, movements: [])
        try await prepare(bank, recipients: [member.id])
        try await prepareExpenseInbox(key: key, member: member.id)
        try await applyMemberRequests(for: bank, member: member.id)
      }

      let refreshedZones = try await zones()
      let refreshedBanks = try await readBanks(in: refreshedZones)
      var banks: [FamilyBank] = []
      for zone in refreshedZones {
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
            let approved = share.participants.compactMap { participant -> CKRecord.ID? in
              guard participant.role == .privateUser, participant.permission == .readOnly,
                participant.acceptanceStatus != .removed
              else { return nil }
              return participant.userIdentity.userRecordID
            }
            try await publishAccess(bankID: bank.id, share: share, recipients: approved)
          }
          banks.append(bank)
        }
      }

      let activeBanks = Set(banks.flatMap { [$0.id, $0.id + inboxSuffix] })
      for entry in try await accessRecords(for: nil) {
        guard let key = entry["memberKey"] as? String,
          let id = entry["bankID"] as? String, activeKeys.contains(key), activeBanks.contains(id)
        else {
          _ = try await database.deleteRecord(withID: entry.recordID)
          continue
        }
      }
      return Snapshot(banks: sorted(banks), members: members)
    }

    private func loadMemberBanks(account: CKRecord.ID) async throws -> Snapshot {
      let key = Self.memberKey(account, familyID: family.familyID)
      let links = try await accessRecords(for: key).compactMap { record -> (CKRecordZone.ID, URL)? in
        guard let bankID = record["bankID"] as? String, !bankID.hasSuffix(inboxSuffix),
          let link = record["shareLink"] as? String, let url = URL(string: link),
          url.scheme == "https", url.host == "www.icloud.com" || url.host == "icloud.com"
        else { return nil }
        return (zoneID(bankID), url)
      }
      let results = try await fetchRecords(links.flatMap { [bankRecordID($0.0), shareID($0.0)] })
      var banks: [FamilyBank] = []
      for (zone, url) in links {
        do {
          let existingShare = try? results[shareID(zone)]?.get() as? CKShare
          let existingRecord = try? results[bankRecordID(zone)]?.get()
          let bank: FamilyBank?
          if let existingShare, allowsRead(existingShare), let existingRecord {
            bank = try decodeBank(existingRecord, in: zone)
          } else {
            try await acceptIfNeeded(url, zone: zone, account: account)
            bank = try await readBank(in: zone)
          }
          if let bank, bank.personalOwner == nil || bank.personalOwner == key {
            banks.append(bank)
          }
        } catch let error as CKError where
          error.code == .permissionFailure || error.code == .unknownItem || error.code == .zoneNotFound
        {
          continue
        }
      }
      guard try await store.verifyBankSession(family) == account else { throw Failure.invalidAccess }
      return Snapshot(banks: sorted(banks))
    }

    private func sorted(_ banks: [FamilyBank]) -> [FamilyBank] {
      banks.sorted { $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending }
    }

    func createShared(
      id: UUID, name: String, currency: String, symbol: String,
      amount: Int, recipients: Set<CKRecord.ID>
    ) async throws {
      _ = try await store.verifyBankSession(family)
      guard family.isOwner, !name.isEmpty, name.count <= 60, ["DOP", "USD"].contains(currency),
        FamilyBank.symbols.contains(symbol),
        (0...100_000_000).contains(amount), !recipients.isEmpty
      else { throw Failure.invalidBank }
      let active = Set(try await store.confirmedMembers(in: family).map(\.id))
      guard recipients.isSubset(of: active) else { throw Failure.invalidAccess }
      let movement = FamilyBank.Movement(id: id, amount: amount, concept: "Saldo inicial")
      let bank = FamilyBank(
        id: id.uuidString, name: name, currency: currency, personalOwner: nil,
        movements: amount == 0 ? [] : [movement], symbol: symbol)
      try await prepare(bank, recipients: Array(recipients))
    }

    func rename(
      id: UUID, bankID: String, name: String
    ) async throws -> FamilyBank? {
      guard let name = FamilyBank.validatedName(name) else { throw Failure.invalidName }
      let account = try await store.verifyBankSession(family)
      if family.isOwner {
        return try await applyRename(name, bankID: bankID)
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
      _ value: String, bankID: String, memberRequestID: UUID? = nil
    ) async throws -> FamilyBank {
      guard family.isOwner else { throw Failure.invalidAccess }
      _ = try await store.verifyBankSession(family)
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var bank = try decode(record)
      guard bank.id == bankID, memberRequestID == nil || bank.personalOwner == bankID
      else { throw Failure.invalidAccess }
      if try bank.rename(to: value, memberRequestID: memberRequestID) {
        try await saveBank(bank, in: record)
      }
      return bank
    }

    func addMovement(
      id: UUID, to bank: FamilyBank, amount: Int, concept: String, date: Date? = nil,
      fromMember: Bool? = nil
    ) async throws -> FamilyBank {
      _ = try await store.verifyBankSession(family)
      guard family.isOwner, amount != 0, (-100_000_000...100_000_000).contains(amount),
        !concept.isEmpty, concept.count <= 120
      else { throw Failure.invalidBank }
      let record = try await database.record(for: bankRecordID(zoneID(bank.id)))
      var latest = try decode(record)
      if let existing = latest.movements.first(where: { $0.id == id }) {
        guard existing.amount == amount, existing.concept == concept else {
          throw Failure.invalidBank
        }
        return latest
      }
      guard latest.balance + amount >= 0 else { throw Failure.insufficientFunds }
      latest.movements.append(.init(
        id: id, amount: amount, concept: concept, date: date, fromMember: fromMember))
      try await saveBank(latest, in: record)
      return latest
    }

    func correctMovement(
      _ id: UUID, in bankID: String, replacement: UInt?, concept: String?
    ) async throws {
      _ = try await store.verifyBankSession(family)
      guard family.isOwner else { throw Failure.invalidAccess }
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var bank = try decode(record)
      guard bank.id == bankID, let original = bank.movements.first(where: { $0.id == id }),
        original.reverses == nil, !bank.movements.contains(where: { $0.reverses == id })
      else { throw Failure.invalidBank }
      let now = Date.now
      var changes: [FamilyBank.Movement] = [
        .init(id: UUID(), amount: -original.amount, concept: "Corrección de " + original.concept,
              date: now, reverses: id),
      ]
      if let replacement {
        guard (1...100_000_000).contains(replacement), let concept,
          !concept.isEmpty, concept.count <= 120
        else { throw Failure.invalidBank }
        let amount = Int(replacement) * (original.amount < 0 ? -1 : 1)
        changes.append(.init(id: UUID(), amount: amount, concept: concept, date: now))
      }
      guard bank.balance + changes.reduce(0, { $0 + $1.amount }) >= 0
      else { throw Failure.insufficientFunds }
      bank.movements.append(contentsOf: changes)
      try await saveBank(bank, in: record)
    }

    private func saveBank(_ bank: FamilyBank, in record: CKRecord) async throws {
      var bank = bank
      bank.markReachedGoals()
      let data = try JSONEncoder().encode(bank)
      guard data.count <= 256_000 else { throw Failure.invalidBank }
      record["payload"] = data
      _ = try await save(record)
    }

    func changeGoal(_ change: FamilyBank.GoalChange, in bank: FamilyBank) async throws {
      let account = try await store.verifyBankSession(family)
      if family.isOwner {
        try await applyGoal(change, bankID: bank.id, member: nil)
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
        if try await optionalRecord(id) != nil { return }
        let request = CKRecord(recordType: "FamilyBankGoalRequest", recordID: id)
        request["payload"] = try JSONEncoder().encode(change)
        _ = try await save(request)
      }
    }

    private func applyGoal(
      _ change: FamilyBank.GoalChange, bankID: String, member: CKRecord.ID?
    ) async throws {
      _ = try await store.verifyBankSession(family)
      guard family.isOwner else { throw Failure.invalidAccess }
      let record = try await database.record(for: bankRecordID(zoneID(bankID)))
      var bank = try decode(record)
      guard bank.id == bankID else { throw Failure.invalidBank }
      if let member {
        let key = Self.memberKey(member, familyID: family.familyID)
        guard bankID == key, bank.personalOwner == key else { throw Failure.invalidAccess }
      }
      if try bank.apply(change, madeByMember: member != nil) {
        try await saveBank(bank, in: record)
      }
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
      try await acceptIfNeeded(url, zone: zone, account: account, permission: .readWrite)
      return zone
    }

    func submitExpense(
      id: UUID, bank: FamilyBank, units: String, concept: String, date: Date
    ) async throws {
      let account = try await store.verifyBankSession(family)
      let key = Self.memberKey(account, familyID: family.familyID)
      let name = concept.trimmingCharacters(in: .whitespacesAndNewlines)
      guard !family.isOwner, bank.personalOwner == key, bank.id == key,
        let amount = LocalMovementLedger.minorUnits(from: units), amount > 0,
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
      _ = try await database.save(CKRecordZone(zoneID: zone))
      let share = CKShare(recordZoneID: zone)
      share.publicPermission = .none
      let participant = try await store.container.shareParticipant(forUserRecordID: member)
      guard participant.userIdentity.userRecordID == member else { throw Failure.invalidAccess }
      participant.role = .privateUser
      participant.permission = .readWrite
      share.addParticipant(participant)
      guard let saved = try await save(share) as? CKShare else { throw Failure.invalidAccess }
      try await publishAccess(bankID: id, share: saved, recipients: [member])
    }

    private func applyMemberRequests(for bank: FamilyBank, member: CKRecord.ID) async throws {
      let zone = zoneID(bank.id + inboxSuffix)
      var confirmed = Set(bank.movements.map(\.id))
      var renamed = bank.handledRenameRequests ?? []
      var goalsHandled = bank.handledGoalRequests ?? []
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
          if request.recordType == "FamilyBankRenameRequest",
            let change = try? JSONDecoder().decode(FamilyBank.RenameRequest.self, from: data),
            id.recordName == "Rename-\(change.id.uuidString)", !renamed.contains(change.id),
            let name = FamilyBank.validatedName(change.name)
          {
            try await applyRename(name, bankID: bank.id, memberRequestID: change.id)
            renamed.insert(change.id)
            continue
          }
          if request.recordType == "FamilyBankGoalRequest",
            let goal = try? JSONDecoder().decode(FamilyBank.GoalChange.self, from: data),
            id.recordName == "Goal-\(goal.requestID.uuidString)", !goalsHandled.contains(goal.requestID)
          {
            do {
              try await applyGoal(goal, bankID: bank.id, member: member)
              goalsHandled.insert(goal.requestID)
            }
            catch Failure.insufficientFunds { continue }
            catch Failure.invalidBank { continue }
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
            continue
          }
        }
        token = page.moreComing ? page.changeToken : nil
      } while token != nil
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

    func removeAllBanks() async throws {
      guard family.isOwner else { throw Failure.invalidAccess }
      for zone in try await zones() { try await deleteZone(zone) }
      for record in try await accessRecords(for: nil) {
        _ = try await database.deleteRecord(withID: record.recordID)
      }
    }

    private func prepareOwnerBank(key: String) async throws {
      let zone = zoneID(key)
      guard try await readBank(in: zone) == nil else { return }
      _ = try await database.save(CKRecordZone(zoneID: zone))
      let bank = FamilyBank(
        id: key, name: "Mi alcancía", currency: "DOP", personalOwner: key, movements: [])
      let record = CKRecord(recordType: "FamilyBank", recordID: bankRecordID(zone))
      record["payload"] = try JSONEncoder().encode(bank)
      do {
        _ = try await save(record)
      } catch let error as CKError where error.code == .serverRecordChanged {
        guard try await readBank(in: zone)?.personalOwner == key else { throw error }
      }
    }

    private func prepare(_ bank: FamilyBank, recipients: [CKRecord.ID]) async throws {
      let zone = zoneID(bank.id)
      let existing = try await readBank(in: zone)
      if let existing {
        guard existing.personalOwner == bank.personalOwner, existing.name == bank.name
          || bank.personalOwner != nil else { throw Failure.invalidBank }
      } else {
        _ = try await database.save(CKRecordZone(zoneID: zone))
      }
      let currentShare = try await share(in: zone)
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
      let newRecipients = Set(recipients).subtracting(existingRecipients)
      for user in newRecipients {
        try await store.verifyExpenseTrialRecipient(user, in: family, allowPending: false)
        let participant = try await store.container.shareParticipant(forUserRecordID: user)
        guard participant.userIdentity.userRecordID == user else { throw Failure.invalidAccess }
        participant.role = .privateUser
        participant.permission = .readOnly
        share.addParticipant(participant)
      }
      if currentShare == nil || !newRecipients.isEmpty { records.append(share) }
      if !records.isEmpty { _ = try await store.verifyBankSession(family) }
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
      try await publishAccess(bankID: bank.id, share: saved, recipients: recipients)
    }

    private func publishAccess(
      bankID: String, share: CKShare, recipients: [CKRecord.ID]
    ) async throws {
      guard share.publicPermission == .none, let url = share.url else { throw Failure.invalidAccess }
      for recipient in recipients {
        let key = Self.memberKey(recipient, familyID: family.familyID)
        let id = accessID(bankID: bankID, key: key)
        let existing = try await optionalRecord(id)
        if existing?["shareLink"] as? String == url.absoluteString { continue }
        let access = existing ?? CKRecord(recordType: "FamilyBankAccess", recordID: id)
        access["bankID"] = bankID
        access["memberKey"] = key
        access["shareLink"] = url.absoluteString
        _ = try await save(access)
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
    ) async throws {
      do {
        if let existing = try await share(in: zone),
          existing.publicPermission == .none,
          existing.currentUserParticipant?.permission == permission,
          existing.currentUserParticipant?.acceptanceStatus == .accepted
        { return }
      } catch let error as CKError where error.code == .permissionFailure {
        // Pending shares can reject direct reads until acceptance.
      }
      let results = try await store.container.shareMetadatas(for: [url])
      guard let metadata = try results[url]?.get(),
        metadata.containerIdentifier == store.container.containerIdentifier,
        metadata.share.recordID.zoneID == zone, metadata.share.publicPermission == .none,
        metadata.participantRole == .privateUser, metadata.participantPermission == permission,
        try await store.verifyBankSession(family) == account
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
