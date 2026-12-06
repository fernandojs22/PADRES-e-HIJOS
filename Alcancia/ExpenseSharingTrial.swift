#if DEBUG
  import CloudKit
  import SwiftUI

  enum ExpenseSharingTrial: String, CaseIterable, Identifiable {
    case inbox = "ExpenseInboxTrialV1"
    case history = "ExpenseHistoryTrialV1"

    var id: Self { self }
    var title: String {
      switch self {
      case .inbox: return "Buzón de gastos de prueba"
      case .history: return "Historial de gastos de prueba"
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

    struct PreparedLink: Identifiable {
      let id: ExpenseSharingTrial
      let url: URL
    }

    private func zoneName(for familyID: UUID?) -> String {
      familyID.map { rawValue + "-" + $0.uuidString } ?? rawValue
    }

    private static func recordID(_ name: String, zone: CKRecordZone.ID) -> CKRecord.ID {
      CKRecord.ID(recordName: name, zoneID: zone)
    }

    @MainActor
    static func prepareLinks(
      for member: FamilySharingStore.ExpenseTrialMember,
      in family: FamilySharingStore.Membership,
      store: FamilySharingStore
    ) async throws -> [PreparedLink] {
      guard try await store.expenseTrialMembers(in: family).contains(where: { $0.id == member.id })
      else { throw Failure.memberUnavailable }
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
            $0.role == .privateUser && $0.userIdentity.userRecordID == member.id
              && $0.permission == trial.permission
          })
        else { throw Failure.trialAssigned }
        shares.append((trial, share))
      }

      var links: [PreparedLink] = []
      for (trial, share) in shares {
        var sharedRecord = share
        if !share.participants.contains(where: {
          $0.role == .privateUser && $0.userIdentity.userRecordID == member.id
            && $0.acceptanceStatus != .removed
        }) {
          let participant = try await container.shareParticipant(forUserRecordID: member.id)
          guard participant.userIdentity.userRecordID == member.id,
            try await store.expenseTrialMembers(in: family).contains(where: { $0.id == member.id })
          else { throw Failure.memberUnavailable }
          participant.role = .privateUser
          participant.permission = trial.permission
          share.addParticipant(participant)
          guard let saved = try await database.save(share) as? CKShare
          else { throw Failure.invalidTrial }
          sharedRecord = saved
        }
        guard let url = sharedRecord.url else { throw Failure.invalidTrial }
        links.append(PreparedLink(id: trial, url: url))
      }
      return links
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

    @MainActor
    func accept(_ metadata: CKShare.Metadata, in store: FamilySharingStore) async throws {
      let container = store.container
      let id = metadata.share.recordID
      guard metadata.containerIdentifier == container.containerIdentifier,
        let scope = InvitationScope(zoneName: id.zoneID.zoneName), scope.trial == self,
        id.recordName == CKRecordNameZoneWideShare,
        metadata.share.publicPermission == .none, metadata.participantRole == .privateUser,
        metadata.participantPermission == permission,
        metadata.participantStatus == .pending || metadata.participantStatus == .accepted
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
        try await store.expenseTrialMembers(in: family).contains(where: { $0.id == author })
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
      case .invalidTrial: return "Los datos o permisos no coinciden con la prueba."
      case .missingAccess: return "Falta confirmar ambas invitaciones con la misma cuenta."
      case .memberUnavailable: return "iCloud no confirmó el acceso de este miembro a la familia."
      case .trialAssigned: return "Esta prueba ya está asignada a otro miembro de la familia."
      case nil:
        if let cloudError = error as? CKError {
          return "iCloud no confirmó esta operación (código \(cloudError.code.rawValue))."
        }
        return "No se pudo completar la operación de prueba."
      }
    }
  }
#endif
