import Foundation
import SwiftData

#if !XCODE_TESTS
  enum AppRole { case administrator, member }
#endif

#if XCODE_TESTS
  @testable import Alcancia
#else
  @main
  @MainActor
struct LocalLedgerVerificationEntry {
    static func main() throws { try LocalLedgerVerification.main() }
  }
#endif
@MainActor
struct LocalLedgerVerification {
  static func main() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let schema = Schema([LocalMovement.self, LocalSavingsGoal.self])
    let container = try ModelContainer(for: schema, configurations: configuration)
    let context = container.mainContext
    let store = LocalMovementLedger(context: context)
    let deposit = UUID()
    let expense = UUID()

    func movements() throws -> [LocalMovement] {
      try context.fetch(FetchDescriptor<LocalMovement>())
    }

    func record(
      _ id: UUID, _ kind: LocalMovementKind, _ value: Int, _ role: AppRole,
      _ bank: LocalPiggyBank = .personal
    ) throws {
      try store.record(
        id: id, bank: bank, kind: kind, unsignedMinorUnits: value, concept: "Prueba", role: role)
    }
    func rejects(_ failure: LocalMovementLedger.Failure, _ call: () throws -> Void) throws {
      do {
        try call()
        fatalError("Se permitió una operación indebida.")
      } catch let error as LocalMovementLedger.Failure {
        precondition(error == failure)
      }
    }

    precondition(LocalMovementLedger.minorUnits(from: "20") == 2_000)
    precondition(LocalMovementLedger.minorUnits(from: "0") == nil)
    precondition(LocalMovementLedger.minorUnits(from: "1000001") == nil)
    try record(deposit, .deposit, 5_000, .administrator)
    try record(deposit, .deposit, 5_000, .administrator)
    try rejects(.conflict) { try record(deposit, .deposit, 4_000, .administrator) }
    try record(expense, .expense, 2_000, .member)
    try rejects(.insufficientFunds) { try record(UUID(), .expense, 3_001, .member) }
    try rejects(.notAllowed) { try record(UUID(), .deposit, 10, .member) }
    try rejects(.notAllowed) { try record(UUID(), .expense, 10, .member, .shared) }
    try rejects(.notAllowed) { try record(UUID(), .expense, 10, .member, .secondary) }
    let initial = try movements()
    precondition(initial.count == 2)
    precondition(LocalMovementLedger.balance(initial, in: .personal) == 3_000)
    precondition(LocalMovementLedger.balance(initial, in: .shared) == 0)
    guard let original = initial.first(where: { $0.id == expense }),
      let credit = initial.first(where: { $0.id == deposit })
    else { fatalError("No se encontraron los movimientos de prueba.") }
    try rejects(.insufficientFunds) { try store.correct(credit, role: .administrator) }
    try store.correct(original, role: .administrator)
    try rejects(.conflict) { try store.correct(original, role: .administrator) }
    let corrected = try movements()
    precondition(corrected.count == 3 && LocalMovementLedger.balance(corrected, in: .personal) == 5_000)

    let datedDeposit = UUID()
    let date = Calendar.current.startOfDay(for: Date())
    for timestamp in [date, date.addingTimeInterval(60)] {
      try store.record(
        id: datedDeposit, bank: .secondary, kind: .deposit, unsignedMinorUnits: 300,
        concept: "Depósito con fecha", role: .administrator, date: timestamp)
    }
    let datedEntries = try movements()
    precondition(datedEntries.count == 4)
    precondition(datedEntries.first(where: { $0.id == datedDeposit })?.movementDate == date)
    precondition(LocalMovementLedger.balance(datedEntries, in: .secondary) == 300)

    try checkGoals(in: context)
    try checkCatalogGoalLifecycle()
    try checkPersonalReplica()
    try checkPersonalGoalReplica()
    try checkMemberGoalCreations()
    try checkMemberExpenseRoundTrip()
    try checkMemberCompletionRoundTrip()
    try checkFamilyReset()
    try checkMovementEdit()
    try checkCatalogMovementEdit()
    checkGoalDateSuggestion()

    let familyID = UUID()
    var notices = MemberAcceptanceNotices.load(for: familyID)
    notices.observe(["previous"])
    precondition(notices.count == 0)
    notices.observe(["previous", "new"])
    notices.save(for: familyID)
    notices = MemberAcceptanceNotices.load(for: familyID)
    notices.observe(["previous", "new"])
    precondition(notices.count == 1)
    guard let pendingID = notices.pendingIDs.first else { fatalError("Falta el aviso esperado.") }
    notices.markScheduled(pendingID)
    notices.observe(["previous", "new"])
    precondition(notices.count == 0)
    notices.observe(["replacement"])
    precondition(notices.count == 1)
    MemberAcceptanceNotices.remove(for: familyID)
    print("Libro mayor, metas, avisos y réplica personal verificados.")
  }

  @MainActor
  private static func checkCatalogGoalLifecycle() throws {
    let data = Data("""
      {"id":"personal","name":"Mi alcancía","currency":"DOP","personalOwner":"member","movements":[]}
      """.utf8)
    var bank = try JSONDecoder().decode(FamilyBank.self, from: data)
    precondition(bank.goals == nil && bank.handledGoalRequests == nil)

    let id = UUID()
    let draft = SavingsGoalDraft(name: "Patines", target: 2_000, targetDate: nil)
    let created = try bank.apply(
      .init(requestID: id, goalID: id, action: .create, draft: draft), madeByMember: true)
    precondition(created && bank.balance == 0 && bank.goals?.first?.reached == false)
    let completion = FamilyBank.GoalChange(requestID: UUID(), goalID: id, action: .complete)
    do {
      _ = try bank.apply(completion, madeByMember: true)
      fatalError("Se permitió completar una meta sin saldo.")
    } catch FamilyBank.Failure.insufficientFunds {}

    bank.movements.append(.init(id: UUID(), amount: 2_000, concept: "Depósito"))
    bank.markReachedGoals()
    precondition(bank.goals?.first?.reached == true)

    let completed = try bank.apply(completion, madeByMember: true)
    let repeated = try bank.apply(
      .init(requestID: UUID(), goalID: id, action: .complete), madeByMember: true)
    precondition(completed && !repeated && bank.balance == 0)
    precondition(bank.goals?.first?.completedByMember == true && bank.goals?.first?.reached == true)
    precondition(bank.movements.count == 2 && bank.movements.last?.id == id)
    precondition(bank.movements.last?.concept == "Meta completada: Patines")

    let roundTrip = try JSONDecoder().decode(FamilyBank.self, from: JSONEncoder().encode(bank))
    precondition(roundTrip == bank)
  }

  private static func checkMovementEdit() throws {
    let schema = LocalMovementLedger.familySchema
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: schema, configurations: configuration)
    let context = container.mainContext
    let ledger = LocalMovementLedger(context: context)
    let id = UUID()
    try ledger.record(
      id: id, bank: .personal, kind: .deposit, unsignedMinorUnits: 10_000,
      concept: "Depósito original", role: .administrator)
    try ledger.record(
      id: UUID(), bank: .personal, kind: .expense, unsignedMinorUnits: 8_000,
      concept: "Gasto", role: .member)
    let before = try context.fetch(FetchDescriptor<LocalMovement>())
    guard let original = before.first(where: { $0.id == id }) else {
      fatalError("Falta el movimiento original.")
    }
    let oldPublication = try ledger.personalHistoryForSharing()
    let date = Date(timeIntervalSince1970: 123_456)
    try ledger.correct(original, role: .administrator, replacement: 10_000,
                       concept: "Descripción editada", date: date)
    let updated = try context.fetch(FetchDescriptor<LocalMovement>())
    precondition(updated.count == before.count && original.concept == "Descripción editada")
    precondition(original.movementDate == date && original.minorUnits == 10_000)
    let newPublication = try ledger.personalHistoryForSharing()
    let memberConfig = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let memberStore = try ModelContainer(for: schema, configurations: memberConfig)
    let member = LocalMovementLedger(context: memberStore.mainContext)
    try member.applySharedPersonalHistory(oldPublication)
    try member.applySharedPersonalHistory(newPublication)
    let received = try memberStore.mainContext.fetch(FetchDescriptor<LocalMovement>())
    precondition(received.count == 1 && received.first?.id == id)
    precondition(received.first?.concept == "Descripción editada" && received.first?.movementDate == date)
    try ledger.correct(original, role: .administrator, replacement: 12_000, concept: "Mesada semanal")
    let after = try context.fetch(FetchDescriptor<LocalMovement>())
    precondition(after.count == 4 && LocalMovementLedger.balance(after, in: .personal) == 4_000)
    precondition(after.filter { $0.reverses == id }.count == 1)
    _ = try LedgerReplicaMovement.validated(ledger.personalHistoryForSharing())
    do {
      try ledger.correct(original, role: .administrator, replacement: 10_000, concept: "Duplicado")
      fatalError("El mismo movimiento no puede corregirse dos veces.")
    } catch LocalMovementLedger.Failure.conflict {}
  }

  private static func checkCatalogMovementEdit() throws {
    let deposit = UUID()
    let expense = UUID()
    let request = UUID()
    let date = Date(timeIntervalSince1970: 123_456)
    var bank = FamilyBank(
      id: "test", name: "Prueba", currency: "DOP", personalOwner: nil,
      movements: [
        .init(id: deposit, amount: 10_000, concept: "Depósito"),
        .init(id: expense, amount: -2_000, concept: "Gasto", fromMember: true),
      ])
    try bank.correct(expense, reversalID: request, replacement: 2_000, replacementID: UUID(),
                     concept: "Gasto editado", date: date)
    try bank.correct(expense, reversalID: request, replacement: 2_000, replacementID: UUID(),
                     concept: "No se debe aplicar")
    precondition(bank.balance == 8_000 && bank.movements.count == 2)
    precondition(bank.movements[1].concept == "Gasto editado")
    precondition(bank.movements[1].id == expense && bank.movements[1].date == date)
    precondition(bank.movements[1].fromMember == true)
    try bank.correct(deposit, reversalID: UUID(), replacement: 12_000, replacementID: UUID(),
                     concept: "Monto editado", date: date)
    precondition(bank.balance == 10_000 && bank.movements.count == 4)
    precondition(bank.movements[2].reverses == deposit && bank.movements[3].date == date)
  }

  private static func checkGoalDateSuggestion() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let now = Date(timeIntervalSince1970: 200_000)
    let today = calendar.startOfDay(for: now)
    let suggested = SavingsGoalDraft.suggestedDate(
      target: 10_000, balance: 5_000, weekly: 3_000, now: now, calendar: calendar)
    precondition(suggested == calendar.date(byAdding: .day, value: 14, to: today))
    precondition(SavingsGoalDraft.suggestedDate(
      target: 10_000, balance: 15_000, weekly: 3_000, now: now, calendar: calendar) == today)
    precondition(SavingsGoalDraft.suggestedDate(
      target: 10_000, balance: 5_000, weekly: 0, now: now, calendar: calendar) == nil)
  }

  @MainActor
  private static func checkFamilyReset() throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }

    let url = directory.appending(path: "family.store")
    let legacySchema = Schema([LocalMovement.self, LocalSavingsGoal.self])
    do {
      let configuration = ModelConfiguration(schema: legacySchema, url: url, cloudKitDatabase: .none)
      let container = try ModelContainer(for: legacySchema, configurations: configuration)
      let context = container.mainContext
      let ledger = LocalMovementLedger(context: context)
      try ledger.record(
        id: UUID(), bank: .personal, kind: .deposit, unsignedMinorUnits: 25_000,
        concept: "Depósito anterior", role: .administrator)
      try ledger.record(
        id: UUID(), bank: .personal, kind: .expense, unsignedMinorUnits: 2_500,
        concept: "Gasto pendiente", role: .member)
      try ledger.record(
        id: UUID(), bank: .shared, kind: .deposit, unsignedMinorUnits: 9_000,
        concept: "Depósito compartido", role: .administrator)
      try LocalSavingsGoals(context: context, role: .administrator).create(
        id: UUID(), bank: .personal, draft: SavingsGoalDraft(
          name: "Meta anterior", target: 10_000, targetDate: nil))
    }

    let schema = LocalMovementLedger.familySchema
    let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
    let otherConfiguration = ModelConfiguration(
      schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let otherFamily = try ModelContainer(for: schema, configurations: otherConfiguration)
    try LocalMovementLedger(context: otherFamily.mainContext).record(
      id: UUID(), bank: .personal, kind: .deposit, unsignedMinorUnits: 1_200,
      concept: "Otra familia", role: .administrator)
    do {
      let container = try ModelContainer(for: schema, configurations: configuration)
      let context = container.mainContext
      let ledger = LocalMovementLedger(context: context)
      let legacyUntouched = try !ledger.adoptFamilyGeneration(0)
      let oldPending = try ledger.memberExpensesForSharing()
      precondition(legacyUntouched && oldPending.count == 1)
      let reset = try ledger.adoptFamilyGeneration(1)
      let remainingMovements = try context.fetchCount(FetchDescriptor<LocalMovement>())
      let remainingGoals = try context.fetchCount(FetchDescriptor<LocalSavingsGoal>())
      precondition(reset && remainingMovements == 0 && remainingGoals == 0)
      try ledger.record(
        id: UUID(), bank: .personal, kind: .deposit, unsignedMinorUnits: 800,
        concept: "Primer depósito", role: .administrator)
    }

    let reopened = try ModelContainer(for: schema, configurations: configuration)
    let ledger = LocalMovementLedger(context: reopened.mainContext)
    let repeatedReset = try ledger.adoptFamilyGeneration(1)
    let history = try ledger.personalHistoryForSharing()
    let unrelatedHistory = try LocalMovementLedger(context: otherFamily.mainContext)
      .personalHistoryForSharing()
    precondition(!repeatedReset && history.first?.minorUnits == 800)
    precondition(unrelatedHistory.first?.minorUnits == 1_200)
    do {
      try ledger.adoptFamilyGeneration(0)
      fatalError("Una generación anterior se debe rechazar.")
    } catch LocalMovementLedger.Failure.conflict {
      let afterStaleRequest = try ledger.personalHistoryForSharing()
      precondition(afterStaleRequest == history)
    }
  }

  @MainActor
  private static func checkMemberCompletionRoundTrip() throws {
    let schema = Schema([LocalMovement.self, LocalSavingsGoal.self])
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let ownerStore = try ModelContainer(for: schema, configurations: config)
    let memberStore = try ModelContainer(for: schema, configurations: config)
    let ownerContext = ownerStore.mainContext
    let memberContext = memberStore.mainContext
    let ownerLedger = LocalMovementLedger(context: ownerContext)
    let memberLedger = LocalMovementLedger(context: memberContext)
    let owner = LocalSavingsGoals(context: ownerContext, role: .administrator)
    let member = LocalSavingsGoals(context: memberContext, role: .member)
    try ownerLedger.record(
      id: UUID(), bank: .personal, kind: .deposit, unsignedMinorUnits: 14_800,
      concept: "Aporte de prueba", role: .administrator)
    try memberLedger.applySharedPersonalHistory(ownerLedger.personalHistoryForSharing())

    let id = UUID()
    try member.create(
      id: id, bank: .personal,
      draft: SavingsGoalDraft(name: "Too", target: 1_000, targetDate: nil))
    try member.complete(id: id)
    let memberGoals = try LocalSavingsGoals.memberCreations(in: memberContext)
    try owner.importMemberCreations(memberGoals)
    let requests = try LocalSavingsGoals.memberCompletions(in: memberContext)
    precondition(requests.count == 1 && requests[0].goal.id == id)
    try owner.confirmMemberCompletion(requests[0])
    try owner.confirmMemberCompletion(requests[0])
    let publicGoals = try LocalSavingsGoals.personalGoalsForSharing(in: ownerContext)
    let history = try ownerLedger.personalHistoryForSharing()
    precondition(publicGoals.count == 1 && publicGoals[0].completedAt != nil)
    precondition(
      history.filter { $0.id == id && $0.concept == "Meta completada: Too" }.count == 1)
    try memberLedger.applySharedPersonalHistory(history, goals: publicGoals)
    try memberLedger.applySharedPersonalHistory(history, goals: publicGoals)
    let spending = try memberLedger.localMemberSpending()
    precondition(spending == 0 && history.reduce(0) { $0 + $1.minorUnits } == 13_800)
    let outstanding = try LocalSavingsGoals.memberCompletions(in: memberContext)
    precondition(outstanding.isEmpty)
  }

  @MainActor
  private static func checkMemberExpenseRoundTrip() throws {
    let schema = Schema([LocalMovement.self, LocalSavingsGoal.self])
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let ownerStore = try ModelContainer(for: schema, configurations: config)
    let memberStore = try ModelContainer(for: schema, configurations: config)
    let ownerContext = ownerStore.mainContext
    let memberContext = memberStore.mainContext
    let owner = LocalMovementLedger(context: ownerContext)
    let member = LocalMovementLedger(context: memberContext)
    try owner.record(
      id: UUID(), bank: .personal, kind: .deposit, unsignedMinorUnits: 14_800,
      concept: "Saldo publicado", role: .administrator)
    let previousPublication = try owner.personalHistoryForSharing()
    try member.applySharedPersonalHistory(previousPublication)
    let expenseID = UUID()
    try member.record(
      id: expenseID, bank: .personal, kind: .expense, unsignedMinorUnits: 2_500,
      concept: "Gasto pendiente", role: .member)
    let outgoing = try member.memberExpensesForSharing()
    precondition(outgoing.count == 1 && outgoing[0].id == expenseID)
    let encoded = try JSONEncoder().encode(outgoing[0])
    let expense = try JSONDecoder().decode(LedgerReplicaMovement.self, from: encoded)
    try owner.confirmMemberExpense(expense)

    // A failed publication leaves the member on the previous confirmed history.
    try member.applySharedPersonalHistory(previousPublication)
    let retry = try member.memberExpensesForSharing()
    precondition(retry == [expense])
    try owner.confirmMemberExpense(retry[0])
    let published = try owner.personalHistoryForSharing()
    try member.applySharedPersonalHistory(published)
    try member.applySharedPersonalHistory(published)
    let ownerEntries = try ownerContext.fetch(FetchDescriptor<LocalMovement>())
    let memberEntries = try memberContext.fetch(FetchDescriptor<LocalMovement>())
    precondition(ownerEntries.count == 2 && memberEntries.count == 2)
    precondition(LocalMovementLedger.balance(ownerEntries, in: .personal) == 12_300)
    precondition(LocalMovementLedger.balance(memberEntries, in: .personal) == 12_300)
    let remaining = try member.memberExpensesForSharing()
    let spending = try member.localMemberSpending()
    precondition(remaining.isEmpty && spending == 0)
  }

  @MainActor
  private static func checkMemberGoalCreations() throws {
    precondition(MemberGoalAuthor.matches(
      member: "xavier", creator: "xavier", editor: "xavier", required: true))
    precondition(!MemberGoalAuthor.matches(
      member: "xavier", creator: "xavier", editor: nil, required: true))
    precondition(MemberGoalAuthor.matches(
      member: "xavier", creator: nil, editor: nil, required: false))
    precondition(!MemberGoalAuthor.matches(
      member: "xavier", creator: nil, editor: "someone-else", required: false))
    let schema = Schema([LocalMovement.self, LocalSavingsGoal.self])
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let ownerStore = try ModelContainer(for: schema, configurations: config)
    let memberStore = try ModelContainer(for: schema, configurations: config)
    let ownerContext = ownerStore.mainContext
    let memberContext = memberStore.mainContext
    let owner = LocalSavingsGoals(context: ownerContext, role: .administrator)
    let member = LocalSavingsGoals(context: memberContext, role: .member)
    let draft = SavingsGoalDraft(name: "Bicicleta", target: 1_000, targetDate: nil)
    let fromOwner = UUID()
    let fromMember = UUID()
    try owner.create(id: fromOwner, bank: .personal, draft: draft)
    try LocalMovementLedger(context: memberContext).applySharedPersonalHistory(
      [], goals: LocalSavingsGoals.personalGoalsForSharing(in: ownerContext))
    try member.create(id: fromMember, bank: .personal, draft: draft)

    let outgoing = try LocalSavingsGoals.memberCreations(in: memberContext)
    let encoded = try JSONEncoder().encode(outgoing)
    let submitted = try JSONDecoder().decode([SharedSavingsGoal].self, from: encoded)
    precondition(submitted.count == 1 && submitted[0].id == fromMember)
    precondition(submitted[0].authoredByMember == true && submitted[0].completedAt == nil)
    try owner.importMemberCreations(submitted)
    try owner.importMemberCreations(submitted)
    let received = try ownerContext.fetch(FetchDescriptor<LocalSavingsGoal>())
    precondition(received.count == 2)
    guard let created = received.first(where: { $0.id == fromMember }) else {
      fatalError("No llegó la meta creada por el miembro.")
    }
    precondition(created.bank == .personal && created.name == draft.name
      && created.authoredByMember == true && created.completedAt == nil)
    do {
      try member.importMemberCreations(submitted)
      fatalError("Un miembro no debe aceptar sus propias solicitudes.")
    } catch LocalSavingsGoals.Failure.notAllowed {}

    let changed = SavingsGoalDraft(name: "Bicicleta azul", target: 1_200, targetDate: nil)
    try member.update(id: fromMember, draft: changed)
    let ownerHistory = try LocalSavingsGoals.personalGoalsForSharing(in: ownerContext)
    let pending = try LocalMovementLedger(context: memberContext)
      .applySharedPersonalHistory([], goals: ownerHistory)
    let local = try memberContext.fetch(FetchDescriptor<LocalSavingsGoal>())
    precondition(local.count == 2 && local.first(where: { $0.id == fromMember })?.name == changed.name)
    let remaining = try LocalSavingsGoals.memberCreations(in: memberContext)
    let ownerMovements = try ownerContext.fetch(FetchDescriptor<LocalMovement>())
    precondition(pending == 1 && remaining.isEmpty && ownerMovements.isEmpty)
  }

  @MainActor
  private static func checkPersonalGoalReplica() throws {
    let schema = Schema([LocalMovement.self, LocalSavingsGoal.self])
    let config = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let ownerStore = try ModelContainer(for: schema, configurations: config)
    let memberStore = try ModelContainer(for: schema, configurations: config)
    let ownerContext = ownerStore.mainContext
    let memberContext = memberStore.mainContext
    let owner = LocalSavingsGoals(context: ownerContext, role: .administrator)
    let member = LocalSavingsGoals(context: memberContext, role: .member)
    let ownerLedger = LocalMovementLedger(context: ownerContext)
    let memberLedger = LocalMovementLedger(context: memberContext)

    func replicatedGoals() throws -> [SharedSavingsGoal] {
      let source = try LocalSavingsGoals.personalGoalsForSharing(in: ownerContext)
      return try JSONDecoder().decode([SharedSavingsGoal].self, from: JSONEncoder().encode(source))
    }

    let personalID = UUID()
    let localID = UUID()
    let draft = SavingsGoalDraft(name: "Patines", target: 2_000, targetDate: nil)
    try owner.create(id: personalID, bank: .personal, draft: draft)
    try owner.create(id: UUID(), bank: .secondary, draft: draft)
    try owner.create(id: UUID(), bank: .shared, draft: draft)
    try member.create(id: localID, bank: .personal, draft: draft)
    try ownerLedger.record(
      id: UUID(), bank: .personal, kind: .deposit, unsignedMinorUnits: 3_000,
      concept: "Aporte de prueba", role: .administrator)
    let history = try ownerLedger.personalHistoryForSharing()
    let initial = try replicatedGoals()
    precondition(initial.count == 1 && initial[0].id == personalID)
    try memberLedger.applySharedPersonalHistory(history, goals: initial)
    try memberLedger.applySharedPersonalHistory(history, goals: initial)

    let localGoals = try memberContext.fetch(FetchDescriptor<LocalSavingsGoal>())
    precondition(localGoals.count == 2 && localGoals.contains(where: { $0.id == localID }))
    guard let imported = localGoals.first(where: { $0.id == personalID })
    else { fatalError("No se recibió la meta de la alcancía vinculada.") }
    precondition(imported.firstReachedAt != nil)

    let deadline = Calendar.current.date(byAdding: .day, value: 10, to: .now)!
    let edited = SavingsGoalDraft(name: "Patines azules", target: 2_500, targetDate: deadline)
    try owner.update(id: personalID, draft: edited)
    let updated = try replicatedGoals()
    precondition(updated[0].preserves(initial[0]) && !initial[0].preserves(updated[0]))
    try memberLedger.applySharedPersonalHistory(history, goals: updated)
    precondition(imported.name == edited.name && imported.target == edited.target)
    precondition(imported.targetDate == Calendar.current.startOfDay(for: deadline))

    let anotherID = UUID()
    try owner.create(id: anotherID, bank: .personal, draft: draft)
    try memberLedger.applySharedPersonalHistory(history, goals: replicatedGoals())
    try member.update(id: anotherID, draft: edited)
    try owner.complete(id: anotherID)
    try memberLedger.applySharedPersonalHistory(
      ownerLedger.personalHistoryForSharing(), goals: replicatedGoals())
    let afterCompletion = try memberContext.fetch(FetchDescriptor<LocalSavingsGoal>())
    let completed = afterCompletion.first { $0.id == anotherID }
    precondition(completed?.completedAt != nil && completed?.completedByMember == false)
    precondition(completed?.name == draft.name && completed?.target == draft.target)
    let movements = try memberContext.fetch(FetchDescriptor<LocalMovement>())
    precondition(movements.count == 2 && movements.contains { $0.id == anotherID })
    precondition(LocalMovementLedger.balance(movements, in: .personal) == 1_000)

    let localEdit = SavingsGoalDraft(name: "Mi elección", target: 2_200, targetDate: nil)
    try member.update(id: personalID, draft: localEdit)
    try owner.update(id: personalID, draft: draft)
    let pending = try memberLedger.applySharedPersonalHistory(
      ownerLedger.personalHistoryForSharing(), goals: replicatedGoals())
    precondition(pending == 1 && imported.name == localEdit.name)
  }

  @MainActor
  private static func checkPersonalReplica() throws {
    let schema = Schema([LocalMovement.self, LocalSavingsGoal.self])
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let ownerStore = try ModelContainer(for: schema, configurations: configuration)
    let memberStore = try ModelContainer(for: schema, configurations: configuration)
    let owner = LocalMovementLedger(context: ownerStore.mainContext)
    let member = LocalMovementLedger(context: memberStore.mainContext)
    func balance(_ container: ModelContainer) throws -> Int {
      let entries = try container.mainContext.fetch(FetchDescriptor<LocalMovement>())
      return LocalMovementLedger.balance(entries, in: .personal)
    }

    let deposit = UUID()
    try owner.record(
      id: deposit, bank: .personal, kind: .deposit, unsignedMinorUnits: 3_000,
      concept: "Mesada", role: .administrator)
    try owner.record(
      id: UUID(), bank: .secondary, kind: .deposit, unsignedMinorUnits: 8_000,
      concept: "Otro miembro", role: .administrator)
    let goal = UUID()
    let draft = SavingsGoalDraft(name: "Libro", target: 3_000, targetDate: nil)
    try LocalSavingsGoals(context: memberStore.mainContext, role: .member)
      .create(id: goal, bank: .personal, draft: draft)
    let encoded = try JSONEncoder().encode(owner.personalHistoryForSharing())
    let snapshot = try JSONDecoder().decode([LedgerReplicaMovement].self, from: encoded)
    precondition(snapshot.count == 1 && snapshot.first?.id == deposit)
    try member.applySharedPersonalHistory(snapshot)
    try member.applySharedPersonalHistory(snapshot)
    let received = try memberStore.mainContext.fetch(FetchDescriptor<LocalMovement>())
    let currentGoals = try memberStore.mainContext.fetch(FetchDescriptor<LocalSavingsGoal>())
    precondition(received.count == 1 && received[0].minorUnits == 3_000)
    precondition(currentGoals.first?.id == goal && currentGoals.first?.firstReachedAt != nil)
    let sharedBalance = try balance(memberStore)
    precondition(sharedBalance == 3_000)

    try member.record(
      id: UUID(), bank: .personal, kind: .expense, unsignedMinorUnits: 1_000,
      concept: "Gasto local", role: .member)
    let localSpending = try member.localMemberSpending()
    precondition(localSpending == 1_000)
    let memberExport = try member.personalHistoryForSharing()
    precondition(memberExport == snapshot)
    do {
      try member.applySharedPersonalHistory([])
      fatalError("Se permitió quitar un depósito ya importado.")
    } catch LocalMovementLedger.Failure.conflict {}

    let ownerEntries = try ownerStore.mainContext.fetch(FetchDescriptor<LocalMovement>())
    guard let initial = ownerEntries.first(where: { $0.id == deposit })
    else { fatalError("Falta el depósito del administrador.") }
    try owner.correct(initial, role: .administrator)
    let corrected = try owner.personalHistoryForSharing()
    do {
      try member.applySharedPersonalHistory(corrected)
      fatalError("Se permitió importar una corrección que dejó saldo negativo.")
    } catch LocalMovementLedger.Failure.insufficientFunds {}
    let remaining = try balance(memberStore)
    let memberEntries = try memberStore.mainContext.fetch(FetchDescriptor<LocalMovement>())
    precondition(remaining == 2_000 && memberEntries.count == 2)

    try owner.record(
      id: UUID(), bank: .personal, kind: .deposit, unsignedMinorUnits: 2_500,
      concept: "Reposición", role: .administrator)
    try member.applySharedPersonalHistory(owner.personalHistoryForSharing())
    let reconciled = try balance(memberStore)
    precondition(reconciled == 1_500)
  }

  @MainActor
  private static func checkGoals(in context: ModelContext) throws {
    let administrator = LocalSavingsGoals(context: context, role: .administrator)
    let member = LocalSavingsGoals(context: context, role: .member)
    let ledger = LocalMovementLedger(context: context)
    let goalID = UUID()
    let draft = SavingsGoalDraft(name: "Patines", target: 6_000, targetDate: nil)
    try member.create(id: goalID, bank: .personal, draft: draft)
    try member.create(id: goalID, bank: .personal, draft: draft)
    try administrator.create(id: UUID(), bank: .shared, draft: draft)
    try administrator.create(id: UUID(), bank: .administrator, draft: draft)
    let goals = try context.fetch(FetchDescriptor<LocalSavingsGoal>())
    precondition(goals.count == 3)
    guard let own = goals.first(where: { $0.id == goalID }),
      let shared = goals.first(where: { $0.bank == .shared })
    else { fatalError("No se guardaron las metas.") }
    precondition(LocalSavingsGoals.canRead(.shared, as: .member))
    precondition(!LocalSavingsGoals.canRead(.secondary, as: .member))
    precondition(own.firstReachedAt == nil)

    func rejects(_ failure: LocalSavingsGoals.Failure, _ action: () throws -> Void) throws {
      do {
        try action()
        fatalError("Se permitió una operación indebida en metas.")
      } catch let error as LocalSavingsGoals.Failure {
        precondition(error == failure)
      }
    }

    try rejects(.notAllowed) { try member.update(id: shared.id, draft: draft) }
    try rejects(.notAllowed) { try member.complete(id: shared.id) }
    try rejects(.notAllowed) { try member.create(id: UUID(), bank: .secondary, draft: draft) }
    try rejects(.insufficientFunds) { try member.complete(id: goalID) }
    let invalid = SavingsGoalDraft(name: " ", target: 0, targetDate: nil)
    try rejects(.invalidGoal) { try member.update(id: goalID, draft: invalid) }

    func move(_ kind: LocalMovementKind, value: Int) throws {
      try ledger.record(
        id: UUID(), bank: .personal, kind: kind, unsignedMinorUnits: value,
        concept: "Prueba de meta", role: .administrator)
    }
    try move(.deposit, value: 1_000)
    guard let reached = own.firstReachedAt else { fatalError("Falta el primer alcance.") }
    precondition(own.completedAt == nil)
    try move(.expense, value: 100)
    try rejects(.insufficientFunds) { try member.complete(id: goalID) }
    let revised = SavingsGoalDraft(name: "Patines azules", target: 5_900, targetDate: nil)
    try member.update(id: goalID, draft: revised)
    precondition(own.name == revised.name && own.firstReachedAt == reached)
    try member.complete(id: goalID)
    let completed = own.completedAt
    try member.complete(id: goalID)
    precondition(completed != nil && own.completedAt == completed && own.completedByMember)
    try rejects(.completed) { try member.update(id: goalID, draft: draft) }
    let movements = try context.fetch(FetchDescriptor<LocalMovement>())
    precondition(LocalMovementLedger.balance(movements, in: .personal) == 0)
    let goalExpenses = movements.filter { $0.id == goalID }
    precondition(goalExpenses.count == 1)
    precondition(goalExpenses[0].kind == .expense && goalExpenses[0].minorUnits == -5_900)
    precondition(goalExpenses[0].concept == "Meta completada: Patines azules")
    precondition(goalExpenses[0].bank == .personal && goalExpenses[0].fromMember)
    precondition(!movements.contains { $0.id == shared.id })

    let adminID = UUID()
    try administrator.create(id: adminID, bank: .shared, draft: draft)
    try ledger.record(
      id: UUID(), bank: .shared, kind: .deposit, unsignedMinorUnits: 10_000,
      concept: "Prueba de alcancía compartida", role: .administrator)
    try administrator.complete(id: adminID)
    let familyMovements = try context.fetch(FetchDescriptor<LocalMovement>())
    let adminExpense = familyMovements.first { $0.id == adminID }
    precondition(adminExpense?.bank == .shared && adminExpense?.fromMember == false)
    precondition(adminExpense?.minorUnits == -6_000)
    precondition(LocalMovementLedger.balance(familyMovements, in: .shared) == 4_000)

    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let start = Date(timeIntervalSince1970: 0)
    let deadline = calendar.date(byAdding: .day, value: 8, to: start)!
    var projected = SavingsGoal(
      id: goalID, bankName: "Xavier", name: own.name, available: 300, target: 1_001,
      targetDate: deadline)
    precondition(!projected.canComplete)
    let exact = SavingsGoal(id: goalID, bankName: "Xavier", name: own.name, available: 500, target: 500)
    precondition(exact.canComplete)
    precondition(projected.weeklyPlan(from: start, calendar: calendar) == .init(
      weeks: 2, amount: 351))
    projected.targetDate = start
    precondition(projected.weeklyPlan(from: start, calendar: calendar) == .init(
      weeks: 1, amount: 701))
    precondition(projected.weeklyPlan(from: deadline, calendar: calendar) == nil)
    projected.targetDate = nil
    precondition(projected.weeklyPlan(from: start, calendar: calendar) == nil)
  }
}
