#if DEBUG
  import CloudKit
  import Observation

  @MainActor
  @Observable
  final class FamilySharingStore {
    struct Membership: Identifiable {
      let id: CKRecordZone.ID
      let familyID: UUID
      let isOwner: Bool
    }

    struct Invitation: Identifiable {
      let id = UUID()
      let metadata: CKShare.Metadata
    }

    static let shared = FamilySharingStore()
    private static let zoneName = "FamilySharingTrialV1"
    private static let recordName = "Family"
    private static let recordType = "FamilySharingTrial"

    let zoneID = CKRecordZone.ID(zoneName: zoneName)
    @ObservationIgnored lazy var container = CKContainer(
      identifier: "iCloud.do.fernandojs.cofredesuenos.pruebas")

    private(set) var memberships: [Membership] = []
    private(set) var isBusy = false
    private(set) var status = "Acceso sin comprobar."
    private(set) var share: CKShare?
    private(set) var confirmedInvitation: UUID?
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

    func createFamily() async {
      await perform {
        let database = self.container.privateCloudDatabase
        self.diagnosticStep = "Consultar zona privada"
        do {
          _ = try await database.recordZone(for: self.zoneID)
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .unknownItem
        {
          self.diagnosticStep = "Crear zona privada"
          _ = try await database.save(CKRecordZone(zoneID: self.zoneID))
        }
        self.diagnosticStep = "Leer familia privada"
        do {
          _ = try await self.readFamily(in: self.zoneID, database: database, isOwner: true)
        } catch let error as CKError where error.code == .unknownItem {
          self.diagnosticStep = "Guardar familia privada"
          let family = CKRecord(
            recordType: Self.recordType, recordID: self.recordID(in: self.zoneID))
          family["familyID"] = UUID().uuidString
          _ = try await database.save(family)
        }
        try await self.loadMemberships()
      }
    }

    func prepareShare(create: Bool) async {
      await perform {
        let database = self.container.privateCloudDatabase
        _ = try await self.readFamily(in: self.zoneID, database: database, isOwner: true)
        let zone = try await database.recordZone(for: self.zoneID)
        if let reference = zone.share {
          guard let existing = try await database.record(for: reference.recordID) as? CKShare,
            existing.publicPermission == .none
          else { throw Failure.invalidShare }
          self.share = existing
        } else if create {
          let newShare = CKShare(recordZoneID: self.zoneID)
          newShare.publicPermission = .none
          newShare[CKShare.SystemFieldKey.title] = "Familia de prueba"
          guard let savedShare = try await database.save(newShare) as? CKShare else {
            throw Failure.invalidShare
          }
          self.share = savedShare
        }
        try await self.loadMemberships()
        self.status =
          self.share == nil ? "Todavía no hay invitaciones." : "Invitación privada lista."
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
          shareID.zoneID.zoneName == Self.zoneName,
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
        self.confirmedInvitation = invitation.id
        self.status = "¡Listo! Ya tienes acceso a la familia de prueba."
      }
    }

    func invalidateAccount() {
      accountRevision += 1
      memberships = []
      share = nil
      invitation = nil
      confirmedInvitation = nil
      status = "Vuelve a comprobar tu acceso a iCloud."
    }

    private func perform(_ operation: () async throws -> Void) async {
      guard !isBusy else { return }
      isBusy = true
      let revision = accountRevision
      memberships = []
      status = "Esperando confirmación de iCloud…"
      do {
        diagnosticStep = "Comprobar disponibilidad"
        guard try await container.accountStatus() == .available else {
          throw Failure.accountUnavailable
        }
        diagnosticStep = "Identificar cuenta"
        let account = try await container.userRecordID()
        diagnosticStep = "Consultar acceso"
        try await operation()
        diagnosticStep = "Verificar cuenta"
        guard try await container.userRecordID() == account, revision == accountRevision else {
          invalidateAccount()
          throw Failure.accountUnavailable
        }
      } catch {
        memberships = []
        share = nil
        confirmedInvitation = nil
        status = message(for: error)
      }
      isBusy = false
      if refreshNeeded {
        refreshNeeded = false
        await refresh()
      }
    }

    private func loadMemberships() async throws {
      let privateDatabase = container.privateCloudDatabase
      let sharedDatabase = container.sharedCloudDatabase
      var confirmed: [Membership] = []
      diagnosticStep = "Leer familia privada"
      do {
        confirmed.append(try await readFamily(in: zoneID, database: privateDatabase, isOwner: true))
      } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
        // La cuenta todavía no tiene familia de prueba propia.
      }
      diagnosticStep = "Consultar zonas compartidas"
      for zone in try await sharedDatabase.allRecordZones()
      where zone.zoneID.zoneName == Self.zoneName {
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
      }
    }

    private func readFamily(
      in zoneID: CKRecordZone.ID, database: CKDatabase, isOwner: Bool
    ) async throws -> Membership {
      let record = try await database.record(for: recordID(in: zoneID))
      guard record.recordType == Self.recordType, let value = record["familyID"] as? String,
        let id = UUID(uuidString: value)
      else { throw Failure.invalidShare }
      return Membership(id: zoneID, familyID: id, isOwner: isOwner)
    }

    private func recordID(in zoneID: CKRecordZone.ID) -> CKRecord.ID {
      CKRecord.ID(recordName: Self.recordName, zoneID: zoneID)
    }

    private func message(for error: Error) -> String {
      if let failure = error as? Failure {
        switch failure {
        case .accountUnavailable:
          return "Activa iCloud en este iPhone y vuelve a intentar."
        case .invalidShare:
          return "El enlace no corresponde a una familia de prueba de Cofre de Sueños."
        case .invitationUnavailable:
          return "La invitación privada no está disponible para esta cuenta de iCloud."
        case .readOnlyRequired:
          return "Pide al administrador que cambie tu permiso a solo lectura."
        case .sharedAccessPending:
          return "iCloud aún no confirma el acceso. Vuelve a intentar desde esta invitación."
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
      case invalidShare
      case invitationUnavailable
      case readOnlyRequired
      case sharedAccessPending
    }
  }
#endif
