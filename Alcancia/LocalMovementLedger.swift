#if DEBUG
  import Foundation
  import SwiftData

  enum LocalPiggyBank: String, CaseIterable, Identifiable {
    case administrator = "Fernando"
    case personal = "Xavier"
    case secondary = "Josefina"
    case shared = "Vacaciones"

    var id: Self { self }
  }

  enum LocalMovementKind: String {
    case deposit
    case expense
    case correction

    var title: String {
      switch self {
      case .deposit: return "Depósito"
      case .expense: return "Gasto"
      case .correction: return "Corrección"
      }
    }
  }

  @Model
  final class LocalMovement {
    @Attribute(.unique) private(set) var id: UUID
    private(set) var bankName: String
    private(set) var kindName: String
    private(set) var minorUnits: Int
    private(set) var concept: String
    private(set) var recordedAt: Date
    private(set) var movementDate: Date?
    private(set) var fromMember: Bool
    private(set) var reverses: UUID?

    var bank: LocalPiggyBank? { LocalPiggyBank(rawValue: bankName) }
    var kind: LocalMovementKind? { LocalMovementKind(rawValue: kindName) }

    fileprivate init(
      id: UUID, bank: LocalPiggyBank, kind: LocalMovementKind, minorUnits: Int,
      concept: String, fromMember: Bool, reverses: UUID? = nil, movementDate: Date? = nil
    ) {
      self.id = id
      bankName = bank.rawValue
      kindName = kind.rawValue
      self.minorUnits = minorUnits
      self.concept = concept
      recordedAt = Date()
      self.movementDate = movementDate
      self.fromMember = fromMember
      self.reverses = reverses
    }
  }

  @MainActor
  struct LocalMovementLedger {
    enum Failure: LocalizedError {
      case invalidMovement
      case notAllowed
      case insufficientFunds
      case conflict

      var errorDescription: String? {
        switch self {
        case .invalidMovement: return "Escribe un importe válido y un concepto."
        case .notAllowed: return "Tu rol solo puede registrar gastos en tu propia alcancía."
        case .insufficientFunds: return "La alcancía no tiene suficiente dinero para este movimiento."
        case .conflict: return "Ese movimiento ya existe con otros datos o ya fue corregido."
        }
      }
    }

    static func familyContainer(accountKey: String, familyID: UUID) -> Result<ModelContainer, Error> {
      Result { try openStore(named: "MovimientosFamilia-\(accountKey)-\(familyID.uuidString)") }
    }

    private static func openStore(named name: String) throws -> ModelContainer {
      let schema = Schema([LocalMovement.self, LocalSavingsGoal.self])
      let configuration = ModelConfiguration(name, schema: schema, cloudKitDatabase: .none)
      return try ModelContainer(for: schema, configurations: configuration)
    }

    let context: ModelContext

    static func balance(_ entries: [LocalMovement], in bank: LocalPiggyBank) -> Int {
      entries.filter { $0.bank == bank }.reduce(0) { $0 + $1.minorUnits }
    }

    static func minorUnits(from input: String) -> Int? {
      guard let units = Int(input), (1...1_000_000).contains(units) else { return nil }
      return units * 100
    }

    func record(
      id: UUID, bank: LocalPiggyBank, kind: LocalMovementKind, unsignedMinorUnits: Int,
      concept: String, role: AppRole, date: Date? = nil
    ) throws {
      let name = concept.trimmingCharacters(in: .whitespacesAndNewlines)
      guard (1...100_000_000).contains(unsignedMinorUnits), !name.isEmpty,
        name.count <= 120, kind != .correction
      else { throw Failure.invalidMovement }
      guard role == .administrator || (kind == .expense && bank == .personal)
      else { throw Failure.notAllowed }
      let signedAmount = kind == .deposit ? unsignedMinorUnits : -unsignedMinorUnits
      try append(
        LocalMovement(
          id: id, bank: bank, kind: kind, minorUnits: signedAmount,
          concept: name, fromMember: role == .member,
          movementDate: date.map { Calendar.current.startOfDay(for: $0) }))
    }

    func correct(_ movement: LocalMovement, role: AppRole) throws {
      guard role == .administrator, let bank = movement.bank, movement.kind != .correction
      else { throw Failure.notAllowed }
      try append(
        LocalMovement(
          id: UUID(), bank: bank, kind: .correction, minorUnits: -movement.minorUnits,
          concept: "Corrección de \(movement.concept)", fromMember: false, reverses: movement.id))
    }

    func recordGoalExpense(
      _ goal: LocalSavingsGoal, in bank: LocalPiggyBank, role: AppRole,
      complete: @escaping (Int) -> Void
    ) throws {
      guard goal.bank == bank, (1...SavingsGoalDraft.maximumTarget).contains(goal.target)
      else { throw Failure.invalidMovement }
      guard role == .administrator || bank == .personal else { throw Failure.notAllowed }
      try append(
        LocalMovement(
          id: goal.id, bank: bank, kind: .expense, minorUnits: -goal.target,
          concept: "Meta completada: \(goal.name)", fromMember: role == .member),
        completingGoal: complete)
    }

    private func append(
      _ movement: LocalMovement, completingGoal: ((Int) -> Void)? = nil
    ) throws {
      let entries = try context.fetch(FetchDescriptor<LocalMovement>())
      if let original = entries.first(where: { $0.id == movement.id }) {
        guard completingGoal == nil, original.bank == movement.bank, original.kind == movement.kind,
          original.minorUnits == movement.minorUnits, original.concept == movement.concept,
          original.fromMember == movement.fromMember,
          original.movementDate == movement.movementDate
        else { throw Failure.conflict }
        return
      }
      if let target = movement.reverses {
        guard entries.contains(where: { $0.id == target }),
          !entries.contains(where: { $0.reverses == target })
        else { throw Failure.conflict }
      }
      guard let bank = movement.bank else { throw Failure.invalidMovement }
      let available = Self.balance(entries, in: bank)
      let balance = available + movement.minorUnits
      guard balance >= 0 else { throw Failure.insufficientFunds }
      context.insert(movement)
      do {
        completingGoal?(available)
        try LocalSavingsGoals.markEligible(in: context, bank: bank, balance: balance, at: .now)
        try context.save()
      } catch {
        context.rollback()
        throw error
      }
    }
  }
#endif
