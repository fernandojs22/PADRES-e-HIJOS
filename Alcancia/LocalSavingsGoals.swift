#if DEBUG || FAMILY_ICLOUD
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
    private(set) var modifiedAt: Date?
    private(set) var lastSharedVersion: Data?
    private(set) var authoredByMember: Bool?
    private(set) var deletedAt: Date?

    var bank: LocalPiggyBank? { LocalPiggyBank(rawValue: bankName) }

    fileprivate init(
      id: UUID, bank: LocalPiggyBank, draft: SavingsGoalDraft, createdAt: Date = .now
    ) {
      self.id = id
      bankName = bank.rawValue
      name = draft.name
      target = draft.target
      targetDate = draft.targetDate
      self.createdAt = createdAt
    }

    fileprivate func apply(_ draft: SavingsGoalDraft) {
      name = draft.name
      target = draft.target
      targetDate = draft.targetDate
      advanceRevision(at: .now)
    }

    fileprivate func reach(with balance: Int, at date: Date) {
      if completedAt == nil && firstReachedAt == nil && balance >= target {
        firstReachedAt = date
      }
    }

    fileprivate func complete(at date: Date, by role: AppRole) {
      completedAt = date
      completedByMember = role == .member
      advanceRevision(at: date)
    }

    fileprivate func remove() {
      advanceRevision(at: .now)
      deletedAt = modifiedAt
    }

    fileprivate func applyShared(_ goal: SharedSavingsGoal) throws {
      let version = try JSONEncoder().encode(goal)
      name = goal.name
      target = goal.target
      targetDate = goal.targetDate
      completedByMember = completedByMember && completedAt == goal.completedAt
      completedAt = goal.completedAt
      modifiedAt = goal.modifiedAt
      authoredByMember = goal.authoredByMember
      deletedAt = goal.deletedAt
      lastSharedVersion = version
    }

    fileprivate func acknowledgeMemberGoal(_ goal: SharedSavingsGoal) throws {
      lastSharedVersion = try JSONEncoder().encode(goal)
      authoredByMember = true
    }

    fileprivate func applyMemberCreation(_ goal: SharedSavingsGoal) {
      modifiedAt = goal.modifiedAt
      authoredByMember = true
    }

    fileprivate func confirmMemberCompletion(
      at completed: Date, revision: Date, available: Int
    ) {
      reach(with: available, at: completed)
      complete(at: completed, by: .member)
      modifiedAt = max(modifiedAt ?? createdAt, revision)
    }

    private func advanceRevision(at date: Date) {
      let previous = modifiedAt ?? createdAt
      modifiedAt = max(date, previous.addingTimeInterval(0.001))
    }
  }

  struct SharedSavingsGoal: Codable, Equatable, Sendable {
    let id: UUID
    let name: String
    let target: Int
    let targetDate: Date?
    let createdAt: Date
    let modifiedAt: Date
    let completedAt: Date?
    let authoredByMember: Bool?
    let deletedAt: Date?

    init(_ goal: LocalSavingsGoal, asMemberCreation: Bool = false) {
      id = goal.id
      name = goal.name
      target = goal.target
      targetDate = goal.targetDate
      createdAt = goal.createdAt
      modifiedAt = goal.modifiedAt ?? goal.createdAt
      completedAt = asMemberCreation ? nil : goal.completedAt
      authoredByMember = asMemberCreation ? true : goal.authoredByMember
      deletedAt = asMemberCreation ? nil : goal.deletedAt
    }

    var draft: SavingsGoalDraft {
      SavingsGoalDraft(name: name, target: target, targetDate: targetDate)
    }

    static func validated(_ goals: [Self]) throws -> [UUID: Self] {
      var result: [UUID: Self] = [:]
      for goal in goals {
        guard !goal.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
          goal.name.count <= SavingsGoalDraft.maximumNameLength,
          (1...SavingsGoalDraft.maximumTarget).contains(goal.target),
          goal.modifiedAt >= goal.createdAt,
          goal.deletedAt == nil || goal.deletedAt == goal.modifiedAt,
          result.updateValue(goal, forKey: goal.id) == nil
        else { throw LocalSavingsGoals.Failure.invalidGoal }
      }
      return result
    }

    func preserves(_ previous: Self) -> Bool {
      self == previous || (
        id == previous.id && createdAt == previous.createdAt && modifiedAt > previous.modifiedAt
          && authoredByMember == previous.authoredByMember
          && previous.deletedAt == nil
          && (previous.completedAt == nil || (
            deletedAt != nil && completedAt == previous.completedAt)))
    }
  }

  enum MemberGoalAuthor {
    static func matches(
      member: String, creator: String?, editor: String?, required: Bool
    ) -> Bool {
      if required { return creator == member && editor == member }
      return (creator ?? member) == member && (editor ?? member) == member
    }
  }

  struct MemberGoalCompletion: Codable {
    let goal: SharedSavingsGoal
    let expense: LedgerReplicaMovement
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
        case .invalidGoal: return AppLanguage.text("Revisa el nombre, el monto y la fecha de la meta.")
        case .notAllowed: return AppLanguage.text("Solo puedes modificar metas de tu propia alcancía.")
        case .notFound: return AppLanguage.text("La meta ya no está disponible.")
        case .completed: return AppLanguage.text("La meta ya está completada.")
        case .insufficientFunds: return AppLanguage.text("Todavía te falta dinero para completar esta meta.")
        case .conflict: return AppLanguage.text("Ya existe una meta con estos datos de registro.")
        }
      }
    }

    let context: ModelContext
    let role: AppRole

    static func canRead(_ bank: LocalPiggyBank, as role: AppRole) -> Bool {
      role == .administrator || bank == .personal || bank == .shared
    }

    static func personalGoalsForSharing(in context: ModelContext) throws -> [SharedSavingsGoal] {
      let bank = LocalPiggyBank.personal.rawValue
      let query = FetchDescriptor<LocalSavingsGoal>(predicate: #Predicate { $0.bankName == bank })
      return try context.fetch(query).map { SharedSavingsGoal($0) }
    }

    static func memberCreations(in context: ModelContext) throws -> [SharedSavingsGoal] {
      let bank = LocalPiggyBank.personal.rawValue
      let query = FetchDescriptor<LocalSavingsGoal>(
        predicate: #Predicate { $0.bankName == bank && $0.lastSharedVersion == nil && $0.deletedAt == nil })
      return try context.fetch(query).map { SharedSavingsGoal($0, asMemberCreation: true) }
    }

    static func memberCompletions(in context: ModelContext) throws -> [MemberGoalCompletion] {
      let goals = try context.fetch(FetchDescriptor<LocalSavingsGoal>())
      let byID = Dictionary(uniqueKeysWithValues: goals.map { ($0.id, $0) })
      return try LocalMovementLedger(context: context).memberGoalDebits().compactMap { expense in
        guard let goal = byID[expense.id], goal.completedByMember, goal.completedAt != nil, goal.deletedAt == nil
        else { return nil }
        return MemberGoalCompletion(goal: SharedSavingsGoal(goal), expense: expense)
      }
    }

    func confirmMemberCompletion(_ request: MemberGoalCompletion) throws {
      guard role == .administrator else { throw Failure.notAllowed }
      let received = request.goal
      let expense = request.expense
      guard let completed = received.completedAt, expense.id == received.id,
        let goal = try find(received.id), goal.bank == .personal, goal.deletedAt == nil,
        goal.name == received.name, goal.createdAt == received.createdAt,
        (1...SavingsGoalDraft.maximumTarget).contains(goal.target),
        received.target == goal.target, expense.minorUnits == -goal.target,
        expense.concept == "Meta completada: \(goal.name)",
        goal.completedAt == nil || (goal.completedAt == completed && goal.completedByMember)
      else { throw Failure.conflict }
      try LocalMovementLedger(context: context).confirmMemberExpense(expense) { available in
        goal.confirmMemberCompletion(
          at: completed, revision: received.modifiedAt, available: available)
      }
    }

    func importMemberCreations(_ submitted: [SharedSavingsGoal]) throws {
      guard role == .administrator else { throw Failure.notAllowed }
      _ = try SharedSavingsGoal.validated(submitted)
      let own = try context.fetch(FetchDescriptor<LocalSavingsGoal>())
      let byID = Dictionary(uniqueKeysWithValues: own.map { ($0.id, $0) })
      let new = try submitted.filter { value in
        guard value.authoredByMember == true, value.completedAt == nil, value.deletedAt == nil
        else { throw Failure.invalidGoal }
        guard let existing = byID[value.id] else { return true }
        guard existing.bank == .personal, existing.authoredByMember == true,
          existing.createdAt == value.createdAt
        else { throw Failure.conflict }
        return false
      }
      guard !new.isEmpty else { return }
      let available = try balance(in: .personal)
      for value in new {
        let goal = LocalSavingsGoal(
          id: value.id, bank: .personal, draft: value.draft, createdAt: value.createdAt)
        goal.applyMemberCreation(value)
        goal.reach(with: available, at: .now)
        context.insert(goal)
      }
      try commit()
    }

    static func stageSharedPersonalGoals(
      _ shared: [SharedSavingsGoal], in context: ModelContext
    ) throws -> Int {
      _ = try SharedSavingsGoal.validated(shared)
      let local = try context.fetch(FetchDescriptor<LocalSavingsGoal>())
      let byID = Dictionary(uniqueKeysWithValues: local.map { ($0.id, $0) })
      var pending = 0
      for received in shared {
        if let existing = byID[received.id] {
          guard existing.bank == .personal else { throw Failure.conflict }
          if received.deletedAt != nil {
            if let data = existing.lastSharedVersion {
              let previous = try JSONDecoder().decode(SharedSavingsGoal.self, from: data)
              guard received.preserves(previous) else { throw Failure.conflict }
            } else {
              guard received.authoredByMember == true, existing.createdAt == received.createdAt
              else { throw Failure.conflict }
            }
            try existing.applyShared(received)
            continue
          }
          guard let data = existing.lastSharedVersion else {
            guard received.authoredByMember == true, existing.createdAt == received.createdAt
            else { throw Failure.conflict }
            if SharedSavingsGoal(existing, asMemberCreation: true) == received,
              existing.completedAt == nil
            {
              try existing.applyShared(received)
            } else {
              try existing.acknowledgeMemberGoal(received)
              pending += 1
            }
            continue
          }
          let previous = try JSONDecoder().decode(SharedSavingsGoal.self, from: data)
          guard received.preserves(previous) else { throw Failure.conflict }
          let confirmsCompletion = received.completedAt != nil
            && (existing.completedAt == nil || existing.completedAt == received.completedAt)
          guard SharedSavingsGoal(existing) == previous || confirmsCompletion else {
            pending += 1
            continue
          }
          if received != previous { try existing.applyShared(received) }
        } else {
          let goal = LocalSavingsGoal(
            id: received.id, bank: .personal, draft: received.draft, createdAt: received.createdAt)
          try goal.applyShared(received)
          context.insert(goal)
        }
      }
      return pending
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

    func delete(id: UUID) throws {
      guard role == .administrator, let goal = try find(id) else { throw Failure.notAllowed }
      guard goal.deletedAt == nil else { return }
      goal.remove()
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
      guard let goal = try find(id), goal.deletedAt == nil, let bank = goal.bank else { throw Failure.notFound }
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
