import Foundation
import SwiftData

enum AppRole { case administrator, member }

@main
struct LocalLedgerVerification {
  @MainActor
  static func main() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: LocalMovement.self, configurations: configuration)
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
}
