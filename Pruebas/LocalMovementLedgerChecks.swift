import Foundation
import SwiftData

enum AppRole { case administrator, member }

@main
struct LocalLedgerVerification {
  @MainActor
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
    print("Libro mayor, permisos, reintentos y avisos verificados.")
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
