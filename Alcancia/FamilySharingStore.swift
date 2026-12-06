#if DEBUG
  import CloudKit
  import Observation

  @MainActor
  @Observable
  final class FamilySharingStore {
    struct Membership: Identifiable, Equatable {
      let id: CKRecordZone.ID
      let familyID: UUID
      let isOwner: Bool
    }

    struct Invitation: Identifiable {
      let id = UUID()
      let metadata: CKShare.Metadata
    }

    private struct ConfirmedInvitation {
      let id: UUID
      let membership: Membership
    }

    private struct OwnFamilySlot {
      let zoneID: CKRecordZone.ID
      let membership: Membership?
      let followsArchive: Bool
    }

    enum InvitationSummary {
      case empty
      case participants(pending: [PendingInvitation], accepted: Int, removed: Int, unknown: Int)
      case unavailable
    }

    struct PendingInvitation: Identifiable {
      let id: CKShare.Participant.ID
      let recipient: String?
      let isOneTimeLink: Bool

      var title: String {
        recipient
          ?? (isOneTimeLink ? "Enlace sin usar" : "Invitación sin destinatario identificado")
      }
    }

    struct ExpenseTrialMember: Identifiable {
      let id: CKRecord.ID
      let name: String
    }

    static let shared = FamilySharingStore()
    private static let zoneName = "FamilySharingTrialV1"
    private static let successorZonePrefix = zoneName + "-"
    private static let recordName = "Family"
    private static let recordType = "FamilySharingTrial"

    @ObservationIgnored lazy var container = CKContainer(
      identifier: "iCloud.do.fernandojs.cofredesuenos.pruebas")

    private(set) var memberships: [Membership] = []
    private(set) var ownFamilyIsArchived = false
    private(set) var isBusy = false
    private(set) var status = "Acceso sin comprobar."
    private(set) var share: CKShare?
    private var confirmedInvitation: ConfirmedInvitation?
    private(set) var invitationSummary: InvitationSummary?
    private var refreshNeeded = false
    private var accountRevision = 0
    private var diagnosticStep = ""
    var invitation: Invitation?

    private init() {}

    func receive(_ metadata: CKShare.Metadata) {
      guard invitation?.metadata.share.recordID != metadata.share.recordID else { return }
      confirmedInvitation = nil
      invitation = Invitation(metadata: metadata)
    }

    func refresh() async {
      guard !isBusy else {
        refreshNeeded = true
        return
      }
      await perform {
        try await self.loadMemberships()
      }
    }

    func confirmedMembership(for invitation: Invitation) -> Membership? {
      guard !isBusy, let confirmedInvitation, confirmedInvitation.id == invitation.id,
        memberships.contains(confirmedInvitation.membership)
      else { return nil }
      return confirmedInvitation.membership
    }

    func createFamily() async {
      await perform {
        let database = self.container.privateCloudDatabase
        self.diagnosticStep = "Consultar familia propia"
        let slot = try await self.readOwnFamilySlot(in: database)
        if slot.membership != nil {
          try await self.loadMemberships()
          return
        }

        self.diagnosticStep = "Consultar zona privada"
        do {
          _ = try await database.recordZone(for: slot.zoneID)
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .unknownItem
        {
          self.diagnosticStep = "Crear zona privada"
          _ = try await database.save(CKRecordZone(zoneID: slot.zoneID))
        }

        self.diagnosticStep = "Guardar familia privada"
        let family = CKRecord(
          recordType: Self.recordType, recordID: self.recordID(in: slot.zoneID))
        family["familyID"] = UUID().uuidString
        do {
          _ = try await database.save(family)
        } catch let error as CKError where error.code == .serverRecordChanged {
          _ = try await self.readFamily(in: slot.zoneID, database: database, isOwner: true)
        }
        try await self.loadMemberships()
      }
    }

    func prepareShareManagement(for family: Membership) async {
      await perform {
        self.share = nil
        let database = self.container.privateCloudDatabase
        _ = try await self.readOwnedFamily(family, in: database)
        self.share = try await self.readOwnedShare(in: family.id, database: database)
        try await self.loadMemberships()
        self.status =
          self.share == nil ? "Todavía no hay invitaciones." : "Invitación privada lista."
      }
    }

    func expenseTrialMembers(in family: Membership) async throws -> [ExpenseTrialMember] {
      let database = container.privateCloudDatabase
      _ = try await readOwnedFamily(family, in: database)
      guard let share = try await readOwnedShare(in: family.id, database: database)
      else { return [] }
      return share.participants.enumerated().compactMap { index, participant in
        guard participant.role == .privateUser, participant.acceptanceStatus == .accepted,
          participant.permission == .readOnly, let id = participant.userIdentity.userRecordID
        else { return nil }
        let name = participant.userIdentity.nameComponents?.formatted()
          .trimmingCharacters(in: .whitespacesAndNewlines)
        return ExpenseTrialMember(
          id: id,
          name: name.flatMap { $0.isEmpty ? nil : $0 }
            ?? "Miembro \(index + 1)")
      }
    }

    func verifyExpenseTrialMembership(familyID: UUID, ownerName: String) async throws {
      let zones = try await container.sharedCloudDatabase.allRecordZones()
      for zone in zones where zone.zoneID.ownerName == ownerName && Self.isFamilyZone(zone.zoneID) {
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
        if try await readSharedMembership(shareID: shareID)?.familyID == familyID { return }
      }
      throw ExpenseSharingTrial.Failure.memberUnavailable
    }

    func invite(email: String, to family: Membership) async -> URL? {
      var invitationURL: URL?
      let success = await perform {
        let database = self.container.privateCloudDatabase
        let familyRecord = try await self.readOwnedFamily(family, in: database)

        self.diagnosticStep = "Buscar cuenta invitada"
        let results = try await self.container.shareParticipants(forEmailAddresses: [email])
        guard let result = results[email] else { throw Failure.emailUnavailable }
        let participant = try result.get()
        guard participant.userIdentity.hasiCloudAccount else { throw Failure.emailUnavailable }
        let account = try await self.container.userRecordID()
        guard participant.userIdentity.userRecordID != account else { throw Failure.inviteOwner }
        let existingShare = try await self.readOwnedShare(in: family.id, database: database)
        let share = existingShare ?? CKShare(recordZoneID: family.id)
        if let userID = participant.userIdentity.userRecordID,
          let existing = share.participants.first(where: { $0.userIdentity.userRecordID == userID })
        {
          guard existing.role != .owner else { throw Failure.inviteOwner }
          if existing.acceptanceStatus == .accepted {
            try await self.loadMemberships()
            self.status = "Esta persona ya tiene acceso a la familia."
            return
          }
          if existing.acceptanceStatus == .pending && existing.permission == .readOnly,
            let url = share.url
          {
            try await self.loadMemberships()
            invitationURL = url
            self.status = "La invitación ya estaba preparada."
            return
          }
        }

        self.diagnosticStep = "Preparar invitación privada"
        if existingShare == nil {
          share.publicPermission = .none
          share[CKShare.SystemFieldKey.title] = "Familia de prueba"
          familyRecord["invitationRevision"] = UUID().uuidString
        }
        participant.role = .privateUser
        participant.permission = .readOnly
        share.addParticipant(participant)

        let url: URL
        do {
          let records = existingShare == nil ? [familyRecord, share] : [share]
          let write = try await database.modifyRecords(saving: records, deleting: [])
          guard let savedShare = try write.saveResults[share.recordID]?.get() as? CKShare,
            let savedURL = savedShare.url
          else { throw Failure.invalidShare }
          if existingShare == nil {
            guard let savedFamily = write.saveResults[familyRecord.recordID]
            else { throw Failure.invalidShare }
            _ = try savedFamily.get()
          }
          url = savedURL
        } catch let error as CKError where error.code == .invalidArguments {
          try await self.loadMemberships()
          self.status = "iCloud rechazó la preparación del enlace (CloudKit 12)."
          return
        }
        try await self.loadMemberships()
        invitationURL = url
        self.status = "Invitación preparada. Ya puedes compartir el enlace."
      }
      return success && memberships.contains(family) ? invitationURL : nil
    }

    func closeFamily(_ family: Membership) async -> Bool {
      await perform {
        let database = self.container.privateCloudDatabase
        let record = try await self.readOwnedFamily(family, in: database)
        let share = try await self.readOwnedShare(in: family.id, database: database)
        self.diagnosticStep = "Cerrar familia propia"
        record["archived"] = true
        let ids = share.map { [$0.recordID] } ?? []
        let result = try await database.modifyRecords(saving: [record], deleting: ids)
        guard let saved = result.saveResults[record.recordID] else { throw Failure.invalidShare }
        _ = try saved.get()
        for id in ids {
          guard let deleted = result.deleteResults[id] else { throw Failure.invalidShare }
          try deleted.get()
        }
        try await self.loadMemberships()
        self.status = "La familia propia de prueba se cerró."
      }
    }

    func cancelPendingInvitation(_ invitation: PendingInvitation, in family: Membership) async {
      await perform {
        let database = self.container.privateCloudDatabase
        _ = try await self.readOwnedFamily(family, in: database)
        let share = try await self.readOwnedShare(in: family.id, database: database)
        if let share,
          let participant = share.participants.first(where: {
            $0.participantID == invitation.id && $0.role == .privateUser
              && $0.acceptanceStatus == .pending
          })
        {
          self.diagnosticStep = "Cancelar invitación pendiente"
          share.removeParticipant(participant)
          let resultMessage: String
          do {
            _ = try await database.save(share)
            resultMessage = "Invitación cancelada."
          } catch let error as CKError where error.code == .invalidArguments {
            resultMessage =
              "iCloud rechazó la cancelación. Revisa la invitación en el panel de Apple."
          } catch {
            resultMessage = self.message(for: error)
          }
          try await self.loadMemberships()
          self.status = resultMessage
        } else {
          try await self.loadMemberships()
          self.status = "La invitación ya no está pendiente. Revisa su estado actual."
        }
      }
    }

    func finishSharing(failed: Bool) async {
      share = nil
      await refresh()
      if failed {
        status = "Apple no confirmó el cambio de la invitación. Vuelve a comprobar."
      }
    }

    func accept(_ invitation: Invitation) async {
      await perform {
        let metadata = invitation.metadata
        let shareID = metadata.share.recordID
        guard metadata.containerIdentifier == self.container.containerIdentifier,
          Self.isFamilyZone(shareID.zoneID),
          shareID.recordName == CKRecordNameZoneWideShare
        else { throw Failure.invalidShare }
        guard metadata.share.publicPermission == .none,
          metadata.participantRole == .privateUser,
          metadata.participantStatus == .pending || metadata.participantStatus == .accepted
        else { throw Failure.invitationUnavailable }
        guard metadata.participantPermission == .readOnly else {
          throw Failure.readOnlyRequired
        }

        self.diagnosticStep = "Consultar invitación en la base compartida"
        var membership = try await self.readSharedMembership(shareID: shareID)
        if membership == nil && metadata.participantStatus == .pending {
          self.diagnosticStep = "Aceptar invitación"
          let results = try await self.container.accept([metadata])
          guard let result = results[metadata] else { throw Failure.invalidShare }
          let acceptedShare = try result.get()
          self.diagnosticStep = "Confirmar familia compartida"
          membership = try await self.readSharedMembership(shareID: acceptedShare.recordID)
        }
        guard let membership else { throw Failure.sharedAccessPending }
        self.memberships = [membership]
        self.confirmedInvitation = ConfirmedInvitation(id: invitation.id, membership: membership)
        self.status = "¡Listo! Ya tienes acceso a la familia de prueba."
      }
    }

    func invalidateAccount() {
      accountRevision += 1
      memberships = []
      ownFamilyIsArchived = false
      share = nil
      invitationSummary = nil
      invitation = nil
      confirmedInvitation = nil
      status = "Vuelve a comprobar tu acceso a iCloud."
    }

    @discardableResult
    private func perform(_ operation: () async throws -> Void) async -> Bool {
      guard !isBusy else { return false }
      isBusy = true
      let revision = accountRevision
      memberships = []
      invitationSummary = nil
      status = "Esperando confirmación de iCloud…"
      var succeeded = false
      do {
        diagnosticStep = "Comprobar disponibilidad"
        guard try await container.accountStatus() == .available else {
          throw Failure.accountUnavailable
        }
        diagnosticStep = "Identificar cuenta"
        let account = try await container.userRecordID()
        guard revision == accountRevision else { throw Failure.accountChanged }
        diagnosticStep = "Consultar acceso"
        try await operation()
        diagnosticStep = "Verificar cuenta"
        guard try await container.userRecordID() == account, revision == accountRevision else {
          invalidateAccount()
          throw Failure.accountChanged
        }
        succeeded = true
      } catch {
        memberships = []
        share = nil
        invitationSummary = nil
        confirmedInvitation = nil
        status = message(for: error)
      }
      isBusy = false
      if refreshNeeded {
        refreshNeeded = false
        await refresh()
      }
      return succeeded && revision == accountRevision
    }

    private func loadMemberships() async throws {
      let privateDatabase = container.privateCloudDatabase
      let sharedDatabase = container.sharedCloudDatabase
      var confirmed: [Membership] = []
      diagnosticStep = "Leer familia privada"
      let slot = try await readOwnFamilySlot(in: privateDatabase)
      ownFamilyIsArchived = slot.membership == nil && slot.followsArchive
      if let ownedFamily = slot.membership {
        confirmed.append(ownedFamily)
        invitationSummary = await readInvitationSummary(
          in: ownedFamily.id, database: privateDatabase)
      }
      diagnosticStep = "Consultar zonas compartidas"
      for zone in try await sharedDatabase.allRecordZones() where Self.isFamilyZone(zone.zoneID) {
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
        if let membership = try await readSharedMembership(shareID: shareID) {
          confirmed.append(membership)
        }
      }
      memberships = confirmed
      status =
        confirmed.isEmpty
        ? "No hay una familia de prueba disponible para esta cuenta."
        : "Acceso confirmado por iCloud."
    }

    private func readOwnFamilySlot(in database: CKDatabase) async throws -> OwnFamilySlot {
      let firstZone = CKRecordZone.ID(zoneName: Self.zoneName)
      var zoneID = firstZone
      var visited: Set<CKRecordZone.ID> = []
      while visited.insert(zoneID).inserted {
        let record: CKRecord
        do {
          record = try await database.record(for: recordID(in: zoneID))
        } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound
        {
          return OwnFamilySlot(zoneID: zoneID, membership: nil, followsArchive: zoneID != firstZone)
        }
        let familyID = try familyIdentifier(from: record)
        if (record["archived"] as? Bool) != true {
          let membership = Membership(id: zoneID, familyID: familyID, isOwner: true)
          return OwnFamilySlot(
            zoneID: zoneID, membership: membership, followsArchive: zoneID != firstZone)
        }
        // Keep the successor stable across devices and retries.
        zoneID = CKRecordZone.ID(zoneName: Self.successorZonePrefix + familyID.uuidString)
      }
      throw Failure.invalidShare
    }

    private static func isFamilyZone(_ id: CKRecordZone.ID) -> Bool {
      if id.zoneName == zoneName { return true }
      guard id.zoneName.hasPrefix(successorZonePrefix) else { return false }
      return UUID(uuidString: String(id.zoneName.dropFirst(successorZonePrefix.count))) != nil
    }

    private func readOwnedFamily(_ family: Membership, in database: CKDatabase) async throws
      -> CKRecord
    {
      guard family.isOwner, Self.isFamilyZone(family.id) else { throw Failure.invalidShare }
      let record = try await database.record(for: recordID(in: family.id))
      guard try activeMembership(from: record, isOwner: true) == family
      else { throw Failure.invalidShare }
      return record
    }

    private func readInvitationSummary(in zoneID: CKRecordZone.ID, database: CKDatabase) async
      -> InvitationSummary
    {
      do {
        guard let share = try await readOwnedShare(in: zoneID, database: database)
        else { return .empty }
        let guests = share.participants.filter { $0.role == .privateUser }
        guard !guests.isEmpty else { return .empty }
        let pending = guests.filter { $0.acceptanceStatus == .pending }.map { participant in
          let identity = participant.userIdentity
          let recipient = [
            identity.nameComponents?.formatted(), identity.lookupInfo?.emailAddress,
            identity.lookupInfo?.phoneNumber,
          ].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
          let id = participant.participantID
          let isOneTimeLink =
            if #available(iOS 26, *) { share.oneTimeURL(for: id) != nil } else { false }
          return PendingInvitation(id: id, recipient: recipient, isOneTimeLink: isOneTimeLink)
        }
        let accepted = guests.filter { $0.acceptanceStatus == .accepted }.count
        let removed = guests.filter { $0.acceptanceStatus == .removed }.count
        return .participants(
          pending: pending, accepted: accepted, removed: removed,
          unknown: guests.count - pending.count - accepted - removed)
      } catch {
        return .unavailable
      }
    }

    private func readOwnedShare(in zoneID: CKRecordZone.ID, database: CKDatabase) async throws
      -> CKShare?
    {
      let zone = try await database.recordZone(for: zoneID)
      guard let reference = zone.share else { return nil }
      guard let share = try await database.record(for: reference.recordID) as? CKShare,
        share.publicPermission == .none, share.currentUserParticipant?.role == .owner
      else { throw Failure.invalidShare }
      return share
    }

    private func readSharedMembership(shareID: CKRecord.ID) async throws -> Membership? {
      let database = container.sharedCloudDatabase
      do {
        guard let share = try await database.record(for: shareID) as? CKShare,
          share.publicPermission == .none,
          let participant = share.currentUserParticipant,
          participant.role == .privateUser, participant.permission == .readOnly,
          participant.acceptanceStatus == .accepted
        else { return nil }
        return try await readFamily(in: shareID.zoneID, database: database, isOwner: false)
      } catch let error as CKError
        where error.code == .unknownItem || error.code == .zoneNotFound
        || error.code == .permissionFailure
      {
        return nil
      } catch Failure.familyClosed {
        return nil
      }
    }

    private func readFamily(
      in zoneID: CKRecordZone.ID, database: CKDatabase, isOwner: Bool
    ) async throws -> Membership {
      let record = try await database.record(for: recordID(in: zoneID))
      return try activeMembership(from: record, isOwner: isOwner)
    }

    private func activeMembership(from record: CKRecord, isOwner: Bool) throws -> Membership {
      let id = try familyIdentifier(from: record)
      guard (record["archived"] as? Bool) != true else { throw Failure.familyClosed }
      return Membership(id: record.recordID.zoneID, familyID: id, isOwner: isOwner)
    }

    private func familyIdentifier(from record: CKRecord) throws -> UUID {
      guard record.recordType == Self.recordType, let value = record["familyID"] as? String,
        let id = UUID(uuidString: value)
      else { throw Failure.invalidShare }
      return id
    }

    private func recordID(in zoneID: CKRecordZone.ID) -> CKRecord.ID {
      CKRecord.ID(recordName: Self.recordName, zoneID: zoneID)
    }

    private func message(for error: Error) -> String {
      if let failure = error as? Failure {
        switch failure {
        case .accountUnavailable:
          return "Activa iCloud en este iPhone y vuelve a intentar."
        case .accountChanged:
          return "Vuelve a comprobar tu acceso a iCloud."
        case .invalidShare:
          return "El enlace no corresponde a una familia de prueba de Cofre de Sueños."
        case .invitationUnavailable:
          return "La invitación privada no está disponible para esta cuenta de iCloud."
        case .readOnlyRequired:
          return "Pide al administrador que cambie tu permiso a solo lectura."
        case .sharedAccessPending:
          return "iCloud aún no confirma el acceso. Vuelve a intentar desde esta invitación."
        case .emailUnavailable:
          return "iCloud no pudo identificar una cuenta con ese correo."
        case .inviteOwner:
          return "Ese correo corresponde a tu propia cuenta de iCloud."
        case .familyClosed:
          return "Tu familia de prueba ya está cerrada."
        }
      }
      let code = (error as? CKError)?.code
      switch code {
      case .networkUnavailable, .networkFailure, .serviceUnavailable:
        return "No pudimos conectar con iCloud. Comprueba tu conexión y vuelve a intentar."
      case .permissionFailure, .unknownItem, .zoneNotFound:
        return "iCloud no confirmó el acceso. La invitación puede haber sido retirada."
      default:
        if let code {
          return "iCloud no confirmó la operación. \(diagnosticStep) (CloudKit \(code.rawValue))."
        }
        return "iCloud no confirmó la operación. Vuelve a intentar."
      }
    }

    private enum Failure: Error {
      case accountUnavailable
      case accountChanged
      case invalidShare
      case invitationUnavailable
      case readOnlyRequired
      case sharedAccessPending
      case emailUnavailable
      case inviteOwner
      case familyClosed
    }
  }
#endif
