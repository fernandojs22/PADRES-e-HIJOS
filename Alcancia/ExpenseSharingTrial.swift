#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import SwiftUI

  enum ExpenseSharingTrial: String, CaseIterable, Identifiable {
    case inbox = "ExpenseInboxTrialV1"
    case history = "ExpenseHistoryTrialV1"

    var id: Self { self }
    var title: String {
      switch self {
      case .inbox: return "Buzón de gastos"
      case .history: return "Historial de gastos"
      }
    }
    var permission: CKShare.ParticipantPermission { self == .inbox ? .readWrite : .readOnly }

    struct InvitationScope {
      let trial: ExpenseSharingTrial
      let familyID: UUID?

      init?(zoneName: String) {
        if let trial = ExpenseSharingTrial(rawValue: zoneName) {
          self.trial = trial
          familyID = nil
          return
        }
        guard
          let trial = ExpenseSharingTrial.allCases.first(where: {
            zoneName.hasPrefix($0.rawValue + "-")
          }), let id = UUID(uuidString: String(zoneName.dropFirst(trial.rawValue.count + 1))),
          trial.zoneName(for: id) == zoneName
        else { return nil }
        self.trial = trial
        familyID = id
      }
    }

    private func zoneName(for familyID: UUID?) -> String {
      familyID.map { rawValue + "-" + $0.uuidString } ?? rawValue
    }

    var invitationField: String {
      self == .inbox ? "expenseInboxInvitation" : "expenseHistoryInvitation"
    }

    private static func recordID(_ name: String, zone: CKRecordZone.ID) -> CKRecord.ID {
      CKRecord.ID(recordName: name, zoneID: zone)
    }

    @MainActor
    static func prepareAccess(
      for memberID: CKRecord.ID,
      in family: FamilySharingStore.Membership,
      store: FamilySharingStore,
      allowPending: Bool = false
    ) async throws {
      try await store.verifyExpenseTrialRecipient(memberID, in: family, allowPending: allowPending)
      let container = store.container
      let database = container.privateCloudDatabase
      var shares: [(ExpenseSharingTrial, CKShare)] = []
      for trial in allCases {
        let share = try await trial.prepare(in: container, familyID: family.familyID)
        let guests = share.participants.filter {
          $0.role != .owner && $0.acceptanceStatus != .removed
        }
        guard guests.count <= 1,
          guests.allSatisfy({
            $0.role == .privateUser && $0.userIdentity.userRecordID == memberID
              && $0.permission == trial.permission
          })
        else { throw Failure.trialAssigned }
        shares.append((trial, share))
      }

      var links: [ExpenseSharingTrial: URL] = [:]
      for (trial, share) in shares {
        var sharedRecord = share
        if !share.participants.contains(where: {
          $0.role == .privateUser && $0.userIdentity.userRecordID == memberID
            && $0.acceptanceStatus != .removed
        }) {
          let participant = try await container.shareParticipant(forUserRecordID: memberID)
          guard participant.userIdentity.userRecordID == memberID
          else { throw Failure.memberUnavailable }
          try await store.verifyExpenseTrialRecipient(
            memberID, in: family, allowPending: allowPending)
          participant.role = .privateUser
          participant.permission = trial.permission
          share.addParticipant(participant)
          guard let saved = try await database.save(share) as? CKShare
          else { throw Failure.invalidTrial }
          sharedRecord = saved
        }
        guard let url = sharedRecord.url else { throw Failure.invalidTrial }
        links[trial] = url
      }
      try await store.publishExpenseTrialLinks(links, for: memberID, in: family)
    }

    @MainActor
    static func activateAccess(
      for family: FamilySharingStore.Membership, in store: FamilySharingStore
    ) async throws -> Bool {
      let links = try await store.expenseTrialLinks(in: family)
      let container = store.container
      let database = container.sharedCloudDatabase
      var pendingLinks: [ExpenseSharingTrial: URL] = [:]
      for trial in allCases {
        let id = CKRecordZone.ID(
          zoneName: trial.zoneName(for: family.familyID), ownerName: family.id.ownerName)
        if try await trial.hasAcceptedAccess(id, in: database) { continue }
        guard let url = links[trial] else { return false }
        pendingLinks[trial] = url
      }
      if pendingLinks.isEmpty { return true }

      let results = try await container.shareMetadatas(for: Array(pendingLinks.values))
      var pending: [CKShare.Metadata] = []
      for (trial, url) in pendingLinks {
        guard let result = results[url] else { throw Failure.invalidTrial }
        let metadata: CKShare.Metadata
        do {
          metadata = try result.get()
        } catch let error as CKError
          where error.code == .permissionFailure || error.code == .unknownItem
          || error.code == .participantMayNeedVerification
        {
          return false
        }
        guard trial.matches(metadata, in: container),
          metadata.share.recordID.zoneID.zoneName == trial.zoneName(for: family.familyID),
          metadata.share.recordID.zoneID.ownerName == family.id.ownerName
        else { throw Failure.invalidTrial }
        if metadata.participantStatus == .pending { pending.append(metadata) }
      }
      if !pending.isEmpty {
        _ = try await store.expenseTrialLinks(in: family)
        let accepted = try await container.accept(pending)
        for metadata in pending {
          guard let result = accepted[metadata] else { throw Failure.invalidTrial }
          _ = try result.get()
        }
      }
      _ = try await pairedZones(in: database, familyID: family.familyID)
      return true
    }

    static func revokeAccess(familyID: UUID, in database: CKDatabase) async throws {
      for trial in allCases {
        let zone = CKRecordZone.ID(zoneName: trial.zoneName(for: familyID))
        do {
          if let share = try await trial.existingShare(zone: zone, in: database) {
            guard share.currentUserParticipant?.role == .owner else { throw Failure.invalidTrial }
            _ = try await database.deleteRecord(withID: share.recordID)
          }
        } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound
        {
          continue
        }
      }
    }

    private func prepare(in container: CKContainer, familyID: UUID) async throws -> CKShare {
      let database = container.privateCloudDatabase
      let ownerZone = CKRecordZone.ID(zoneName: zoneName(for: familyID))
      do {
        _ = try await database.recordZone(for: ownerZone)
      } catch let error as CKError where error.code == .zoneNotFound || error.code == .unknownItem {
        _ = try await database.save(CKRecordZone(zoneID: ownerZone))
      }
      if self == .history {
        let id = Self.recordID("HistoryMarker", zone: ownerZone)
        if try await fetchIfPresent(id, in: database) == nil {
          let marker = CKRecord(recordType: "ExpenseTrialHistory", recordID: id)
          marker["label"] = "Historial ficticio"
          _ = try await database.save(marker)
        }
      }
      if let share = try await existingShare(zone: ownerZone, in: database) {
        guard share.currentUserParticipant?.role == .owner else { throw Failure.invalidTrial }
        return share
      }
      let share = CKShare(recordZoneID: ownerZone)
      share.publicPermission = .none
      share[CKShare.SystemFieldKey.title] = title
      guard let savedShare = try await database.save(share) as? CKShare else {
        throw Failure.invalidTrial
      }
      return savedShare
    }

    private func existingShare(
      zone: CKRecordZone.ID, in database: CKDatabase
    ) async throws -> CKShare? {
      let id = Self.recordID(CKRecordNameZoneWideShare, zone: zone)
      guard let record = try await fetchIfPresent(id, in: database) else { return nil }
      guard let share = record as? CKShare, share.publicPermission == .none else {
        throw Failure.invalidTrial
      }
      return share
    }

    private func fetchIfPresent(
      _ id: CKRecord.ID, in database: CKDatabase
    ) async throws -> CKRecord? {
      do {
        return try await database.record(for: id)
      } catch let error as CKError where error.code == .unknownItem {
        return nil
      }
    }

    private func activeGuest(in share: CKShare?) -> CKRecord.ID? {
      guard let share else { return nil }
      let guests = share.participants.filter {
        $0.role == .privateUser && $0.acceptanceStatus != .removed
      }
      guard guests.count == 1, let guest = guests.first, guest.permission == permission,
        guest.acceptanceStatus == .accepted
      else { return nil }
      return guest.userIdentity.userRecordID
    }

    func removeLedgerData(
      familyID: UUID, before generation: Int, in database: CKDatabase
    ) async throws {
      let zone = CKRecordZone.ID(zoneName: zoneName(for: familyID))
      let removableTypes: Set<String> = switch self {
      case .inbox: ["MemberRequestPilot", "MemberGoalsPilot", "ExpenseTrialRequest"]
      case .history: ["PersonalLedgerPilot", "ExpenseTrialHistory"]
      }
      var token: CKServerChangeToken?
      var removals = Set<CKRecord.ID>()
      do {
        repeat {
          let page = try await database.recordZoneChanges(
            inZoneWith: zone, since: token, desiredKeys: [], resultsLimit: 100)
          for (id, result) in page.modificationResultsByID where id.recordName != "HistoryMarker" {
            let record = try result.get().record
            guard removableTypes.contains(record.recordType) else { continue }
            let name = id.recordName.split(separator: "-")
            if name.first == "MemberRequestV3" || (name.first == "PersonalLedgerV1" && name.count > 1) {
              guard name.count > 1, let number = Int(name[1]), number < generation else {
                continue
              }
            }
            removals.insert(id)
          }
          removals.subtract(page.deletions.map(\.recordID))
          token = page.moreComing ? page.changeToken : nil
        } while token != nil
      } catch let error as CKError where error.code == .zoneNotFound {
        return
      }

      while !removals.isEmpty {
        let batch = Array(removals.prefix(100))
        let result = try await database.modifyRecords(
          saving: [], deleting: batch, atomically: false)
        for id in batch {
          guard let deleted = result.deleteResults[id] else { throw Failure.invalidTrial }
          do {
            try deleted.get()
          } catch let error as CKError where error.code == .unknownItem {
            continue
          }
        }
        removals.subtract(batch)
      }
    }

    func authorizedZone(
      in database: CKDatabase, family: FamilySharingStore.Membership, member: CKRecord.ID
    ) async throws -> CKRecordZone.ID {
      let zoneName = self.zoneName(for: family.familyID)
      let zone = family.isOwner
        ? CKRecordZone.ID(zoneName: zoneName)
        : CKRecordZone.ID(zoneName: zoneName, ownerName: family.id.ownerName)
      guard family.isOwner else {
        guard try await hasAcceptedAccess(zone, in: database) else {
          throw Failure.missingAccess
        }
        return zone
      }
      guard let share = try await existingShare(zone: zone, in: database),
        share.currentUserParticipant?.role == .owner,
        activeGuest(in: share) == member,
        share.participants.allSatisfy({
          $0.role == .owner || $0.acceptanceStatus == .removed
            || ($0.role == .privateUser && $0.userIdentity.userRecordID == member)
        })
      else { throw Failure.memberUnavailable }
      return zone
    }

    @MainActor
    func recoverAccess(
      for family: FamilySharingStore.Membership, in store: FamilySharingStore
    ) async throws {
      guard !family.isOwner, let url = try await store.expenseTrialLinks(in: family)[self]
      else { throw Failure.missingAccess }
      let container = store.container
      let result = try await container.shareMetadatas(for: [url])
      guard let metadata = try result[url]?.get(),
        matches(metadata, in: container),
        metadata.share.recordID.zoneID.zoneName == zoneName(for: family.familyID),
        metadata.share.recordID.zoneID.ownerName == family.id.ownerName
      else { throw Failure.invalidTrial }
      try await accept(metadata, in: store)
    }

    @MainActor
    func accept(_ metadata: CKShare.Metadata, in store: FamilySharingStore) async throws {
      let container = store.container
      let id = metadata.share.recordID
      guard matches(metadata, in: container),
        let scope = InvitationScope(zoneName: id.zoneID.zoneName)
      else { throw Failure.invalidTrial }
      if let familyID = scope.familyID {
        try await store.verifyExpenseTrialMembership(
          familyID: familyID, ownerName: id.zoneID.ownerName)
      }
      if metadata.participantStatus == .pending {
        let results = try await container.accept([metadata])
        guard let result = results[metadata] else { throw Failure.invalidTrial }
        _ = try result.get()
      }
      guard try await canAccess(id.zoneID, in: container.sharedCloudDatabase) else {
        throw Failure.missingAccess
      }
    }

    private func matches(_ metadata: CKShare.Metadata, in container: CKContainer) -> Bool {
      let id = metadata.share.recordID
      return metadata.containerIdentifier == container.containerIdentifier
        && InvitationScope(zoneName: id.zoneID.zoneName)?.trial == self
        && id.recordName == CKRecordNameZoneWideShare
        && metadata.share.publicPermission == .none && metadata.participantRole == .privateUser
        && metadata.participantPermission == permission
        && (metadata.participantStatus == .pending || metadata.participantStatus == .accepted)
    }

    private func hasAcceptedAccess(_ zone: CKRecordZone.ID, in database: CKDatabase) async throws
      -> Bool
    {
      do {
        return try await canAccess(zone, in: database)
      } catch let error as CKError
        where error.code == .zoneNotFound || error.code == .permissionFailure
      {
        return false
      }
    }

    private func canAccess(_ zone: CKRecordZone.ID, in database: CKDatabase) async throws -> Bool {
      let share = try await existingShare(zone: zone, in: database)
      guard let participant = share?.currentUserParticipant else { return false }
      return participant.role == .privateUser && participant.permission == permission
        && participant.acceptanceStatus == .accepted
    }

    @MainActor
    static func send(in store: FamilySharingStore, familyID: UUID?) async throws -> String {
      let container = store.container
      let database = container.sharedCloudDatabase
      let (inbox, history) = try await pairedZones(in: database, familyID: familyID)
      if let familyID {
        try await store.verifyExpenseTrialMembership(familyID: familyID, ownerName: inbox.ownerName)
      }
      _ = try await database.record(for: recordID("HistoryMarker", zone: history))
      let id = recordID("SampleRequest", zone: inbox)
      let user = try await container.userRecordID()
      if let existing = try await ExpenseSharingTrial.inbox.fetchIfPresent(id, in: database) {
        guard validRequest(existing, author: user) else { throw Failure.invalidTrial }
        return "La solicitud ficticia ya está en el buzón."
      }
      let record = CKRecord(recordType: "ExpenseTrialRequest", recordID: id)
      record["amount"] = 150
      _ = try await database.save(record)
      return "Solicitud ficticia enviada. El administrador puede comprobarla."
    }

    @MainActor
    static func checkReadOnly(in store: FamilySharingStore, familyID: UUID?) async throws -> String
    {
      let container = store.container
      let database = container.sharedCloudDatabase
      let (_, history) = try await pairedZones(in: database, familyID: familyID)
      if let familyID {
        try await store.verifyExpenseTrialMembership(
          familyID: familyID, ownerName: history.ownerName)
      }
      let marker = try await database.record(for: recordID("HistoryMarker", zone: history))
      marker["check"] = "Comprobación de prueba"
      do {
        _ = try await database.save(marker)
      } catch let error as CKError where error.code == .permissionFailure {
        return "iCloud rechazó el cambio al historial ficticio."
      }
      return "La comprobación falló: iCloud permitió editar el marcador ficticio."
    }

    private static func pairedZones(
      in database: CKDatabase, familyID: UUID?
    ) async throws -> (CKRecordZone.ID, CKRecordZone.ID) {
      let ids = try await database.allRecordZones().map { $0.zoneID }
      let inboxes = ids.filter { $0.zoneName == Self.inbox.zoneName(for: familyID) }
      let histories = ids.filter { $0.zoneName == Self.history.zoneName(for: familyID) }
      guard inboxes.count == 1, histories.count == 1,
        let inbox = inboxes.first, let history = histories.first,
        inbox.ownerName == history.ownerName,
        try await Self.inbox.canAccess(inbox, in: database),
        try await Self.history.canAccess(history, in: database)
      else { throw Failure.missingAccess }
      return (inbox, history)
    }

    private static func validRequest(_ record: CKRecord, author: CKRecord.ID) -> Bool {
      record.recordType == "ExpenseTrialRequest" && (record["amount"] as? Int) == 150
        && record.creatorUserRecordID == author && record.lastModifiedUserRecordID == author
    }

    @MainActor
    static func confirm(
      in store: FamilySharingStore, family: FamilySharingStore.Membership
    ) async throws -> String {
      let container = store.container
      let database = container.privateCloudDatabase
      let inbox = CKRecordZone.ID(zoneName: Self.inbox.zoneName(for: family.familyID))
      let history = CKRecordZone.ID(zoneName: Self.history.zoneName(for: family.familyID))
      let inboxShare = try await Self.inbox.existingShare(zone: inbox, in: database)
      let historyShare = try await Self.history.existingShare(zone: history, in: database)
      guard let author = Self.inbox.activeGuest(in: inboxShare),
        author == Self.history.activeGuest(in: historyShare),
        try await store.confirmedMembers(in: family).contains(where: { $0.id == author })
      else { throw Failure.missingAccess }
      let requestID = recordID("SampleRequest", zone: inbox)
      guard let request = try await Self.inbox.fetchIfPresent(requestID, in: database) else {
        return "El buzón está listo. Todavía no llegó el gasto ficticio."
      }
      guard validRequest(request, author: author) else { throw Failure.invalidTrial }
      let confirmedID = recordID("ConfirmedSample", zone: history)
      if let existing = try await Self.history.fetchIfPresent(confirmedID, in: database) {
        guard existing.recordType == "ExpenseTrialHistory", (existing["amount"] as? Int) == 150
        else { throw Failure.invalidTrial }
        return "El gasto ya estaba confirmado. No se agregó otro movimiento."
      }
      let entry = CKRecord(recordType: "ExpenseTrialHistory", recordID: confirmedID)
      entry["amount"] = 150
      _ = try await database.save(entry)
      return "Gasto ficticio confirmado en el historial de solo lectura."
    }

    enum Failure: Error {
      case invalidTrial
      case missingAccess
      case memberUnavailable
      case trialAssigned
    }

    static func message(for error: Error) -> String {
      switch error as? Failure {
      case .invalidTrial: return AppLanguage.text("Los datos o permisos no coinciden con el acceso solicitado.")
      case .missingAccess: return AppLanguage.text("Falta confirmar ambas invitaciones con la misma cuenta.")
      case .memberUnavailable: return AppLanguage.text("iCloud no confirmó el acceso de este miembro a la familia.")
      case .trialAssigned: return AppLanguage.text("Este acceso ya está asignado a otro miembro de la familia.")
      case nil:
        if let cloudError = error as? CKError {
          return AppLanguage.format("iCloud no confirmó esta operación (código %lld).", cloudError.code.rawValue)
        }
        return AppLanguage.text("No se pudo completar la operación.")
      }
    }
  }
#endif
