#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import Foundation
  import Observation
  import SwiftData

  @MainActor
  @Observable
  final class FamilyLedgerSync {
    struct Generation: Equatable {
      let number: Int
      let pending: Bool
    }

    struct Scope {
      let database: CKDatabase
      let zone: CKRecordZone.ID
      let familyID: UUID
      let member: CKRecord.ID
      let generation: Generation
    }

    enum Phase: Equatable {
      case waiting
      case unlinked
      case awaitingPublication
      case current(Date)
      case pending

      var title: String {
        switch self {
        case .waiting: return "Sin comprobar"
        case .unlinked: return "Esperando vinculación automática"
        case .awaitingPublication: return "Esperando historial"
        case .current: return "Datos comprobados"
        case .pending: return "Actualización pendiente"
        }
      }
    }

    enum Failure: LocalizedError {
      case alreadyLinked
      case waitingForMembership
      case ambiguousMembership
      case unassignedHistory
      case invalidHistory
      case invalidSubmission
      case invalidSubmissionAuthor
      case limitExceeded
      case resetChanged

      var errorDescription: String? {
        switch self {
        case .alreadyLinked:
          return AppLanguage.text("La alcancía ya está vinculada a otro miembro de esta familia.")
        case .waitingForMembership:
          return AppLanguage.text("Espera a que iCloud confirme la alcancía personal e inténtalo de nuevo.")
        case .ambiguousMembership:
          return AppLanguage.text("Esta configuración admite una alcancía personal vinculada por familia.")
        case .unassignedHistory:
          return AppLanguage.text("Hay datos locales sin asignar. Se conservaron en este iPhone.")
        case .invalidHistory:
          return AppLanguage.text("El historial de iCloud y el de este dispositivo requieren revisión.")
        case .invalidSubmission:
          return AppLanguage.text("La solicitud de metas no corresponde al buzón de esta familia.")
        case .invalidSubmissionAuthor:
          return AppLanguage.text("iCloud no verificó el autor de la solicitud de metas de Xavier.")
        case .limitExceeded:
          return AppLanguage.text("Los datos superan el tamaño admitido para sincronizar.")
        case .resetChanged:
          return AppLanguage.text("La familia cambió mientras se consultaban los datos. Vuelve a comprobar.")
        }
      }
    }

    private static let recordType = "PersonalLedgerPilot"
    private static let recordName = "PersonalLedgerV1"
    private static let submissionType = "MemberRequestPilot"
    private static let submissionPrefix = "MemberRequestV2-"

    private enum MemberSubmission: Codable {
      case goal(SharedSavingsGoal)
      case expense(LedgerReplicaMovement)
      case completion(MemberGoalCompletion)
      case contribution(FamilyBankCatalog.Contribution)

      var name: String {
        switch self {
        case .goal(let goal): return "Goal-" + goal.id.uuidString
        case .expense(let expense): return "Expense-" + expense.id.uuidString
        case .completion(let request): return "Completion-" + request.goal.id.uuidString
        case .contribution(let request): return "Contribution-" + request.movement.id.uuidString
        }
      }

      var debit: LedgerReplicaMovement? {
        switch self {
        case .goal, .contribution: return nil
        case .expense(let expense): return expense
        case .completion(let completion): return completion.expense
        }
      }
    }
    private static let maximumBytes = 256 * 1024
    private struct Snapshot {
      let movements: [LedgerReplicaMovement]
      let goals: [SharedSavingsGoal]
    }
    private(set) var phase: Phase = .waiting
    private(set) var detail: String?
    private(set) var personalReady = false
    private(set) var resetting = false
    private(set) var resetPending = false
    private(set) var checkingManually = false
    @ObservationIgnored private var activeCheck: Task<Void, Never>?
    @ObservationIgnored private var unfinishedResetGeneration: Int?
    private(set) var synchronizedGoalCount: Int?
    private(set) var memberGoalCount: Int?
    private(set) var publishedBalance: Int?
    private(set) var publishedMovementIDs: Set<UUID> = []
    private(set) var memberLocalSpending: Int?

    private enum Step: String {
      case access = "Comprobar el acceso privado"
      case download = "Leer los datos de iCloud"
      case publish = "Publicar los movimientos y metas"
      case apply = "Aplicar el historial y las metas"
      case inbox = "Comprobar el buzón privado"
      case reset = "Borrar los datos de la familia"
    }

    func reset(
      family: FamilySharingStore.Membership, store: FamilySharingStore, context: ModelContext,
      catalogState: FamilyBankCatalogState, isSelected: () -> Bool
    ) async -> String {
      guard family.isOwner, !resetting, isSelected() else {
        return "Vuelve a comprobar el acceso de administrador."
      }
      resetting = true
      defer { resetting = false }
      await activeCheck?.value

      do {
        let snapshot = try await store.resetLedger(
          in: family, resuming: unfinishedResetGeneration, isSelected: isSelected
        ) { generation in
          unfinishedResetGeneration = generation
          resetPending = true
          catalogState.clearCache()
          try LocalMovementLedger(context: context).adoptFamilyGeneration(generation)
          clearCounts()
        }
        if let snapshot, isSelected() { catalogState.showResetBanks(snapshot) }
        unfinishedResetGeneration = nil
        resetPending = false
        phase = .waiting
        detail = nil
        return "Se borraron los datos de esta familia. Cada miembro los actualizará al sincronizar."
      } catch {
        phase = .pending
        detail = Self.message(for: error, at: .reset)
        return (detail ?? "") + AppLanguage.text(" Vuelve a usar el botón para terminar el borrado.")
      }
    }

    private func clearCounts() {
      synchronizedGoalCount = nil
      memberGoalCount = nil
      publishedBalance = nil
      publishedMovementIDs = []
      memberLocalSpending = nil
    }

    func synchronizeSavedMovement(
      family: FamilySharingStore.Membership, store: FamilySharingStore, context: ModelContext,
      isSelected: @escaping () -> Bool, onFinished: @escaping @MainActor () async -> Void
    ) {
      let execution = FamilyBackgroundExecution { [weak self] in self?.activeCheck?.cancel() }
      Task {
        defer { execution.finish() }
        await synchronize(
          family: family, store: store, context: context, manual: false, isSelected: isSelected)
        await onFinished()
      }
    }

    func synchronize(
      family: FamilySharingStore.Membership, store: FamilySharingStore, context: ModelContext,
      manual: Bool, isSelected: @escaping () -> Bool
    ) async {
      guard !resetting, isSelected(), !Task.isCancelled else { return }
      if manual { checkingManually = true }
      defer { if manual { checkingManually = false } }

      while let activeCheck {
        await activeCheck.value
        guard !resetting, isSelected(), !Task.isCancelled else { return }
      }

      let check = Task {
        defer { activeCheck = nil }
        if await checkOnce(family: family, store: store, context: context, isSelected: isSelected) {
          try? await Task.sleep(for: .seconds(2))
          guard !Task.isCancelled, isSelected() else { return }
          _ = await checkOnce(family: family, store: store, context: context, isSelected: isSelected)
        }
      }
      activeCheck = check
      await check.value
    }

    private func checkOnce(
      family: FamilySharingStore.Membership, store: FamilySharingStore, context: ModelContext,
      isSelected: () -> Bool
    ) async -> Bool {
      if store.ledgerAccessNeedsCheck || !store.memberships.contains(family) {
        await store.refresh()
      }
      guard isSelected(), !Task.isCancelled else { return false }
      guard !store.ledgerAccessNeedsCheck, store.memberships.contains(family) else {
        phase = .pending
        detail = store.status
        return store.ledgerAccessNeedsCheck
      }

      do {
        let generation = try await store.ledgerState(for: family)
        guard isSelected(), !resetting else { return false }
        resetPending = generation.pending
        let cleared = try LocalMovementLedger(context: context)
          .adoptFamilyGeneration(generation.number)
        if cleared { clearCounts() }
        if generation.pending {
          phase = .pending
          detail = family.isOwner
            ? "Vuelve a usar «Borrar datos de la familia» para terminar."
            : "Tu administrador está borrando los datos de esta familia."
          return false
        }
        return await exchange(family: family, store: store, context: context, generation: generation) {
          isSelected() && !resetting && !store.ledgerAccessNeedsCheck
            && store.memberships.contains(family)
        }
      } catch {
        guard isSelected(), !resetting else { return false }
        phase = .pending
        detail = Self.message(for: error, at: .access)
        return Self.isConnectionError(error)
      }
    }

    func submitContribution(
      _ request: FamilyBankCatalog.Contribution, family: FamilySharingStore.Membership,
      store: FamilySharingStore, canAccess: () -> Bool
    ) async throws {
      let state = try await store.verifyBankSessionState(family)
      guard !family.isOwner, canAccess(), request.bankID == LocalPiggyBank.personal.rawValue,
        request.generation == state.generation, request.isValid, request.movement.amount > 0,
        try await store.contributionGrant(for: state.account, in: family) == request.grant,
        let inbox = try await store.personalSyncScope(
          for: family, channel: .inbox, generation: .init(number: state.generation, pending: false)),
        inbox.member == state.account, canAccess()
      else { throw FamilyBank.Failure.invalidAccess }
      try await Self.submit([.contribution(request)], in: inbox, canAccess: canAccess)
    }

    private func exchange(
      family: FamilySharingStore.Membership, store: FamilySharingStore, context: ModelContext,
      generation: Generation, canAccess: () -> Bool
    ) async -> Bool {
      var nextDetail: String?
      var retryInbox = false
      let inboxIssue: String?
      do {
        guard let inbox = try await store.personalSyncScope(
          for: family, channel: .inbox, generation: generation)
        else {
          personalReady = false
          phase = .unlinked
          detail = "Consulta las alcancías vinculadas desde Inicio o Alcancías."
          return false
        }
        let ledger = LocalMovementLedger(context: context)
        guard canAccess(), !Task.isCancelled else { return false }
        if family.isOwner {
          let requests = try await Self.readSubmissions(in: inbox)
          guard canAccess(), !Task.isCancelled else { return false }
          let goals = requests.compactMap { request -> SharedSavingsGoal? in
            if case .goal(let goal) = request { return goal }
            return nil
          }
          try LocalSavingsGoals(context: context, role: .administrator)
            .importMemberCreations(goals)
          memberGoalCount = goals.count
          let contributions = requests.compactMap { item -> FamilyBankCatalog.Contribution? in
            if case .contribution(let request) = item { return request }
            return nil
          }
          let confirmedIDs = contributions.isEmpty
            ? Set<UUID>() : Set(try ledger.personalHistoryForSharing().map(\.id))
          for request in contributions where request.isValid && request.generation == generation.number
            && request.bankID == LocalPiggyBank.personal.rawValue && request.movement.amount > 0
            && !confirmedIDs.contains(request.movement.id)
          {
            guard canAccess(), !Task.isCancelled else { return false }
            guard try await store.approveCotitularContribution(request, from: inbox.member, in: family)
            else { continue }
            guard canAccess(), !Task.isCancelled else { return false }
            do {
              try ledger.confirmCotitularDeposit(request.movement)
            } catch LocalMovementLedger.Failure.conflict {
              continue
            }
          }
          let debits = requests.compactMap { request in request.debit.map { ($0, request) } }
            .sorted { ($0.0.recordedAt, $0.0.id.uuidString) < ($1.0.recordedAt, $1.0.id.uuidString) }
          var rejected = 0
          for (expense, request) in debits {
            do {
              if case .completion(let completion) = request {
                try LocalSavingsGoals(context: context, role: .administrator)
                  .confirmMemberCompletion(completion)
              } else {
                try ledger.confirmMemberExpense(expense)
              }
            } catch LocalMovementLedger.Failure.insufficientFunds {
              rejected += 1
            } catch LocalSavingsGoals.Failure.conflict {
              rejected += 1
            }
          }
          inboxIssue = rejected == 0
            ? nil : "Hay gastos de Xavier pendientes de revisar por saldo o cambios en sus metas."
        } else {
          let goals = try LocalSavingsGoals.memberCreations(in: context)
          let expenses = try ledger.memberExpensesForSharing()
          let completions = try LocalSavingsGoals.memberCompletions(in: context)
          let requests = goals.map(MemberSubmission.goal) + expenses.map(MemberSubmission.expense)
            + completions.map(MemberSubmission.completion)
          try await Self.submit(requests, in: inbox, canAccess: canAccess)
          memberGoalCount = goals.count
          inboxIssue = nil
        }
      } catch {
        if let failure = error as? ExpenseSharingTrial.Failure, case .memberUnavailable = failure {
          personalReady = false
        }
        retryInbox = Self.isConnectionError(error)
        inboxIssue = Self.message(for: error, at: .inbox)
      }

      guard canAccess(), !Task.isCancelled else { return false }
      var step = Step.access
      do {
        guard let scope = try await store.personalSyncScope(
          for: family, channel: .history, generation: generation)
        else {
          personalReady = false
          phase = .unlinked
          detail = "Consulta las alcancías vinculadas desde Inicio o Alcancías."
          return false
        }
        step = .download
        let record = try await Self.record(named: Self.historyName(scope.generation), in: scope)
        guard canAccess(), !Task.isCancelled else { return false }
        let ledger = LocalMovementLedger(context: context)
        let goalCount: Int
        if family.isOwner {
          step = .publish
          let snapshot = try Snapshot(
            movements: ledger.personalHistoryForSharing(),
            goals: LocalSavingsGoals.personalGoalsForSharing(in: context))
          try await Self.publish(
            snapshot, previous: record, scope: scope)
          goalCount = snapshot.goals.count
          guard canAccess(), !Task.isCancelled else { return false }
          publishedMovementIDs = Set(snapshot.movements.map(\.id))
          publishedBalance = snapshot.movements.reduce(0) { $0 + $1.minorUnits }
        } else if let record {
          step = .apply
          let snapshot = try Self.decode(record, in: scope)
          let pending = try ledger.applySharedPersonalHistory(
            snapshot.movements, goals: snapshot.goals)
          goalCount = snapshot.goals.count
          publishedBalance = snapshot.movements.reduce(0) { $0 + $1.minorUnits }
          memberLocalSpending = try ledger.localMemberSpending()
          if pending > 0 {
            nextDetail = "Las metas con cambios hechos en este iPhone conservan esos cambios locales."
          }
        } else {
          goalCount = 0
        }
        guard canAccess(), !Task.isCancelled else { return false }
        personalReady = family.isOwner || record != nil
        synchronizedGoalCount = goalCount
        if let inboxIssue {
          phase = .pending
          detail = inboxIssue
        } else if let memberLocalSpending, memberLocalSpending > 0 {
          phase = .pending
          detail = "Tu iPhone conserva gastos pendientes de confirmación."
        } else if family.isOwner || record != nil {
          phase = .current(.now)
          detail = nextDetail
        } else {
          phase = .awaitingPublication
          detail = "Pide al administrador que toque «Comprobar ahora» en su iPhone."
        }
      } catch {
        guard canAccess(), !Task.isCancelled else { return false }
        if let failure = error as? ExpenseSharingTrial.Failure, case .memberUnavailable = failure {
          personalReady = false
        }
        phase = .pending
        let historyIssue = Self.message(for: error, at: step)
        detail = [inboxIssue, historyIssue].compactMap { $0 }.joined(separator: "\n")
        return retryInbox || Self.isConnectionError(error)
      }
      return retryInbox
    }

    private static func historyName(_ generation: Generation) -> String {
      generation.number == 0 ? recordName : "\(recordName)-\(generation.number)"
    }

    private static func requestPrefix(_ generation: Generation) -> String {
      generation.number == 0 ? submissionPrefix : "MemberRequestV3-\(generation.number)-"
    }

    private static func record(named name: String, in scope: Scope) async throws -> CKRecord? {
      let id = CKRecord.ID(recordName: name, zoneID: scope.zone)
      do {
        return try await scope.database.record(for: id)
      } catch let error as CKError where error.code == .unknownItem {
        return nil
      }
    }

    private static func readSubmissions(in scope: Scope) async throws -> [MemberSubmission] {
      var token: CKServerChangeToken?
      var requests: [MemberSubmission] = []
      let prefix = Self.requestPrefix(scope.generation)
      repeat {
        let page = try await scope.database.recordZoneChanges(
          inZoneWith: scope.zone, since: token, desiredKeys: nil, resultsLimit: 100)
        for (id, result) in page.modificationResultsByID
        where id.recordName.hasPrefix(prefix) {
          let record = try result.get().record
          guard record.recordType == submissionType, record["family"] as? String == scope.familyID
            .uuidString, let payload = record["payload"] as? Data, payload.count <= 16_384
          else { throw Failure.invalidSubmission }
          guard MemberGoalAuthor.matches(
            member: scope.member.recordName, creator: record.creatorUserRecordID?.recordName,
            editor: record.lastModifiedUserRecordID?.recordName, required: true)
          else { throw Failure.invalidSubmissionAuthor }
          let request = try JSONDecoder().decode(MemberSubmission.self, from: payload)
          guard prefix + request.name == id.recordName
          else { throw Failure.invalidSubmission }
          requests.append(request)
        }
        token = page.moreComing ? page.changeToken : nil
      } while token != nil
      return requests
    }

    private static func submit(
      _ requests: [MemberSubmission], in scope: Scope, canAccess: () -> Bool
    ) async throws {
      let encoder = JSONEncoder()
      for request in requests {
        let name = Self.requestPrefix(scope.generation) + request.name
        if try await record(named: name, in: scope) != nil { continue }
        guard canAccess(), !Task.isCancelled else { return }
        let payload = try encoder.encode(request)
        guard payload.count <= 16_384 else { throw Failure.limitExceeded }
        let record = CKRecord(
          recordType: submissionType, recordID: CKRecord.ID(recordName: name, zoneID: scope.zone))
        record["family"] = scope.familyID.uuidString
        record["payload"] = payload
        _ = try await scope.database.save(record)
      }
    }

    private static func decode(_ record: CKRecord?, in scope: Scope) throws -> Snapshot {
      guard let record else { return Snapshot(movements: [], goals: []) }
      guard record.recordType == recordType, record.recordID.zoneID == scope.zone,
        record["family"] as? String == scope.familyID.uuidString,
        let movements = record["movements"] as? Data, movements.count <= maximumBytes
      else { throw Failure.invalidHistory }
      let decoder = JSONDecoder()
      let goals: [SharedSavingsGoal]
      if let field = record["personalGoals"] {
        guard let payload = field as? Data, payload.count <= maximumBytes - movements.count
        else { throw Failure.invalidHistory }
        goals = try decoder.decode([SharedSavingsGoal].self, from: payload)
      } else {
        goals = []
      }
      return try Snapshot(
        movements: decoder.decode([LedgerReplicaMovement].self, from: movements), goals: goals)
    }

    private static func publish(
      _ snapshot: Snapshot, previous: CKRecord?, scope: Scope
    ) async throws {
      let old = try decode(previous, in: scope)
      let candidate = try LedgerReplicaMovement.validated(snapshot.movements)
      let published = try LedgerReplicaMovement.validated(old.movements)
      let candidateGoals = try SharedSavingsGoal.validated(snapshot.goals)
      let publishedGoals = try SharedSavingsGoal.validated(old.goals)
      guard published.allSatisfy({ candidate[$0.key]?.preserves($0.value) == true })
        && publishedGoals.allSatisfy({ candidateGoals[$0.key]?.preserves($0.value) == true })
      else { throw Failure.invalidHistory }
      let needsEmptyHistory = previous == nil
      guard needsEmptyHistory || candidate != published || candidateGoals != publishedGoals
      else { return }

      let encoder = JSONEncoder()
      let movements = try encoder.encode(snapshot.movements)
      let goals = try encoder.encode(snapshot.goals)
      guard movements.count + goals.count <= maximumBytes else { throw Failure.limitExceeded }

      let name = Self.historyName(scope.generation)
      let record = previous ?? CKRecord(
        recordType: recordType, recordID: CKRecord.ID(recordName: name, zoneID: scope.zone))
      record["family"] = scope.familyID.uuidString
      record["movements"] = movements
      record["personalGoals"] = goals
      let update = try await scope.database.modifyRecords(
        saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
      guard let result = update.saveResults[record.recordID] else { throw Failure.invalidHistory }
      _ = try result.get()
    }

    static func isConnectionError(_ error: Error) -> Bool {
      guard let code = (error as? CKError)?.code else { return false }
      return code == .networkFailure || code == .networkUnavailable
    }

    private static func message(for error: Error, at step: Step) -> String {
      if let error = error as? Failure, let description = error.errorDescription {
        return description
      }
      if error is LocalMovementLedger.Failure {
        return AppLanguage.text("Revisa el historial local antes de aplicar los cambios de iCloud.")
      }
      if error is LocalSavingsGoals.Failure {
        return AppLanguage.text("Revisa las metas locales antes de aplicar los cambios de iCloud.")
      }
      if error is ExpenseSharingTrial.Failure {
        return AppLanguage.text(step.rawValue) + ". " + ExpenseSharingTrial.message(for: error)
      }
      if let error = error as? CKError {
        if isConnectionError(error) {
          return AppLanguage.format(
            "%@. No se pudo conectar con iCloud (código %lld).",
            AppLanguage.text(step.rawValue), error.code.rawValue)
        }
        return AppLanguage.format(
          "%@. iCloud devolvió el código %lld.", AppLanguage.text(step.rawValue), error.code.rawValue)
      }
      return AppLanguage.format("%@. Vuelve a intentar.", AppLanguage.text(step.rawValue))
    }
  }
#endif
