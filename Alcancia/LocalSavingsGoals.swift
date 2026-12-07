#if DEBUG
  import Foundation
  import SwiftData

  @Model
  final class LocalSavingsGoal {
    @Attribute(.unique) private(set) var id: UUID
    private(set) var bankName: String
    private(set) var name: String
    private(set) var target: Int
    private(set) var targetDate: Date?
    private(set) var createdAt: Date
    private(set) var firstReachedAt: Date?
    private(set) var completedAt: Date?
    private(set) var completedByMember = false

    var bank: LocalPiggyBank? { LocalPiggyBank(rawValue: bankName) }

    fileprivate init(id: UUID, bank: LocalPiggyBank, draft: SavingsGoalDraft) {
      self.id = id
      bankName = bank.rawValue
      name = draft.name
      target = draft.target
      targetDate = draft.targetDate
      createdAt = .now
    }

    fileprivate func apply(_ draft: SavingsGoalDraft) {
      name = draft.name
      target = draft.target
      targetDate = draft.targetDate
    }

    fileprivate func reach(with balance: Int, at date: Date) {
      if completedAt == nil && firstReachedAt == nil && balance >= target {
        firstReachedAt = date
      }
    }

    fileprivate func complete(at date: Date, by role: AppRole) {
      completedAt = date
      completedByMember = role == .member
    }
  }

  @MainActor
  struct LocalSavingsGoals {
    enum Failure: LocalizedError {
      case invalidGoal
      case notAllowed
      case notFound
      case completed
      case insufficientFunds
      case conflict

      var errorDescription: String? {
        switch self {
        case .invalidGoal: return "Revisa el nombre, el monto y la fecha de la meta."
        case .notAllowed: return "Solo puedes modificar metas de tu propia alcancía."
        case .notFound: return "La meta ya no está disponible."
        case .completed: return "La meta ya está completada."
        case .insufficientFunds: return "Todavía te falta dinero para completar esta meta."
        case .conflict: return "Ya existe una meta con estos datos de registro."
        }
      }
    }

    let context: ModelContext
    let role: AppRole

    static func canRead(_ bank: LocalPiggyBank, as role: AppRole) -> Bool {
      role == .administrator || bank == .personal || bank == .shared
    }

    func create(id: UUID, bank: LocalPiggyBank, draft: SavingsGoalDraft) throws {
      try requireWrite(to: bank)
      let draft = try validated(draft)
      if let existing = try find(id) {
        guard existing.bank == bank, existing.name == draft.name, existing.target == draft.target,
          existing.targetDate == draft.targetDate
        else { throw Failure.conflict }
        return
      }

      let balance = try balance(in: bank)
      let goal = LocalSavingsGoal(id: id, bank: bank, draft: draft)
      goal.reach(with: balance, at: .now)
      context.insert(goal)
      try commit()
    }

    func update(id: UUID, draft: SavingsGoalDraft) throws {
      let (goal, bank) = try writableGoal(id)
      guard goal.completedAt == nil else { throw Failure.completed }
      let draft = try validated(draft, previousDate: goal.targetDate)
      let balance = try balance(in: bank)
      goal.apply(draft)
      goal.reach(with: balance, at: .now)
      try commit()
    }

    func complete(id: UUID) throws {
      let (goal, bank) = try writableGoal(id)
      guard goal.completedAt == nil else { return }
      do {
        try LocalMovementLedger(context: context).recordGoalExpense(
          goal, in: bank, role: role
        ) { available in
          let now = Date.now
          goal.reach(with: available, at: now)
          goal.complete(at: now, by: role)
        }
      } catch LocalMovementLedger.Failure.insufficientFunds {
        throw Failure.insufficientFunds
      }
    }

    static func markEligible(
      in context: ModelContext, bank: LocalPiggyBank, balance: Int, at date: Date
    ) throws {
      let name = bank.rawValue
      let descriptor = FetchDescriptor<LocalSavingsGoal>(
        predicate: #Predicate { $0.bankName == name && $0.firstReachedAt == nil })
      for goal in try context.fetch(descriptor) {
        goal.reach(with: balance, at: date)
      }
    }

    private func requireWrite(to bank: LocalPiggyBank) throws {
      guard role == .administrator || bank == .personal else { throw Failure.notAllowed }
    }

    private func validated(_ draft: SavingsGoalDraft, previousDate: Date? = nil)
      throws -> SavingsGoalDraft
    {
      let name = draft.name.trimmingCharacters(in: .whitespacesAndNewlines)
      let calendar = Calendar.current
      let date = draft.targetDate.map { calendar.startOfDay(for: $0) }
      guard !name.isEmpty, name.count <= SavingsGoalDraft.maximumNameLength,
        (1...SavingsGoalDraft.maximumTarget).contains(draft.target)
      else { throw Failure.invalidGoal }
      if let date, date < calendar.startOfDay(for: .now),
        date != previousDate.map({ calendar.startOfDay(for: $0) })
      {
        throw Failure.invalidGoal
      }
      return SavingsGoalDraft(name: name, target: draft.target, targetDate: date)
    }

    private func find(_ id: UUID) throws -> LocalSavingsGoal? {
      var descriptor = FetchDescriptor<LocalSavingsGoal>(predicate: #Predicate { $0.id == id })
      descriptor.fetchLimit = 1
      return try context.fetch(descriptor).first
    }

    private func writableGoal(_ id: UUID) throws -> (LocalSavingsGoal, LocalPiggyBank) {
      guard let goal = try find(id), let bank = goal.bank else { throw Failure.notFound }
      try requireWrite(to: bank)
      return (goal, bank)
    }

    private func balance(in bank: LocalPiggyBank) throws -> Int {
      let entries = try context.fetch(FetchDescriptor<LocalMovement>())
      return LocalMovementLedger.balance(entries, in: bank)
    }

    private func commit() throws {
      do {
        try context.save()
      } catch {
        context.rollback()
        throw error
      }
    }
  }
#endif
