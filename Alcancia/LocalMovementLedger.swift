#if DEBUG || FAMILY_ICLOUD
  import Foundation
  import SwiftData

  enum LocalPiggyBank: String, CaseIterable, Identifiable {
    case administrator = "Fernando"
    case personal = "Xavier"
    case secondary = "Josefina"
    case shared = "Vacaciones"

    var id: Self { self }
  }

  enum LocalMovementKind: String, Codable, Sendable {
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
    fileprivate var confirmedByHistory: Bool?
    fileprivate var metadataRevision: Int?

    var bank: LocalPiggyBank? { LocalPiggyBank(rawValue: bankName) }
    var kind: LocalMovementKind? { LocalMovementKind(rawValue: kindName) }
    var awaitsHistoryConfirmation: Bool { fromMember && confirmedByHistory != true }

    fileprivate func updateMetadata(concept: String, date: Date?, revision: Int?) {
      self.concept = concept
      movementDate = date
      metadataRevision = revision
    }

    fileprivate init(
      id: UUID, bank: LocalPiggyBank, kind: LocalMovementKind, minorUnits: Int,
      concept: String, fromMember: Bool, reverses: UUID? = nil, movementDate: Date? = nil,
      recordedAt: Date = .now
    ) {
      self.id = id
      bankName = bank.rawValue
      kindName = kind.rawValue
      self.minorUnits = minorUnits
      self.concept = concept
      self.recordedAt = recordedAt
      self.movementDate = movementDate
      self.fromMember = fromMember
      self.reverses = reverses
    }
  }

  @Model
  final class LocalLedgerGeneration {
    var number: Int

    init(number: Int) {
      self.number = number
    }
  }

  struct LedgerReplicaMovement: Codable, Equatable, Sendable {
    let id: UUID
    let kind: LocalMovementKind
    let minorUnits: Int
    let concept: String
    let recordedAt: Date
    let movementDate: Date?
    let reverses: UUID?
    let memberExpense: Bool?
    let metadataRevision: Int?

    init?(_ movement: LocalMovement) {
      guard movement.bank == .personal, let kind = movement.kind
      else { return nil }
      id = movement.id
      self.kind = kind
      minorUnits = movement.minorUnits
      concept = movement.concept
      recordedAt = movement.recordedAt
      movementDate = movement.movementDate
      reverses = movement.reverses
      memberExpense = movement.fromMember ? true : nil
      metadataRevision = movement.metadataRevision
    }

    var validMemberDebit: Bool {
      memberExpense == true && kind == .expense && reverses == nil
        && (-SavingsGoalDraft.maximumTarget ... -1).contains(minorUnits)
        && !concept.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && concept.count <= 150
    }

    func preserves(_ previous: Self) -> Bool {
      self == previous || (
        kind != .correction && id == previous.id && kind == previous.kind
          && minorUnits == previous.minorUnits && recordedAt == previous.recordedAt
          && reverses == previous.reverses && memberExpense == previous.memberExpense
          && (metadataRevision ?? 0) > (previous.metadataRevision ?? 0))
    }

    static func validated(_ movements: [Self]) throws -> [UUID: Self] {
      var byID: [UUID: Self] = [:]
      var reversed = Set<UUID>()
      var total = 0
      for movement in movements {
        guard movement.minorUnits != 0,
          (-SavingsGoalDraft.maximumTarget...SavingsGoalDraft.maximumTarget)
            .contains(movement.minorUnits),
          !movement.concept.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
          movement.concept.utf8.count <= 2048,
          movement.memberExpense != true || movement.validMemberDebit,
          movement.metadataRevision.map({ $0 > 0 }) != false,
          byID.updateValue(movement, forKey: movement.id) == nil
        else { throw LocalMovementLedger.Failure.conflict }
        let (next, overflow) = total.addingReportingOverflow(movement.minorUnits)
        guard !overflow else { throw LocalMovementLedger.Failure.conflict }
        total = next
        switch movement.kind {
        case .deposit:
          guard movement.minorUnits > 0, movement.reverses == nil
          else { throw LocalMovementLedger.Failure.conflict }
        case .expense:
          guard movement.minorUnits < 0, movement.reverses == nil
          else { throw LocalMovementLedger.Failure.conflict }
        case .correction:
          guard let id = movement.reverses, reversed.insert(id).inserted
          else { throw LocalMovementLedger.Failure.conflict }
        }
      }
      for movement in movements where movement.kind == .correction {
        guard let id = movement.reverses, let original = byID[id], original.kind != .correction,
          movement.minorUnits == -original.minorUnits
        else { throw LocalMovementLedger.Failure.conflict }
      }
      guard total >= 0 else { throw LocalMovementLedger.Failure.insufficientFunds }
      return byID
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
        case .invalidMovement: return AppLanguage.text("Escribe un importe válido y un concepto.")
        case .notAllowed: return AppLanguage.text("Tu rol solo puede registrar gastos en tu propia alcancía.")
        case .insufficientFunds: return AppLanguage.text("La alcancía no tiene suficiente dinero para este movimiento.")
        case .conflict: return AppLanguage.text("Ese movimiento ya existe con otros datos o ya fue corregido.")
        }
      }
    }

    static func familyContainer(accountKey: String, familyID: UUID) -> Result<ModelContainer, Error> {
      Result { try openStore(named: "MovimientosFamilia-\(accountKey)-\(familyID.uuidString)") }
    }

    static let familySchema = Schema([
      LocalMovement.self, LocalSavingsGoal.self, LocalLedgerGeneration.self,
    ])

    private static func openStore(named name: String) throws -> ModelContainer {
      let schema = familySchema
      let configuration = ModelConfiguration(name, schema: schema, cloudKitDatabase: .none)
      return try ModelContainer(for: schema, configurations: configuration)
    }

    let context: ModelContext

    @discardableResult
    func adoptFamilyGeneration(_ number: Int) throws -> Bool {
      let previous = try context.fetch(FetchDescriptor<LocalLedgerGeneration>()).first
      let current = previous?.number ?? 0
      guard number >= current else { throw Failure.conflict }
      guard number > current else { return false }

      do {
        for movement in try context.fetch(FetchDescriptor<LocalMovement>()) {
          context.delete(movement)
        }
        for goal in try context.fetch(FetchDescriptor<LocalSavingsGoal>()) {
          context.delete(goal)
        }
        if let previous {
          previous.number = number
        } else {
          context.insert(LocalLedgerGeneration(number: number))
        }
        try context.save()
        return true
      } catch {
        context.rollback()
        throw error
      }
    }

    func personalHistoryForSharing() throws -> [LedgerReplicaMovement] {
      let entries = try context.fetch(
        FetchDescriptor<LocalMovement>(sortBy: [SortDescriptor(\.recordedAt)]))
      return entries.filter { !$0.fromMember || $0.confirmedByHistory == true }
        .compactMap(LedgerReplicaMovement.init)
    }

    func memberExpensesForSharing() throws -> [LedgerReplicaMovement] {
      let goalIDs = Set(try context.fetch(FetchDescriptor<LocalSavingsGoal>()).map(\.id))
      return try unconfirmedMemberExpenses().filter { !goalIDs.contains($0.id) }
        .compactMap(LedgerReplicaMovement.init)
    }

    func memberGoalDebits() throws -> [LedgerReplicaMovement] {
      let goalIDs = Set(try context.fetch(FetchDescriptor<LocalSavingsGoal>()).map(\.id))
      return try unconfirmedMemberExpenses().filter { goalIDs.contains($0.id) }
        .compactMap(LedgerReplicaMovement.init)
    }

    func confirmMemberExpense(
      _ value: LedgerReplicaMovement, completingGoal: ((Int) -> Void)? = nil
    ) throws {
      guard value.validMemberDebit,
        completingGoal != nil || ((-100_000_000 ... -1).contains(value.minorUnits)
          && value.concept.count <= 120)
      else { throw Failure.invalidMovement }
      let id = value.id
      let query = FetchDescriptor<LocalMovement>(predicate: #Predicate { $0.id == id })
      if let existing = try context.fetch(query).first {
        guard existing.confirmedByHistory == true, LedgerReplicaMovement(existing)?.preserves(value) == true
        else { throw Failure.conflict }
        return
      }
      try append(localCopy(of: value), completingGoal: completingGoal)
    }

    private func unconfirmedMemberExpenses() throws -> [LocalMovement] {
      let bank = LocalPiggyBank.personal.rawValue
      let filter = #Predicate<LocalMovement> { $0.bankName == bank && $0.fromMember }
      return try context.fetch(FetchDescriptor(predicate: filter))
        .filter { $0.confirmedByHistory != true }
    }

    func localMemberSpending() throws -> Int {
      try unconfirmedMemberExpenses().reduce(0) { $0 - $1.minorUnits }
    }

    @discardableResult
    func applySharedPersonalHistory(
      _ shared: [LedgerReplicaMovement], goals: [SharedSavingsGoal] = []
    ) throws -> Int {
      let remote = try LedgerReplicaMovement.validated(shared)
      let entries = try context.fetch(FetchDescriptor<LocalMovement>())
      let existing = Dictionary(uniqueKeysWithValues: entries.map { ($0.id, $0) })
      var updatedEntries: [(LocalMovement, LedgerReplicaMovement)] = []
      for entry in entries where entry.bank == .personal {
        if let movement = remote[entry.id] {
          guard let previous = LedgerReplicaMovement(entry), movement.preserves(previous)
          else { throw Failure.conflict }
          if movement != previous { updatedEntries.append((entry, movement)) }
        } else if !entry.fromMember || entry.confirmedByHistory == true {
          throw Failure.conflict
        }
      }
      let newEntries = shared.filter { existing[$0.id] == nil }
      guard shared.allSatisfy({ existing[$0.id] == nil || existing[$0.id]?.bank == .personal })
      else { throw Failure.conflict }
      let acknowledgments = entries.filter {
        $0.fromMember && $0.confirmedByHistory != true && remote[$0.id] != nil
      }
      guard !newEntries.isEmpty || !updatedEntries.isEmpty || !goals.isEmpty || !acknowledgments.isEmpty
      else { return 0 }
      let balance = Self.balance(entries, in: .personal)
        + newEntries.reduce(0) { $0 + $1.minorUnits }
      guard balance >= 0 else { throw Failure.insufficientFunds }
      do {
        let pending = try LocalSavingsGoals.stageSharedPersonalGoals(goals, in: context)
        for (entry, movement) in updatedEntries {
          entry.updateMetadata(concept: movement.concept, date: movement.movementDate,
                               revision: movement.metadataRevision)
        }
        for movement in acknowledgments { movement.confirmedByHistory = true }
        for movement in newEntries {
          context.insert(localCopy(of: movement))
        }
        try LocalSavingsGoals.markEligible(in: context, bank: .personal, balance: balance, at: .now)
        if context.hasChanges { try context.save() }
        return pending
      } catch {
        context.rollback()
        throw error
      }
    }

    private func localCopy(of value: LedgerReplicaMovement) -> LocalMovement {
      let movement = LocalMovement(
        id: value.id, bank: .personal, kind: value.kind, minorUnits: value.minorUnits,
        concept: value.concept, fromMember: value.memberExpense == true, reverses: value.reverses,
        movementDate: value.movementDate, recordedAt: value.recordedAt)
      movement.confirmedByHistory = true
      movement.metadataRevision = value.metadataRevision
      return movement
    }

    static func balance(_ entries: [LocalMovement], in bank: LocalPiggyBank) -> Int {
      entries.filter { $0.bank == bank }.reduce(0) { $0 + $1.minorUnits }
    }

    static func minorUnits(from input: String) -> Int? {
      guard let units = Int(input), (1...1_000_000).contains(units) else { return nil }
      return units * 100
    }

    func confirmCotitularDeposit(_ movement: FamilyBank.Movement) throws {
      guard (1...100_000_000).contains(movement.amount), !movement.concept.isEmpty,
        movement.concept.count <= 120
      else { throw Failure.invalidMovement }
      try append(.init(
        id: movement.id, bank: .personal, kind: .deposit, minorUnits: movement.amount,
        concept: movement.concept, fromMember: true, movementDate: movement.date))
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

    func correct(
      _ movement: LocalMovement, role: AppRole, replacement: UInt? = nil, concept: String? = nil,
      date: Date? = nil
    ) throws {
      guard role == .administrator, let bank = movement.bank,
        let kind = movement.kind, kind != .correction
      else { throw Failure.notAllowed }
      let reversal = LocalMovement(
        id: UUID(), bank: bank, kind: .correction, minorUnits: -movement.minorUnits,
        concept: "Corrección de \(movement.concept)", fromMember: false, reverses: movement.id)
      guard let replacement else { try append(reversal); return }
      guard (1...100_000_000).contains(replacement), let concept, !concept.isEmpty, concept.count <= 120
      else { throw Failure.invalidMovement }
      let entries = try context.fetch(FetchDescriptor<LocalMovement>())
      guard !entries.contains(where: { $0.reverses == movement.id }) else { throw Failure.conflict }
      if replacement == UInt(abs(movement.minorUnits)) {
        let revision = movement.metadataRevision ?? 0
        guard revision < Int.max else { throw Failure.conflict }
        movement.updateMetadata(concept: concept, date: date ?? movement.movementDate,
                                revision: revision + 1)
        do { try context.save() } catch {
          context.rollback()
          throw error
        }
        return
      }
      let amount = Int(replacement) * (kind == .expense ? -1 : 1)
      let balance = Self.balance(entries, in: bank) - movement.minorUnits + amount
      guard balance >= 0 else { throw Failure.insufficientFunds }
      do {
        context.insert(reversal)
        context.insert(LocalMovement(
          id: UUID(), bank: bank, kind: kind, minorUnits: amount, concept: concept,
          fromMember: false, movementDate: date ?? movement.movementDate ?? movement.recordedAt))
        try LocalSavingsGoals.markEligible(in: context, bank: bank, balance: balance, at: .now)
        try context.save()
      } catch {
        context.rollback()
        throw error
      }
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
