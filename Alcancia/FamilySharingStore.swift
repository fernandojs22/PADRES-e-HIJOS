#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import CryptoKit
  import Foundation
  import Observation
  import UIKit

  @MainActor
  @Observable
  final class FamilySharingStore {
    struct Membership: Identifiable, Equatable {
      let id: CKRecordZone.ID
      let familyID: UUID
      let isOwner: Bool
      var ownerDisplayName: String?
      var ownerGivenName: String? = nil
      var familyName: String? = nil
      var ownerNickname: String? = nil

      static func == (left: Self, right: Self) -> Bool {
        left.id == right.id && left.familyID == right.familyID && left.isOwner == right.isOwner
      }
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
      var isClosing = false
      var notificationPreferences: FamilyNotificationPreferences? = nil
    }

    enum InvitationSummary: Equatable {
      case empty
      case participants([InvitationParticipant])
      case unavailable
    }

    struct InvitationParticipant: Equatable, Identifiable {
      enum Status: Int {
        case pending, accepted, removed, unknown
      }

      let id: CKShare.Participant.ID
      let recipient: String?
      let status: Status
      let isOneTimeLink: Bool

      var title: String {
        if let recipient { return recipient }
        if status == .accepted { return "Miembro confirmado" }
        if isOneTimeLink && status == .pending { return "Enlace sin usar" }
        return "Invitación sin destinatario identificado"
      }
    }

    struct ConfirmedMember: Equatable, Identifiable {
      let id: CKRecord.ID
      let name: String
    }

    enum SessionVerification {
      case confirmed(accountKey: String)
      case ended
      case pending(verifiedAccountKey: String? = nil)
    }

    enum MemberExitPolicy {
      case allowed
      case protected(MemberExitPIN)
      case accessEnded
    }

    static let shared = FamilySharingStore()
    private static let zoneName = "FamilySharingTrialV1"
    private static let successorZonePrefix = zoneName + "-"
    private static let recordName = "Family"
    private static let recordType = "FamilySharingTrial"
    private static let deferredExpenseField = "deferredExpenseParticipant"
    private static let ledgerRecipientField = "personalHistoryRecipient"
    private static let ledgerGenerationField = "ledgerGeneration"
    private static let ledgerResetField = "ledgerResetPending"
    private static let quickAmountsField = "quickAmounts"

    @ObservationIgnored lazy var container = CKContainer(
      identifier: "iCloud.do.fernandojs.cofredesuenos.pruebas")

    private(set) var memberships: [Membership] = []
    private(set) var ownFamilyIsArchived = false
    private(set) var closingFamilyID: UUID?
    private(set) var isBusy = false
    private(set) var ledgerAccessNeedsCheck = false
    private(set) var status = "Acceso sin comprobar."
    private(set) var share: CKShare?
    private var confirmedInvitation: ConfirmedInvitation?
    private var notificationSettings: [UUID: FamilyNotificationPreferences] = [:]
    private var quickAmountSnapshots: [String: FamilyQuickAmounts.Snapshot] = [:]
    private var invitationSummary: InvitationSummary?
    private var invitationSummaryFamilyID: UUID?
    private(set) var deferredExpensePending = false
    private(set) var memberExpensePending = false
    private(set) var accountLedgerKey: String?
    private var refreshNeeded = false
    private var accountRevision = 0
    @ObservationIgnored private var preparedMemberExit: (
      family: Membership, accountKey: String, deadline: ContinuousClock.Instant
    )?
    @ObservationIgnored private var memberExitRevision = 0
    private var diagnosticStep = ""
    private var registeringSubscriptions = false
    private var subscriptionsReady = false
    var invitation: Invitation?

    @ObservationIgnored private var ledgerObserver: (id: UUID, refresh: () async -> Bool)?
    private var remoteRefreshNeeded = false

    private init() {}

    func observeLedgerChanges(id: UUID, refresh: @escaping () async -> Bool) {
      ledgerObserver = (id, refresh)
    }

    func stopObservingLedgerChanges(id: UUID) {
      if ledgerObserver?.id == id { ledgerObserver = nil }
    }

    func receive(_ metadata: CKShare.Metadata) {
      #if !DEBUG
        guard Self.isFamilyZone(metadata.share.recordID.zoneID) else { return }
      #endif
      guard invitation?.metadata.share.recordID != metadata.share.recordID else { return }
      confirmedInvitation = nil
      memberExpensePending = false
      invitation = Invitation(metadata: metadata)
    }

    func refresh(includingLedger: Bool = false) async {
      guard !isBusy else {
        refreshNeeded = true
        remoteRefreshNeeded = remoteRefreshNeeded || includingLedger
        return
      }
      let verified = await perform(keepingMembershipsWhileChecking: true) {
        try await self.loadMemberships()
      }
      if verified && includingLedger { _ = await ledgerObserver?.refresh() }
    }

    func verifyRememberedSession(_ selection: FamilySessionSelection) async -> SessionVerification {
      let revision = accountRevision
      do {
        let availability = try await container.accountStatus()
        guard revision == accountRevision, !Task.isCancelled else { return .pending() }
        if availability == .noAccount {
          invalidateAccount()
          return .ended
        }
        guard availability == .available else { return .pending() }

        let account = try await container.userRecordID()
        guard revision == accountRevision, !Task.isCancelled else { return .pending() }
        let key = Self.ledgerKey(for: account)
        guard selection.accepts(accountKey: key) else {
          invalidateAccount()
          return .ended
        }

        while isBusy {
          try await Task.sleep(for: .milliseconds(250))
        }
        guard revision == accountRevision, !Task.isCancelled else { return .pending() }
        var temporaryFailure = false
        let verified = await perform(
          keepingMembershipsWhileChecking: true, expectedAccount: account,
          onFailure: { temporaryFailure = Self.isTemporarySessionError($0) }
        ) {
          try await self.loadMemberships()
        }
        guard verified, !Task.isCancelled, accountLedgerKey == key
        else {
          let canUseLocal = temporaryFailure && revision == accountRevision && !Task.isCancelled
            && selection.accountKey == key
          return .pending(verifiedAccountKey: canUseLocal ? key : nil)
        }
        return .confirmed(accountKey: key)
      } catch {
        return .pending()
      }
    }

    func registerBackgroundUpdates() async {
      guard !registeringSubscriptions, !subscriptionsReady else { return }
      registeringSubscriptions = true
      defer { registeringSubscriptions = false }
      let revision = accountRevision
      do {
        guard try await container.accountStatus() == .available else { return }
        try await FamilyBackgroundUpdates.register(in: container)
        subscriptionsReady = revision == accountRevision
      } catch {
        subscriptionsReady = false
      }
    }

    func refreshFromRemoteNotification(containerID: String) async -> UIBackgroundFetchResult {
      guard containerID == container.containerIdentifier else { return .noData }
      memberExitRevision += 1
      preparedMemberExit = nil
      guard !isBusy else {
        remoteRefreshNeeded = true
        return .noData
      }
      let previous = (memberships, invitationSummary, deferredExpensePending, memberExpensePending)
      let verified = await perform(keepingMembershipsWhileChecking: true) {
        try await self.loadMemberships()
      }
      guard verified else {
        FamilyBackgroundUpdates.scheduleQueueRetry()
        return .failed
      }
      let ledgerChanged: Bool
      if let ledgerObserver {
        ledgerChanged = await ledgerObserver.refresh()
      } else {
        ledgerChanged = await FamilyBackgroundUpdates.refreshSelectedFamily()
      }
      let current = (memberships, invitationSummary, deferredExpensePending, memberExpensePending)
      return previous != current || ledgerChanged ? .newData : .noData
    }

    func confirmedMembership(for invitation: Invitation) -> Membership? {
      guard !isBusy, let confirmedInvitation, confirmedInvitation.id == invitation.id,
        memberships.contains(confirmedInvitation.membership)
      else { return nil }
      return confirmedInvitation.membership
    }

    func createFamily(name: String, nickname: String) async {
      await perform {
        guard let name = FamilyBank.validatedName(name),
          let nickname = FamilyBank.validatedName(nickname)
        else { throw FamilyBank.Failure.invalidName }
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
        family["familyName"] = name
        family["ownerNickname"] = nickname
        do {
          _ = try await database.save(family)
        } catch let error as CKError where error.code == .serverRecordChanged {
          _ = try await self.readFamily(in: slot.zoneID, database: database, isOwner: true)
        }
        try await self.loadMemberships()
      }
    }

    func confirmedMembers(in family: Membership) async throws -> [ConfirmedMember] {
      let database = container.privateCloudDatabase
      async let ownedFamily = readOwnedFamily(family, in: database)
      let authorizedShare = try await readOwnedShare(in: family.id, database: database)
      _ = try await ownedFamily
      guard let share = authorizedShare else { return [] }
      return share.participants.enumerated().compactMap { index, participant in
        guard participant.role == .privateUser, participant.acceptanceStatus == .accepted,
          participant.permission == .readOnly, let id = participant.userIdentity.userRecordID
        else { return nil }
        let name = participant.userIdentity.nameComponents?.formatted()
          .trimmingCharacters(in: .whitespacesAndNewlines)
        return ConfirmedMember(
          id: id,
          name: name.flatMap { $0.isEmpty ? nil : $0 }
            ?? "Miembro \(index + 1)")
      }
    }

    func prepareMemberExit(for family: Membership) async {
      memberExitRevision += 1
      let revision = memberExitRevision
      preparedMemberExit = nil
      guard !family.isOwner, let account = accountLedgerKey,
        case .allowed? = try? await memberExitPolicy(for: family),
        !Task.isCancelled, accountLedgerKey == account, memberExitRevision == revision
      else { return }
      preparedMemberExit = (family, account, .now.advanced(by: .seconds(10)))
    }

    func consumePreparedMemberExit(for family: Membership, accountKey: String?) -> Bool {
      defer { preparedMemberExit = nil }
      guard let check = preparedMemberExit, let accountKey, accountLedgerKey == accountKey,
        check.accountKey == accountKey, check.family == family, ContinuousClock.now < check.deadline
      else { return false }
      return true
    }

    func memberExitPolicy(for family: Membership) async throws -> MemberExitPolicy {
      guard !family.isOwner else { throw Failure.invalidShare }
      let revision = accountRevision
      let user = try await container.userRecordID()
      let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: family.id)
      guard try await readSharedMembership(shareID: shareID) == family else {
        guard revision == accountRevision else { throw Failure.accountChanged }
        return .accessEnded
      }
      let record = try await readExitPINRecord(
        for: user, in: family, database: container.sharedCloudDatabase)
      guard try await container.userRecordID() == user, revision == accountRevision else {
        throw Failure.accountChanged
      }
      guard let record else { return .allowed }
      return .protected(try decodeExitPIN(record))
    }

    func isExitPINEnabled(for member: ConfirmedMember, in family: Membership) async throws
      -> Bool
    {
      let database = container.privateCloudDatabase
      _ = try await readOwnedFamily(family, in: database)
      guard let record = try await readExitPINRecord(for: member.id, in: family, database: database)
      else { return false }
      _ = try decodeExitPIN(record)
      return true
    }

    func notificationPreferences(for family: Membership) -> FamilyNotificationPreferences? {
      notificationSettings[family.familyID]
    }

    private static func notificationPreferences(from record: CKRecord) -> FamilyNotificationPreferences? {
      guard let data = record["notificationPreferences"] as? Data else {
        return FamilyNotificationPreferences()
      }
      return try? JSONDecoder().decode(FamilyNotificationPreferences.self, from: data)
    }

    func refreshNotificationPreferences(for family: Membership) async throws {
      _ = try await verifyBankSessionState(family)
      guard notificationPreferences(for: family) != nil else { throw Failure.invalidShare }
    }

    func updateNotificationPreference(
      _ enabled: Bool, for event: FamilySystemNotifications.Event, in family: Membership
    ) async throws {
      guard family.isOwner else { throw Failure.invalidShare }
      let revision = accountRevision
      let account = try await container.userRecordID()
      let database = container.privateCloudDatabase
      let record = try await readOwnedFamily(family, in: database)
      guard var preferences = Self.notificationPreferences(from: record),
        try await container.userRecordID() == account, revision == accountRevision
      else { throw Failure.invalidShare }
      preferences.set(enabled, for: event)
      record["notificationPreferences"] = try JSONEncoder().encode(preferences)
      try await Self.saveLedgerState(record, in: database)
      guard revision == accountRevision else { throw Failure.accountChanged }
      notificationSettings[family.familyID] = preferences
    }

    func contributionGrant(for user: CKRecord.ID, in family: Membership) async throws -> String? {
      let database = family.isOwner ? container.privateCloudDatabase : container.sharedCloudDatabase
      let record = try await readPersonalSyncFamily(family, database: database)
      let key = FamilyBankCatalog.memberKey(user, familyID: family.familyID)
      return try contributionGrants(in: record)[key]
    }

    private func contributionGrants(in record: CKRecord) throws -> [String: String] {
      guard let data = record["contributionGrants"] as? Data else { return [:] }
      return try JSONDecoder().decode([String: String].self, from: data)
    }

    func approveCotitularContribution(
      _ request: FamilyBankCatalog.Contribution, from member: CKRecord.ID, in family: Membership
    ) async throws -> Bool {
      guard family.isOwner, request.isValid else { throw Failure.invalidShare }
      let session = try await verifyBankSessionState(family)
      guard session.generation == request.generation else { return false }
      let revision = accountRevision
      let database = container.privateCloudDatabase
      let id = CKRecord.ID(
        recordName: "CotitularApproval-\(request.movement.id.uuidString)", zoneID: family.id)
      let key = FamilyBankCatalog.memberKey(member, familyID: family.familyID)
      let encoder = JSONEncoder()
      encoder.outputFormatting = .sortedKeys
      let digest = Data(SHA256.hash(data: Data(key.utf8) + (try encoder.encode(request))))

      for attempt in 0..<3 {
        let record = try await readOwnedFamily(family, in: database)
        let state = try Self.ledgerState(from: record)
        guard !state.pending, state.number == request.generation else { return false }
        do {
          let receipt = try await database.record(for: id)
          guard receipt.recordType == "FamilyCotitularApproval",
            receipt.creatorUserRecordID == session.account,
            receipt.lastModifiedUserRecordID == session.account,
            receipt["digest"] as? Data == digest
          else { throw Failure.invalidShare }
          guard try await container.userRecordID() == session.account, revision == accountRevision
          else { throw Failure.accountChanged }
          return true
        } catch let error as CKError where error.code == .unknownItem {
          // Una solicitud nueva necesita el permiso vigente en esta revisión.
        }
        guard record.creatorUserRecordID == session.account,
          record.lastModifiedUserRecordID == session.account
        else { throw Failure.invalidShare }
        guard try contributionGrants(in: record)[key] == request.grant else { return false }
        let zone = try await database.recordZone(for: family.id)
        guard zone.capabilities.contains(.atomic) else { throw Failure.invalidShare }
        guard try await container.userRecordID() == session.account, revision == accountRevision
        else { throw Failure.accountChanged }
        let receipt = CKRecord(recordType: "FamilyCotitularApproval", recordID: id)
        receipt["digest"] = digest
        record["cotitularApprovalRevision"] = UUID().uuidString
        do {
          let result = try await database.modifyRecords(
            saving: [record, receipt], deleting: [], savePolicy: .ifServerRecordUnchanged,
            atomically: true)
          guard let updated = result.saveResults[record.recordID],
            let approved = result.saveResults[id]
          else { throw Failure.invalidShare }
          _ = try updated.get()
          _ = try approved.get()
          return true
        } catch let error as CKError where attempt < 2
          && (Self.isRecordConflict(error) || error.code == .batchRequestFailed)
        {
          continue
        }
      }
      throw Failure.invalidShare
    }

    private static func isRecordConflict(_ error: CKError) -> Bool {
      error.code == .serverRecordChanged || (error.partialErrorsByItemID?.values.contains {
        ($0 as? CKError)?.code == .serverRecordChanged
      } ?? false)
    }

    func setCotitular(_ enabled: Bool, for member: ConfirmedMember, in family: Membership)
      async throws
    {
      let revision = accountRevision
      let account = try await verifyBankSession(family)
      let members = try await confirmedMembers(in: family)
      guard family.isOwner, members.contains(where: { $0.id == member.id })
      else { throw Failure.invalidShare }
      let database = container.privateCloudDatabase
      let key = FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)
      for attempt in 0..<3 {
        let record = try await readOwnedFamily(family, in: database)
        var grants = try contributionGrants(in: record)
        if (grants[key] != nil) == enabled { return }
        grants[key] = enabled ? UUID().uuidString : nil
        guard try await container.userRecordID() == account, revision == accountRevision
        else { throw Failure.accountChanged }
        record["contributionGrants"] = try JSONEncoder().encode(grants)
        do {
          try await Self.saveLedgerState(record, in: database)
          return
        } catch let error as CKError where attempt < 2 && Self.isRecordConflict(error) {
          continue
        }
      }
      throw Failure.invalidShare
    }

    func updateExitPIN(_ pin: String?, for member: ConfirmedMember, in family: Membership)
      async throws
    {
      let revision = accountRevision
      let database = container.privateCloudDatabase
      let members = try await confirmedMembers(in: family)
      guard revision == accountRevision, members.contains(where: { $0.id == member.id })
      else { throw Failure.invalidShare }

      let existing = try await readExitPINRecord(for: member.id, in: family, database: database)
      guard revision == accountRevision else { throw Failure.accountChanged }
      if let pin {
        let secret = try MemberExitPIN(pin: pin)
        let record = existing ?? CKRecord(
          recordType: "MemberExitPIN", recordID: exitPINID(for: member.id, in: family))
        record["salt"] = secret.salt
        record["verifier"] = secret.verifier
        _ = try await database.save(record)
      } else if let existing {
        do {
          _ = try await database.deleteRecord(withID: existing.recordID)
        } catch let error as CKError where error.code == .unknownItem {
          return
        }
      }
    }

    private func exitPINID(for user: CKRecord.ID, in family: Membership) -> CKRecord.ID {
      let key = Self.expenseTrialRecipientKey(user, familyID: family.familyID)
        .replacingOccurrences(of: "/", with: "_")
        .replacingOccurrences(of: "+", with: "-")
        .replacingOccurrences(of: "=", with: "")
      return CKRecord.ID(recordName: "MemberExitPIN-" + key, zoneID: family.id)
    }

    private func readExitPINRecord(
      for user: CKRecord.ID, in family: Membership, database: CKDatabase
    ) async throws -> CKRecord? {
      do {
        return try await database.record(for: exitPINID(for: user, in: family))
      } catch let error as CKError where error.code == .unknownItem {
        return nil
      }
    }

    private func decodeExitPIN(_ record: CKRecord) throws -> MemberExitPIN {
      guard record.recordType == "MemberExitPIN",
        let salt = record["salt"] as? Data, let verifier = record["verifier"] as? Data
      else { throw MemberExitPIN.Failure.invalidRecord }
      return try MemberExitPIN(salt: salt, verifier: verifier)
    }

    func verifyExpenseTrialMembership(familyID: UUID, ownerName: String) async throws {
      let zones = try await container.sharedCloudDatabase.allRecordZones()
      for zone in zones where zone.zoneID.ownerName == ownerName && Self.isFamilyZone(zone.zoneID) {
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
        if try await readSharedMembership(shareID: shareID)?.familyID == familyID { return }
      }
      throw ExpenseSharingTrial.Failure.memberUnavailable
    }

    func verifyBankSession(_ family: Membership) async throws -> CKRecord.ID {
      try await verifyBankSessionState(family).account
    }

    func verifyBankSessionState(_ family: Membership) async throws
      -> (account: CKRecord.ID, generation: Int)
    {
      let revision = accountRevision
      let account = try await container.userRecordID()
      let database = family.isOwner ? container.privateCloudDatabase : container.sharedCloudDatabase
      let record = try await readPersonalSyncFamily(family, database: database)
      let state = try Self.ledgerState(from: record)
      guard !state.pending,
        try await container.userRecordID() == account, revision == accountRevision
      else { throw Failure.invalidShare }
      notificationSettings[family.familyID] = Self.notificationPreferences(from: record)
      let key = Self.ledgerKey(for: account)
      if accountLedgerKey == key, let snapshot = try? Self.quickAmountSnapshot(from: record) {
        cacheQuickAmounts(snapshot, for: family, account: key)
      }
      return (account, state.number)
    }

    private func quickAmountsKey(for family: Membership, account: String) -> String {
      "family.quickAmounts.\(account).\(family.familyID).\(family.isOwner)"
    }

    private func cachedQuickAmounts(for key: String) -> FamilyQuickAmounts.Snapshot? {
      quickAmountSnapshots[key] ?? UserDefaults.standard.data(forKey: key).flatMap {
        guard let cached = try? JSONDecoder().decode(FamilyQuickAmounts.Snapshot.self, from: $0),
          cached.revision >= 0, cached.amounts.isValid
        else { return nil }
        return cached
      }
    }

    func quickAmounts(for family: Membership, account: String) -> FamilyQuickAmounts {
      cachedQuickAmounts(for: quickAmountsKey(for: family, account: account))?.amounts
        ?? .defaults
    }

    private func cacheQuickAmounts(
      _ snapshot: FamilyQuickAmounts.Snapshot, for family: Membership, account: String
    ) {
      let key = quickAmountsKey(for: family, account: account)
      let previous = cachedQuickAmounts(for: key)
      guard previous != snapshot, previous.map({ $0.revision <= snapshot.revision }) ?? true
      else { return }
      quickAmountSnapshots[key] = snapshot
      UserDefaults.standard.set(try? JSONEncoder().encode(snapshot), forKey: key)
    }

    private static func quickAmountSnapshot(from record: CKRecord) throws
      -> FamilyQuickAmounts.Snapshot
    {
      guard let data = record[quickAmountsField] as? Data else { return .initial }
      let snapshot = try JSONDecoder().decode(FamilyQuickAmounts.Snapshot.self, from: data)
      guard snapshot.revision > 0, snapshot.amounts.isValid else { throw Failure.invalidShare }
      return snapshot
    }

    func saveQuickAmounts(
      _ amounts: FamilyQuickAmounts, replacing baseline: FamilyQuickAmounts, in family: Membership,
      account: String, isSelected: () -> Bool
    ) async throws {
      guard amounts.isValid, family.isOwner, isSelected(), memberships.contains(family),
        accountLedgerKey == account, !ledgerAccessNeedsCheck
      else { throw Failure.invalidShare }

      let revision = accountRevision
      let database = container.privateCloudDatabase
      let user = try await container.userRecordID()
      guard Self.ledgerKey(for: user) == account else { throw Failure.accountChanged }
      let record = try await readOwnedFamily(family, in: database)
      guard try await container.userRecordID() == user, revision == accountRevision,
        accountLedgerKey == account, isSelected(), memberships.contains(family),
        !ledgerAccessNeedsCheck
      else { throw Failure.accountChanged }

      let current = try Self.quickAmountSnapshot(from: record)
      cacheQuickAmounts(current, for: family, account: account)
      if current.amounts == amounts { return }
      guard current.amounts == baseline, current.revision < Int.max else { throw Failure.invalidShare }

      let update = FamilyQuickAmounts.Snapshot(revision: current.revision + 1, amounts: amounts)
      record[Self.quickAmountsField] = try JSONEncoder().encode(update)
      let result = try await database.modifyRecords(
        saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
      guard let saved = result.saveResults[record.recordID] else { throw Failure.invalidShare }
      _ = try saved.get()
      if revision == accountRevision && accountLedgerKey == account && isSelected() {
        cacheQuickAmounts(update, for: family, account: account)
      }
    }

    func legacyBankMember(
      in family: Membership, among members: [ConfirmedMember]
    ) async throws -> CKRecord.ID? {
      let record = try await readOwnedFamily(family, in: container.privateCloudDatabase)
      guard let key = record[Self.ledgerRecipientField] as? String else { return nil }
      return members.first {
        Self.expenseTrialRecipientKey($0.id, familyID: family.familyID) == key
      }?.id
    }

    func removeBankMember(_ member: ConfirmedMember, in family: Membership) async throws {
      _ = try await verifyBankSession(family)
      guard family.isOwner else { throw Failure.invalidShare }
      let database = container.privateCloudDatabase
      let record = try await readOwnedFamily(family, in: database)
      guard let share = try await readOwnedShare(in: family.id, database: database),
        share.currentUserParticipant?.role == .owner
      else { throw Failure.invalidShare }
      let key = Self.expenseTrialRecipientKey(member.id, familyID: family.familyID)
      if record[Self.ledgerRecipientField] as? String == key
        || record["expenseTrialRecipient"] as? String == key
      {
        try await ExpenseSharingTrial.revokeAccess(familyID: family.familyID, in: database)
      }
      try await FamilyBankCatalog(store: self, family: family).removeMemberAccess(member.id)
      let latest = try await readOwnedFamily(family, in: database)
      guard let updatedShare = try await readOwnedShare(in: family.id, database: database)
      else { throw Failure.invalidShare }
      for participant in updatedShare.participants
      where participant.role == .privateUser && participant.userIdentity.userRecordID == member.id {
        updatedShare.removeParticipant(participant)
      }
      if latest["expenseTrialRecipient"] as? String == key {
        latest["expenseTrialRecipient"] = nil
        for trial in ExpenseSharingTrial.allCases { latest[trial.invitationField] = nil }
      }
      if latest[Self.ledgerRecipientField] as? String == key {
        latest[Self.ledgerRecipientField] = nil
      }
      var grants = try contributionGrants(in: latest)
      if grants.removeValue(forKey: FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)) != nil {
        latest["contributionGrants"] = try JSONEncoder().encode(grants)
      }
      let result = try await database.modifyRecords(
        saving: [latest, updatedShare], deleting: [], savePolicy: .ifServerRecordUnchanged,
        atomically: true)
      for id in [latest.recordID, updatedShare.recordID] {
        guard let saved = result.saveResults[id] else { throw Failure.invalidShare }
        _ = try saved.get()
      }
      await refresh(includingLedger: true)
    }

    func ledgerState(for family: Membership) async throws -> FamilyLedgerSync.Generation {
      let revision = accountRevision
      let account = try await container.userRecordID()
      let database = family.isOwner ? container.privateCloudDatabase : container.sharedCloudDatabase
      let record = try await readPersonalSyncFamily(family, database: database)
      guard try await container.userRecordID() == account, revision == accountRevision
      else { throw Failure.accountChanged }
      return try Self.ledgerState(from: record)
    }

    func resetLedger(
      in family: Membership, resuming previousAttempt: Int?, isSelected: () -> Bool,
      clearLocal: (Int) throws -> Void
    ) async throws -> FamilyBankCatalog.Snapshot? {
      guard family.isOwner, memberships.contains(family), isSelected(), !ledgerAccessNeedsCheck
      else { throw Failure.invalidShare }
      let database = container.privateCloudDatabase
      let revision = accountRevision
      let account = try await container.userRecordID()

      func checkSession() async throws {
        guard try await container.userRecordID() == account,
          revision == accountRevision, isSelected()
        else { throw Failure.accountChanged }
      }

      let record = try await readOwnedFamily(family, in: database)
      let state = try Self.ledgerState(from: record)
      try await checkSession()
      if let previousAttempt, state.number >= previousAttempt, !state.pending {
        try clearLocal(state.number)
        return nil
      }
      let generation: Int
      if state.pending {
        generation = state.number
      } else {
        guard state.number < Int.max else { throw Failure.invalidShare }
        generation = state.number + 1
        record[Self.ledgerGenerationField] = generation
        record[Self.ledgerResetField] = 1
        try await Self.saveLedgerState(record, in: database)
      }

      func checkPendingReset() async throws {
        try await checkSession()
        let current = try await readOwnedFamily(family, in: database)
        guard try Self.ledgerState(from: current) == .init(number: generation, pending: true),
          isSelected()
        else { throw Failure.invalidShare }
      }

      try await checkPendingReset()
      try clearLocal(generation)
      for channel in ExpenseSharingTrial.allCases {
        try await checkPendingReset()
        try await channel.removeLedgerData(
          familyID: family.familyID, before: generation, in: database)
      }

      let snapshot = try await FamilyBankCatalog(store: self, family: family).resetBanks(
        account: account, generation: generation, checkReset: checkPendingReset)
      let latest = try await readOwnedFamily(family, in: database)
      guard try Self.ledgerState(from: latest).number == generation else {
        throw Failure.invalidShare
      }
      try await checkSession()
      if try Self.ledgerState(from: latest).pending {
        latest[Self.ledgerResetField] = 0
        try await Self.saveLedgerState(latest, in: database)
      }
      return snapshot
    }

    private static func saveLedgerState(_ record: CKRecord, in database: CKDatabase) async throws {
      let result = try await database.modifyRecords(
        saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
      guard let saved = result.saveResults[record.recordID] else { throw Failure.invalidShare }
      _ = try saved.get()
    }

    private static func ledgerState(from record: CKRecord) throws -> FamilyLedgerSync.Generation {
      let number = record[ledgerGenerationField] as? Int ?? 0
      let pending = record[ledgerResetField] as? Int == 1
      guard number >= 0, !pending || number > 0 else { throw Failure.invalidShare }
      return FamilyLedgerSync.Generation(number: number, pending: pending)
    }

    private func readPersonalSyncFamily(
      _ family: Membership, database: CKDatabase
    ) async throws -> CKRecord {
      if family.isOwner { return try await readOwnedFamily(family, in: database) }

      let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: family.id)
      guard let shared = try await readSharedFamily(shareID: shareID),
        shared.membership == family
      else { throw Failure.invitationUnavailable }
      return shared.record
    }

    func personalSyncScope(
      for family: Membership, channel: ExpenseSharingTrial, generation: FamilyLedgerSync.Generation
    ) async throws -> FamilyLedgerSync.Scope? {
      let account = try await container.userRecordID()
      let database = family.isOwner ? container.privateCloudDatabase : container.sharedCloudDatabase
      let record = try await readPersonalSyncFamily(family, database: database)
      guard try Self.ledgerState(from: record) == generation else {
        throw FamilyLedgerSync.Failure.resetChanged
      }
      guard let key = record[Self.ledgerRecipientField] as? String else { return nil }
      let member: CKRecord.ID
      if family.isOwner {
        let members = try await confirmedMembers(in: family)
        guard let confirmed = members.first(where: {
          Self.expenseTrialRecipientKey($0.id, familyID: family.familyID) == key
        }) else { throw ExpenseSharingTrial.Failure.memberUnavailable }
        member = confirmed.id
      } else {
        guard key == Self.expenseTrialRecipientKey(account, familyID: family.familyID)
        else { return nil }
        member = account
      }
      let zone: CKRecordZone.ID
      do {
        zone = try await channel.authorizedZone(
          in: database, family: family, member: member)
      } catch ExpenseSharingTrial.Failure.missingAccess where !family.isOwner {
        try await channel.recoverAccess(for: family, in: self)
        zone = try await channel.authorizedZone(
          in: database, family: family, member: member)
      }
      guard try await container.userRecordID() == account else { throw Failure.accountChanged }
      return FamilyLedgerSync.Scope(
        database: database, zone: zone, familyID: family.familyID, member: member,
        generation: generation)
    }

    func verifyExpenseTrialRecipient(
      _ userID: CKRecord.ID, in family: Membership, allowPending: Bool
    ) async throws {
      let database = container.privateCloudDatabase
      _ = try await readOwnedFamily(family, in: database)
      let share = try await readOwnedShare(in: family.id, database: database)
      guard
        share?.participants.contains(where: {
          $0.role == .privateUser && $0.permission == .readOnly
            && $0.userIdentity.userRecordID == userID
            && ($0.acceptanceStatus == .accepted
              || (allowPending && $0.acceptanceStatus == .pending))
        }) == true
      else { throw ExpenseSharingTrial.Failure.memberUnavailable }
    }

    func publishExpenseTrialLinks(
      _ links: [ExpenseSharingTrial: URL], for userID: CKRecord.ID, in family: Membership
    ) async throws {
      let database = container.privateCloudDatabase
      let record = try await readOwnedFamily(family, in: database)
      var changed = false
      for trial in ExpenseSharingTrial.allCases {
        guard let link = links[trial] else { throw ExpenseSharingTrial.Failure.invalidTrial }
        if (record[trial.invitationField] as? String) != link.absoluteString {
          record[trial.invitationField] = link.absoluteString
          changed = true
        }
      }
      let recipient = Self.expenseTrialRecipientKey(userID, familyID: family.familyID)
      if (record["expenseTrialRecipient"] as? String) != recipient {
        record["expenseTrialRecipient"] = recipient
        changed = true
      }
      if let pending = record[Self.deferredExpenseField] as? String {
        let share = try await readOwnedShare(in: family.id, database: database)
        guard share?.participants.contains(where: {
          Self.familyParticipantKey(for: $0, in: family) == pending
            && $0.role == .privateUser && $0.permission == .readOnly
            && $0.acceptanceStatus == .accepted && $0.userIdentity.userRecordID == userID
        }) == true else { throw ExpenseSharingTrial.Failure.memberUnavailable }
        record[Self.deferredExpenseField] = nil
        changed = true
      }
      if changed { _ = try await database.save(record) }
    }

    private static func expenseTrialRecipientKey(_ userID: CKRecord.ID, familyID: UUID) -> String {
      Data(SHA256.hash(data: Data("\(familyID.uuidString):\(userID.recordName)".utf8)))
        .base64EncodedString()
    }

    private static func familyParticipantKey(for participant: CKShare.Participant, in family: Membership)
      -> String
    {
      let value = "\(family.familyID.uuidString):participant:\(participant.participantID)"
      return Data(SHA256.hash(data: Data(value.utf8))).base64EncodedString()
    }

    func expenseTrialLinks(in family: Membership) async throws -> [ExpenseSharingTrial: URL] {
      let database = container.sharedCloudDatabase
      let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: family.id)
      guard !family.isOwner, try await readSharedMembership(shareID: shareID) == family
      else { throw ExpenseSharingTrial.Failure.memberUnavailable }
      let record = try await database.record(for: recordID(in: family.id))
      guard try activeMembership(from: record, isOwner: false) == family
      else { throw ExpenseSharingTrial.Failure.memberUnavailable }
      var links: [ExpenseSharingTrial: URL] = [:]
      for trial in ExpenseSharingTrial.allCases {
        guard let value = record[trial.invitationField] as? String else { continue }
        guard let url = URL(string: value), url.scheme == "https",
          url.host == "www.icloud.com" || url.host == "icloud.com"
        else { throw ExpenseSharingTrial.Failure.invalidTrial }
        links[trial] = url
      }
      return links
    }

    private func hasRequiredExpenseAccess(for family: Membership) async throws -> Bool {
      let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: family.id)
      guard let shared = try await readSharedFamily(shareID: shareID),
        shared.membership == family
      else { throw Failure.invitationUnavailable }
      return try await hasRequiredExpenseAccess(
        for: family, record: shared.record, participant: shared.participant)
    }

    private func hasRequiredExpenseAccess(
      for family: Membership, record: CKRecord, participant: CKShare.Participant
    ) async throws -> Bool {
      if let pending = record[Self.deferredExpenseField] as? String,
        Self.familyParticipantKey(for: participant, in: family) == pending
      { return false }
      guard let recipient = record["expenseTrialRecipient"] as? String else { return true }
      let userID = try await container.userRecordID()
      guard Self.expenseTrialRecipientKey(userID, familyID: family.familyID) == recipient
      else { return true }
      return try await ExpenseSharingTrial.activateAccess(for: family, in: self)
    }

    private func invitationParticipant(email: String, existingShare: CKShare?) async throws
      -> CKShare.Participant
    {
      let results = try await container.shareParticipants(forEmailAddresses: [email])
      guard let result = results[email] else { throw Failure.recipientLookupMissing }
      let participant = try result.get()
      guard participant.userIdentity.hasiCloudAccount else { throw Failure.emailUnavailable }
      if participant.userIdentity.userRecordID != nil { return participant }

      let matchingMembers = existingShare?.participants.filter { member in
        let memberEmail = member.userIdentity.lookupInfo?.emailAddress
        return member.role == .privateUser && member.acceptanceStatus == .accepted
          && member.permission == .readOnly && member.userIdentity.hasiCloudAccount
          && member.userIdentity.userRecordID != nil
          && memberEmail?.caseInsensitiveCompare(email) == .orderedSame
      } ?? []
      if matchingMembers.count == 1, let member = matchingMembers.first { return member }
      return participant
    }

    func invite(email: String, to family: Membership, includeExpenseTrial: Bool) async -> URL? {
      var invitationURL: URL?
      let success = await perform {
        let database = self.container.privateCloudDatabase
        let familyRecord = try await self.readOwnedFamily(family, in: database)

        let existingShare = try await self.readOwnedShare(in: family.id, database: database)
        self.diagnosticStep = "Buscar cuenta invitada"
        let participant = try await self.invitationParticipant(
          email: email, existingShare: existingShare)
        let userID = participant.userIdentity.userRecordID
        let account = try await self.container.userRecordID()
        guard userID != account, participant.role != .owner else { throw Failure.inviteOwner }
        let share = existingShare ?? CKShare(recordZoneID: family.id)
        let statusWhenReady = "Invitación preparada. Ya puedes compartir el enlace."
        if let userID,
          let existing = share.participants.first(where: { $0.userIdentity.userRecordID == userID })
        {
          guard existing.role != .owner else { throw Failure.inviteOwner }
          if existing.acceptanceStatus == .accepted && !includeExpenseTrial {
            try await self.loadMemberships()
            self.status = "Esta persona ya tiene acceso a la familia."
            return
          }
          if (existing.acceptanceStatus == .pending || existing.acceptanceStatus == .accepted)
            && existing.permission == .readOnly,
            let url = share.url
          {
            if includeExpenseTrial {
              let key = Self.familyParticipantKey(for: existing, in: family)
              if familyRecord[Self.deferredExpenseField] as? String != key {
                guard familyRecord[Self.deferredExpenseField] == nil
                else { throw Failure.expenseInvitationInProgress }
                try await ExpenseSharingTrial.prepareAccess(
                  for: userID, in: family, store: self, allowPending: true)
              }
            }
            try await self.loadMemberships()
            invitationURL = url
            self.status = statusWhenReady
            return
          }
        }

        let defersExpenses = includeExpenseTrial && userID == nil
        let pendingMatches = share.participants.filter {
          let matchingEmail = $0.userIdentity.lookupInfo?.emailAddress?.caseInsensitiveCompare(email)
          return ($0.participantID == participant.participantID
            || (userID == nil && matchingEmail == .orderedSame))
            && $0.role == .privateUser && $0.permission == .readOnly
            && ($0.acceptanceStatus == .pending || $0.acceptanceStatus == .accepted)
        }
        guard pendingMatches.count <= 1 else { throw Failure.invitationUnavailable }
        let resolvedParticipant = pendingMatches.first ?? participant
        let deferredKey = Self.familyParticipantKey(for: resolvedParticipant, in: family)
        if includeExpenseTrial, let pending = familyRecord[Self.deferredExpenseField] as? String,
          pending != deferredKey
        {
          throw Failure.expenseInvitationInProgress
        }

        self.diagnosticStep = "Preparar invitación privada"
        if existingShare == nil {
          share.publicPermission = .none
          familyRecord["invitationRevision"] = UUID().uuidString
        }
        share[CKShare.SystemFieldKey.title] = familyRecord["familyName"] as? String ?? "Cofre de Sueños"
        if resolvedParticipant === participant {
          participant.role = .privateUser
          participant.permission = .readOnly
          share.addParticipant(participant)
        }
        if defersExpenses {
          familyRecord[Self.deferredExpenseField] = deferredKey
        }

        let url: URL
        do {
          let savesFamily = existingShare == nil || defersExpenses
          let records = savesFamily ? [familyRecord, share] : [share]
          let write = try await database.modifyRecords(
            saving: records, deleting: [], atomically: true)
          guard let savedShare = try write.saveResults[share.recordID]?.get() as? CKShare,
            let savedURL = savedShare.url
          else { throw Failure.invalidShare }
          if savesFamily {
            guard let savedFamily = write.saveResults[familyRecord.recordID]
            else { throw Failure.invalidShare }
            _ = try savedFamily.get()
          }
          if defersExpenses {
            guard savedShare.participants.contains(where: {
              Self.familyParticipantKey(for: $0, in: family) == deferredKey && $0.role == .privateUser
                && $0.permission == .readOnly && $0.acceptanceStatus != .removed
            }) else { throw Failure.invalidShare }
          }
          url = savedURL
        } catch let error as CKError where error.code == .invalidArguments {
          try await self.loadMemberships()
          self.status = "iCloud rechazó la preparación del enlace (CloudKit 12)."
          return
        }
        if includeExpenseTrial, let userID {
          try await ExpenseSharingTrial.prepareAccess(
            for: userID, in: family, store: self, allowPending: true)
        }
        try await self.loadMemberships()
        invitationURL = url
        self.status = statusWhenReady
      }
      return success && memberships.contains(family) ? invitationURL : nil
    }

    func closeFamily(_ family: Membership) async -> Bool {
      await perform {
        let database = self.container.privateCloudDatabase
        var record = try await self.readOwnedFamily(family, in: database, allowClosing: true)
        self.diagnosticStep = "Preparar cierre de familia"
        if (record["closing"] as? Bool) != true {
          record["closing"] = true
          record = try await database.save(record)
        }
        self.closingFamilyID = family.familyID
        self.diagnosticStep = "Retirar accesos de gastos"
        try await ExpenseSharingTrial.revokeAccess(familyID: family.familyID, in: database)
        try await FamilyBankCatalog(store: self, family: family).revokeAllShares()
        let share = try await self.readOwnedShare(in: family.id, database: database)
        self.diagnosticStep = "Cerrar familia propia"
        record["archived"] = true
        record["closing"] = false
        record["expenseTrialRecipient"] = nil
        record[Self.ledgerRecipientField] = nil
        record[Self.deferredExpenseField] = nil
        for trial in ExpenseSharingTrial.allCases { record[trial.invitationField] = nil }
        let ids = share.map { [$0.recordID] } ?? []
        let result = try await database.modifyRecords(saving: [record], deleting: ids)
        guard let saved = result.saveResults[record.recordID] else { throw Failure.invalidShare }
        _ = try saved.get()
        for id in ids {
          guard let deleted = result.deleteResults[id] else { throw Failure.invalidShare }
          try deleted.get()
        }
        try await self.loadMemberships()
        MemberAcceptanceNotices.remove(for: family.familyID)
        if let accountKey = self.accountLedgerKey {
          UserDefaults.standard.removeObject(
            forKey: self.cancelledInvitationsKey(for: family, accountKey: accountKey))
        }
        self.status = "La familia propia se cerró."
      }
    }

    func cachedInvitations(in family: Membership) -> InvitationSummary? {
      guard invitationSummaryFamilyID == family.familyID else { return nil }
      return invitationSummary
    }

    func refreshInvitations(in family: Membership) async -> InvitationSummary {
      guard let accountLedgerKey else { return .unavailable }
      let revision = accountRevision
      let database = container.privateCloudDatabase
      do {
        async let account = container.userRecordID()
        async let record = readOwnedFamily(family, in: database)
        async let currentShare = readOwnedShare(in: family.id, database: database)
        let (identity, _, share) = try await (account, record, currentShare)
        guard revision == accountRevision, Self.ledgerKey(for: identity) == accountLedgerKey
        else { return .unavailable }
        try Task.checkCancellation()
        let summary = summarizeInvitations(share, in: family)
        invitationSummary = summary
        invitationSummaryFamilyID = family.familyID
        return summary
      } catch {
        if revision == accountRevision, Self.isTemporarySessionError(error),
          let cached = cachedInvitations(in: family)
        {
          return cached
        }
        return .unavailable
      }
    }

    func cancelPendingInvitation(_ invitation: InvitationParticipant, in family: Membership) async
      -> Bool
    {
      guard let accountLedgerKey else { return false }
      let revision = accountRevision
      let succeeded = await perform(keepingMembershipsWhileChecking: true) {
        let database = self.container.privateCloudDatabase
        _ = try await self.readOwnedFamily(family, in: database)
        guard let share = try await self.readOwnedShare(in: family.id, database: database),
          let participant = share.participants.first(where: {
            $0.participantID == invitation.id && $0.role == .privateUser
              && $0.acceptanceStatus == .pending
          })
        else { throw Failure.invitationUnavailable }

        self.diagnosticStep = "Cancelar invitación pendiente"
        share.removeParticipant(participant)
        let result = try await database.modifyRecords(
          saving: [share], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
        guard let saved = try result.saveResults[share.recordID]?.get() as? CKShare,
          revision == self.accountRevision
        else { throw Failure.invalidShare }

        let key = self.cancelledInvitationsKey(for: family, accountKey: accountLedgerKey)
        var cancelled = UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
        cancelled["cancelled-\(UUID().uuidString)"] = invitation.title
        UserDefaults.standard.set(cancelled, forKey: key)
        self.invitationSummary = self.summarizeInvitations(saved, in: family)
        self.invitationSummaryFamilyID = family.familyID
        self.status = "Invitación cancelada."
      }
      return succeeded
    }

    func findInvitation(at url: URL) async throws {
      let revision = accountRevision
      let results = try await container.shareMetadatas(for: [url])
      guard let metadata = try results[url]?.get() else { throw Failure.invitationUnavailable }
      try Task.checkCancellation()
      guard revision == accountRevision else { throw Failure.accountChanged }
      try validateInvitation(metadata)
      receive(metadata)
    }

    private func validateInvitation(_ metadata: CKShare.Metadata) throws {
      let shareID = metadata.share.recordID
      guard metadata.containerIdentifier == container.containerIdentifier,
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
    }

    func accept(_ invitation: Invitation) async {
      guard !isBusy else { return }
      var waitingForPermissions = false
      await perform {
        let metadata = invitation.metadata
        try self.validateInvitation(metadata)
        let shareID = metadata.share.recordID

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
        self.diagnosticStep = "Confirmar el buzón y el historial"
        waitingForPermissions = (try? await self.hasRequiredExpenseAccess(for: membership)) != true
        self.memberships = [membership]
        self.confirmedInvitation = ConfirmedInvitation(id: invitation.id, membership: membership)
        self.status = waitingForPermissions
          ? self.message(for: Failure.expenseTrialPending)
          : "¡Listo! Ya tienes acceso a la familia."
      }
      memberExpensePending = waitingForPermissions
    }

    static func ledgerKey(for account: CKRecord.ID) -> String {
      SHA256.hash(data: Data(account.recordName.utf8))
        .map { String(format: "%02x", $0) }.joined()
    }

    func invalidateAccount() {
      accountRevision += 1
      memberExitRevision += 1
      preparedMemberExit = nil
      ledgerAccessNeedsCheck = false
      accountLedgerKey = nil
      notificationSettings.removeAll()
      subscriptionsReady = false
      memberships = []
      ownFamilyIsArchived = false
      closingFamilyID = nil
      share = nil
      invitationSummary = nil
      deferredExpensePending = false
      memberExpensePending = false
      invitation = nil
      confirmedInvitation = nil
      status = "Vuelve a comprobar tu acceso a iCloud."
    }

    private static func isTemporarySessionError(_ error: Error) -> Bool {
      let cloudCode = (error as? CKError)?.code
      return (error as? Failure) == .accountTemporarilyUnavailable
        || FamilyLedgerSync.isConnectionError(error) || cloudCode == .serviceUnavailable
        || cloudCode == .requestRateLimited || cloudCode == .zoneBusy
    }

    @discardableResult
    private func perform(
      keepingMembershipsWhileChecking: Bool = false, expectedAccount: CKRecord.ID? = nil,
      onFailure: ((Error) -> Void)? = nil, _ operation: () async throws -> Void
    ) async -> Bool {
      guard !isBusy else { return false }
      isBusy = true
      let revision = accountRevision
      if !keepingMembershipsWhileChecking {
        ledgerAccessNeedsCheck = false
        memberships = []
        invitationSummary = nil
      }
      status = "Esperando confirmación de iCloud…"
      var succeeded = false
      let previousMemberships = memberships
      do {
        diagnosticStep = "Comprobar disponibilidad"
        let availability = try await container.accountStatus()
        if availability == .temporarilyUnavailable {
          throw Failure.accountTemporarilyUnavailable
        }
        guard availability == .available else {
          throw Failure.accountUnavailable
        }
        diagnosticStep = "Identificar cuenta"
        let account = try await container.userRecordID()
        guard revision == accountRevision, expectedAccount == nil || expectedAccount == account
        else { throw Failure.accountChanged }
        diagnosticStep = "Consultar acceso"
        try await operation()
        diagnosticStep = "Verificar cuenta"
        guard try await container.userRecordID() == account, revision == accountRevision else {
          invalidateAccount()
          throw Failure.accountChanged
        }
        accountLedgerKey = Self.ledgerKey(for: account)
        ledgerAccessNeedsCheck = false
        succeeded = true
      } catch {
        onFailure?(error)
        let keepAccessForRetry = keepingMembershipsWhileChecking && revision == accountRevision
          && accountLedgerKey != nil && Self.isTemporarySessionError(error)
        ledgerAccessNeedsCheck = keepAccessForRetry
        if keepAccessForRetry {
          memberships = previousMemberships
        } else {
          memberships = []
          share = nil
          invitationSummary = nil
          confirmedInvitation = nil
        }
        status = message(for: error)
      }
      isBusy = false
      if remoteRefreshNeeded {
        remoteRefreshNeeded = false
        refreshNeeded = false
        Task { await refresh(includingLedger: true) }
      } else if refreshNeeded {
        refreshNeeded = false
        Task { await refresh() }
      }
      return succeeded && revision == accountRevision
    }

    private func loadMemberships() async throws {
      let privateDatabase = container.privateCloudDatabase
      let sharedDatabase = container.sharedCloudDatabase
      async let sharedZones = sharedDatabase.allRecordZones()
      var confirmed: [Membership] = []
      var ownerNotice: String?
      var waitingForOwner = Set<UUID>()
      var sharedAccessIssue: String?
      var waitingForInvitee = false
      diagnosticStep = "Leer familia privada"
      let slot = try await readOwnFamilySlot(in: privateDatabase)
      ownFamilyIsArchived = slot.membership == nil && slot.followsArchive
      closingFamilyID = slot.isClosing ? slot.membership?.familyID : nil
      if var ownedFamily = slot.membership {
        if !slot.isClosing {
          notificationSettings[ownedFamily.familyID] = slot.notificationPreferences
          let summary = await readInvitationSummary(in: &ownedFamily, database: privateDatabase)
          if summary != .unavailable || cachedInvitations(in: ownedFamily) == nil {
            invitationSummary = summary
            invitationSummaryFamilyID = ownedFamily.familyID
          }
          do {
            waitingForInvitee = try await reconcileDeferredExpenses(in: ownedFamily)
          } catch {
            waitingForInvitee = true
            ownerNotice = "iCloud aún no completó los permisos de gastos. Vuelve a comprobar."
          }
        }
        confirmed.append(ownedFamily)
      }
      diagnosticStep = "Consultar zonas compartidas"
      for zone in try await sharedZones where Self.isFamilyZone(zone.zoneID) {
        let shareID = zone.share?.recordID
          ?? CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
        let shared: (record: CKRecord, membership: Membership, participant: CKShare.Participant)
        do {
          guard let available = try await readSharedFamily(shareID: shareID, explainFailure: true)
          else { continue }
          shared = available
        } catch let failure as SharedAccessIssue {
          sharedAccessIssue = failure.rawValue
          continue
        }
        confirmed.append(shared.membership)
        notificationSettings[shared.membership.familyID] = Self.notificationPreferences(from: shared.record)
        let expensesReady = try? await hasRequiredExpenseAccess(
          for: shared.membership, record: shared.record, participant: shared.participant)
        if expensesReady != true {
          waitingForOwner.insert(shared.membership.familyID)
        }
      }
      memberExpensePending = !waitingForOwner.isEmpty
      deferredExpensePending = waitingForInvitee
      memberships = confirmed
      if let ownerNotice {
        status = ownerNotice
      } else if !waitingForOwner.isEmpty {
        status = message(for: Failure.expenseTrialPending)
      } else if deferredExpensePending {
        status = "Los accesos de gastos se completarán cuando iCloud confirme al invitado."
      } else if confirmed.isEmpty, let sharedAccessIssue {
        status = sharedAccessIssue
      } else {
        status = confirmed.isEmpty
          ? "No hay una familia disponible para esta cuenta."
          : "Acceso confirmado por iCloud."
      }
    }

    private func reconcileDeferredExpenses(in family: Membership) async throws -> Bool {
      let database = container.privateCloudDatabase
      let record = try await readOwnedFamily(family, in: database)
      guard let pending = record[Self.deferredExpenseField] as? String else { return false }
      let share = try await readOwnedShare(in: family.id, database: database)
      guard let participant = share?.participants.first(where: {
        Self.familyParticipantKey(for: $0, in: family) == pending
      }),
        participant.role == .privateUser, participant.permission == .readOnly,
        participant.acceptanceStatus != .removed
      else {
        record[Self.deferredExpenseField] = nil
        _ = try await database.save(record)
        return false
      }
      guard participant.acceptanceStatus == .accepted,
        let member = participant.userIdentity.userRecordID
      else { return true }
      try await ExpenseSharingTrial.prepareAccess(for: member, in: family, store: self)
      return false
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
          let membership = Membership(id: record.recordID.zoneID, familyID: familyID, isOwner: true)
          return OwnFamilySlot(
            zoneID: zoneID, membership: membership, followsArchive: zoneID != firstZone,
            isClosing: (record["closing"] as? Bool) == true,
            notificationPreferences: Self.notificationPreferences(from: record))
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

    private func readOwnedFamily(
      _ family: Membership, in database: CKDatabase, allowClosing: Bool = false
    ) async throws -> CKRecord {
      guard family.isOwner, Self.isFamilyZone(family.id) else { throw Failure.invalidShare }
      let record = try await database.record(for: recordID(in: family.id))
      guard try activeMembership(from: record, isOwner: true, allowClosing: allowClosing) == family
      else { throw Failure.invalidShare }
      return record
    }

    private func readInvitationSummary(in family: inout Membership, database: CKDatabase) async
      -> InvitationSummary
    {
      do {
        let share = try await readOwnedShare(in: family.id, database: database)
        if let share {
          try await restoreReadOnlyAccess(in: share, database: database)
        }
        family.ownerGivenName = share?.owner.userIdentity.nameComponents?.givenName
        let guests = share?.participants.filter { $0.role == .privateUser } ?? []
        let accepted = guests.filter { $0.acceptanceStatus == .accepted }
        var notices = MemberAcceptanceNotices.load(for: family.familyID)
        notices.observe(Set(accepted.map { Self.familyParticipantKey(for: $0, in: family) }))
        for id in notices.pendingIDs {
          let familyID = family.familyID
          guard notificationSettings[familyID] != nil else { break }
          if await FamilySystemNotifications.shared.schedule(
            .memberJoined, id: id,
            isEnabled: { self.notificationSettings[familyID]?.allows(.memberJoined) == true }
          ) {
            notices.markScheduled(id)
          } else {
            break
          }
        }
        notices.save(for: family.familyID)
        return summarizeInvitations(share, in: family)
      } catch {
        return .unavailable
      }
    }

    private func summarizeInvitations(_ share: CKShare?, in family: Membership) -> InvitationSummary {
      let guests = share?.participants.filter { $0.role == .privateUser } ?? []
      var participants = guests.map { participant in
        let identity = participant.userIdentity
        let recipient = [
          identity.nameComponents?.formatted(), identity.lookupInfo?.emailAddress,
          identity.lookupInfo?.phoneNumber,
        ].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }
          .first { !$0.isEmpty }
        let id = participant.participantID
        let isOneTimeLink =
          if #available(iOS 26, *) { share?.oneTimeURL(for: id) != nil } else { false }
        let status: InvitationParticipant.Status
        switch participant.acceptanceStatus {
        case .pending: status = .pending
        case .accepted: status = .accepted
        case .removed: status = .removed
        default: status = .unknown
        }
        return InvitationParticipant(
          id: id, recipient: recipient, status: status, isOneTimeLink: isOneTimeLink)
      }
      if let accountLedgerKey {
        let key = cancelledInvitationsKey(for: family, accountKey: accountLedgerKey)
        let cancelled = UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
        participants += cancelled.map { id, recipient in
          InvitationParticipant(
            id: id, recipient: recipient, status: .removed, isOneTimeLink: false)
        }
      }
      guard !participants.isEmpty else { return .empty }
      return .participants(participants.sorted {
        if $0.status != $1.status { return $0.status.rawValue < $1.status.rawValue }
        return $0.title.localizedStandardCompare($1.title) == .orderedAscending
      })
    }

    private func cancelledInvitationsKey(for family: Membership, accountKey: String) -> String {
      "cancelledFamilyInvitations.\(accountKey).\(family.familyID.uuidString)"
    }

    private func restoreReadOnlyAccess(in share: CKShare, database: CKDatabase) async throws {
      guard share.publicPermission == .none, share.currentUserParticipant?.role == .owner
      else { throw Failure.invalidShare }
      let changes = share.participants.filter { participant in
        guard participant.acceptanceStatus == .accepted else { return false }
        if #available(iOS 26, *), participant.role == .administrator { return true }
        return participant.role == .privateUser && participant.permission == .readWrite
      }
      guard !changes.isEmpty else { return }
      for participant in changes {
        participant.role = .privateUser
        participant.permission = .readOnly
      }
      let result = try await database.modifyRecords(
        saving: [share], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
      guard let saved = try result.saveResults[share.recordID]?.get() as? CKShare,
        changes.allSatisfy({ change in
          saved.participants.contains {
            $0.participantID == change.participantID && $0.acceptanceStatus == .accepted
              && $0.role == .privateUser && $0.permission == .readOnly
          }
        })
      else { throw Failure.invalidShare }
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
      try await readSharedFamily(shareID: shareID)?.membership
    }

    private enum SharedAccessIssue: String, Error {
      case share = "iCloud encontró la zona, pero no permitió leer la invitación compartida."
      case account = "La invitación no identifica a esta cuenta como participante."
      case permission = "La invitación no tiene el permiso privado de solo lectura que necesita Cofre de Sueños."
      case acceptance = "iCloud todavía no muestra la invitación como aceptada para esta cuenta."
      case family = "La invitación está aceptada, pero iCloud no permitió leer el registro de la familia."
    }

    private func readSharedFamily(shareID: CKRecord.ID, explainFailure: Bool = false) async throws
      -> (record: CKRecord, membership: Membership, participant: CKShare.Participant)?
    {
      let database = container.sharedCloudDatabase
      let familyRecordID = recordID(in: shareID.zoneID)
      var stage: SharedAccessIssue = .share
      do {
        guard let share = try await database.record(for: shareID) as? CKShare
        else { throw SharedAccessIssue.share }
        guard share.publicPermission == .none else { throw SharedAccessIssue.permission }
        let participant: CKShare.Participant?
        if let current = share.currentUserParticipant {
          participant = current
        } else {
          let account = try await container.userRecordID()
          participant = share.participants.first { $0.userIdentity.userRecordID == account }
        }
        guard let participant else { throw SharedAccessIssue.account }
        guard participant.role == .privateUser, participant.permission == .readOnly
        else { throw SharedAccessIssue.permission }
        guard participant.acceptanceStatus == .accepted else { throw SharedAccessIssue.acceptance }
        stage = .family
        let record = try await database.record(for: familyRecordID)
        var membership = try activeMembership(from: record, isOwner: false)
        membership.ownerDisplayName = share.owner.userIdentity.nameComponents?.formatted()
        return (record, membership, participant)
      } catch let error as CKError
        where error.code == .unknownItem || error.code == .zoneNotFound
        || error.code == .permissionFailure
      {
        if explainFailure { throw stage }
        return nil
      } catch let error as SharedAccessIssue {
        if explainFailure { throw error }
        return nil
      } catch Failure.familyClosed {
        return nil
      } catch Failure.familyClosing {
        return nil
      }
    }

    private func readFamily(
      in zoneID: CKRecordZone.ID, database: CKDatabase, isOwner: Bool
    ) async throws -> Membership {
      let record = try await database.record(for: recordID(in: zoneID))
      return try activeMembership(from: record, isOwner: isOwner)
    }

    private func activeMembership(
      from record: CKRecord, isOwner: Bool, allowClosing: Bool = false
    ) throws -> Membership {
      let id = try familyIdentifier(from: record)
      guard (record["archived"] as? Bool) != true else { throw Failure.familyClosed }
      guard allowClosing || (record["closing"] as? Bool) != true else {
        throw Failure.familyClosing
      }
      return Membership(
        id: record.recordID.zoneID, familyID: id, isOwner: isOwner,
        familyName: record["familyName"] as? String, ownerNickname: record["ownerNickname"] as? String)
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
      if error is ExpenseSharingTrial.Failure { return ExpenseSharingTrial.message(for: error) }
      if let failure = error as? Failure {
        switch failure {
        case .accountUnavailable, .accountTemporarilyUnavailable:
          return "Activa iCloud en este iPhone y vuelve a intentar."
        case .accountChanged:
          return "Vuelve a comprobar tu acceso a iCloud."
        case .invalidShare:
          return "El enlace no corresponde a una familia de Cofre de Sueños."
        case .invitationUnavailable:
          return "La invitación privada no está disponible para esta cuenta de iCloud."
        case .readOnlyRequired:
          return "Pide al administrador que cambie tu permiso a solo lectura."
        case .sharedAccessPending:
          return "iCloud aún no confirma el acceso. Vuelve a intentar desde esta invitación."
        case .recipientLookupMissing:
          return "iCloud no devolvió un resultado para este correo. Vuelve a intentar."
        case .emailUnavailable:
          return "iCloud no vinculó este correo con una cuenta. Confirma el correo del miembro."
        case .expenseTrialPending:
          return "Tu invitación fue aceptada. Esperamos que la app del administrador confirme tus accesos."
        case .expenseInvitationInProgress:
          return "Ya hay una invitación con acceso a gastos pendiente. Revísala en Mi familia."
        case .inviteOwner:
          return "Ese correo corresponde a tu propia cuenta de iCloud."
        case .familyClosed:
          return "Tu familia ya está cerrada."
        case .familyClosing:
          return "El cierre de esta familia está en curso."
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
          return AppLanguage.format(
            "iCloud no confirmó la operación. %@ (CloudKit %lld).",
            AppLanguage.text(diagnosticStep), code.rawValue)
        }
        return "iCloud no confirmó la operación. Vuelve a intentar."
      }
    }

    private enum Failure: Error {
      case accountUnavailable
      case accountTemporarilyUnavailable
      case accountChanged
      case invalidShare
      case invitationUnavailable
      case readOnlyRequired
      case sharedAccessPending
      case recipientLookupMissing
      case emailUnavailable
      case expenseTrialPending
      case expenseInvitationInProgress
      case inviteOwner
      case familyClosed
      case familyClosing
    }
  }
#endif
