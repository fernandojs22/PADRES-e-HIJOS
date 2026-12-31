#if DEBUG || FAMILY_ICLOUD
  import Foundation

  struct FamilyBank: Codable, Identifiable, Equatable {
    struct WeeklyAllowance: Codable, Equatable {
      let amount: Int
      let weekday: Int

      var isValid: Bool {
        (1...100_000_000).contains(amount) && (1...7).contains(weekday)
      }
    }
    struct Movement: Codable, Identifiable, Equatable {
      let id: UUID
      let amount: Int
      var concept: String
      var date: Date? = nil
      var reverses: UUID? = nil
      var fromMember: Bool? = nil
    }

    struct Goal: Codable, Identifiable, Equatable {
      let id: UUID
      var name: String
      var target: Int
      var targetDate: Date?
      var reached: Bool
      var completed: Bool
      var completedByMember: Bool
      /// Opcional para leer las metas guardadas por versiones anteriores.
      var symbol: String? = nil
    }

    struct GoalChange: Codable {
      enum Action: String, Codable { case create, update, complete, delete }

      let requestID: UUID
      let goalID: UUID
      let action: Action
      var name: String? = nil
      var target: Int? = nil
      var date: Date? = nil
      var symbol: String? = nil

      init(requestID: UUID, goalID: UUID, action: Action, draft: SavingsGoalDraft? = nil) {
        self.requestID = requestID
        self.goalID = goalID
        self.action = action
        name = draft?.name
        target = draft?.target
        date = draft?.targetDate
        symbol = draft?.symbol
      }
    }

    struct RenameRequest: Codable, Equatable {
      let id: UUID
      let name: String
    }

    static let maximumNameLength = 40
    static let symbols = ["star.fill", "heart.fill", "gift.fill", "sun.max.fill"]

    let id: String
    let name: String
    let currency: String
    let personalOwner: String?
    var movements: [Movement]
    var symbol: String? = nil
    var goals: [Goal]? = nil
    var handledGoalRequests: Set<UUID>? = nil
    var deletedGoalIDs: Set<UUID>? = nil
    var alias: String? = nil
    var handledRenameRequests: Set<UUID>? = nil
    var rejectedRequests: Set<UUID>? = nil
    var weeklyAllowance: WeeklyAllowance? = nil
    var handledAllowanceRequests: Set<UUID>? = nil
    var handledMovementEdits: Set<UUID>? = nil
    var resetGeneration: Int? = nil

    /// Vacía la alcancía personal sin perder su identidad ni su configuración.
    func emptied(for generation: Int) -> Self? {
      guard personalOwner == id, generation > (resetGeneration ?? 0) else { return nil }
      return .init(
        id: id, name: name, currency: currency, personalOwner: personalOwner,
        movements: [], symbol: symbol, alias: alias, weeklyAllowance: weeklyAllowance,
        resetGeneration: generation)
    }

    func acceptsLedgerWrites(in generation: Int) -> Bool {
      (resetGeneration ?? 0) <= generation
    }

    var displayName: String { alias ?? name }
    var balance: Int { movements.reduce(0) { $0 + $1.amount } }

    static func validatedName(_ value: String) -> String? {
      let name = value.trimmingCharacters(in: .whitespacesAndNewlines)
      guard (1...maximumNameLength).contains(name.count),
        name.rangeOfCharacter(from: .newlines) == nil
      else { return nil }
      return name
    }

    mutating func rename(to value: String, memberRequestID: UUID? = nil) throws -> Bool {
      guard let value = Self.validatedName(value) else { throw Failure.invalidName }
      if let memberRequestID {
        var handled = handledRenameRequests ?? []
        guard handled.insert(memberRequestID).inserted else { return false }
        handledRenameRequests = handled
      } else if displayName == value {
        return false
      }
      alias = value == name ? nil : value
      return true
    }

    mutating func correct(
      _ id: UUID, reversalID: UUID, replacement: UInt?, replacementID: UUID, concept: String?,
      date: Date? = nil, recordedAt: Date = .now
    ) throws {
      if handledMovementEdits?.contains(reversalID) == true
        || movements.contains(where: { $0.id == reversalID && $0.reverses == id }) { return }
      guard let index = movements.firstIndex(where: { $0.id == id }),
        movements[index].reverses == nil, !movements.contains(where: { $0.reverses == id })
      else { throw Failure.invalidBank }
      let original = movements[index]
      if let replacement {
        guard (1...100_000_000).contains(replacement), let concept,
          !concept.isEmpty, concept.count <= 120
        else { throw Failure.invalidBank }
        if replacement == UInt(abs(original.amount)) {
          movements[index].concept = concept
          movements[index].date = date ?? original.date
          var handled = handledMovementEdits ?? []
          handled.insert(reversalID)
          handledMovementEdits = handled
          return
        }
      }
      var changes: [Movement] = [
        .init(id: reversalID, amount: -original.amount, concept: "Corrección de " + original.concept,
              date: recordedAt, reverses: id),
      ]
      if let replacement, let concept {
        let amount = Int(replacement) * (original.amount < 0 ? -1 : 1)
        changes.append(.init(id: replacementID, amount: amount, concept: concept,
                             date: date ?? original.date))
      }
      guard balance + changes.reduce(0, { $0 + $1.amount }) >= 0
      else { throw Failure.insufficientFunds }
      movements.append(contentsOf: changes)
      markReachedGoals()
    }

    mutating func markReachedGoals() {
      guard let goals, goals.contains(where: { !$0.reached && $0.target <= balance })
      else { return }
      let available = balance
      self.goals = goals.map { goal in
        var updated = goal
        if goal.target <= available { updated.reached = true }
        return updated
      }
    }

    enum Failure: LocalizedError {
      case invalidAccess
      case invalidBank
      case invalidName
      case insufficientFunds

      var errorDescription: String? {
        switch self {
        case .invalidAccess: return AppLanguage.text("iCloud aún no confirmó el acceso a esta alcancía.")
        case .invalidBank: return AppLanguage.text("Revisa el nombre, los miembros y el importe de la alcancía.")
        case .invalidName: return AppLanguage.format("Escribe un nombre de 1 a %lld caracteres.", FamilyBank.maximumNameLength)
        case .insufficientFunds: return AppLanguage.text("La alcancía no tiene saldo suficiente.")
        }
      }
    }

    mutating func apply(
      _ change: GoalChange, madeByMember: Bool, recordedAt: Date = .now
    ) throws -> Bool {
      var handled = handledGoalRequests ?? []
      guard handled.insert(change.requestID).inserted else { return false }

      var goals = self.goals ?? []
      let index = goals.firstIndex { $0.id == change.goalID }
      switch change.action {
      case .create, .update:
        if deletedGoalIDs?.contains(change.goalID) == true { return false }
        if change.action == .create, index != nil { return false }
        guard let name = change.name?.trimmingCharacters(in: .whitespacesAndNewlines),
          !name.isEmpty, name.count <= SavingsGoalDraft.maximumNameLength,
          let target = change.target, (1...SavingsGoalDraft.maximumTarget).contains(target)
        else { throw Failure.invalidBank }
        if change.action == .create {
          guard goals.count < 100 else { throw Failure.invalidBank }
          goals.append(.init(
            id: change.goalID, name: name, target: target, targetDate: change.date,
            reached: balance >= target, completed: false, completedByMember: false,
            symbol: DreamArtwork.validatedGoalSymbol(change.symbol)))
        } else {
          guard let index, !goals[index].completed else { throw Failure.invalidBank }
          goals[index].name = name
          goals[index].target = target
          goals[index].targetDate = change.date
          // Una versión anterior no envía el dibujo: se conserva el que había.
          if let symbol = DreamArtwork.validatedGoalSymbol(change.symbol) {
            goals[index].symbol = symbol
          }
        }
      case .delete:
        guard !madeByMember else { throw Failure.invalidAccess }
        guard let index else { return false }
        goals.remove(at: index)
        var deleted = deletedGoalIDs ?? []
        deleted.insert(change.goalID)
        deletedGoalIDs = deleted
      case .complete:
        guard let index else { throw Failure.invalidBank }
        guard !goals[index].completed else { return false }
        let target = goals[index].target
        guard target <= balance else { throw Failure.insufficientFunds }
        goals[index].reached = true
        goals[index].completed = true
        goals[index].completedByMember = madeByMember
        movements.append(.init(
          id: goals[index].id, amount: -target, concept: "Meta completada: " + goals[index].name,
          date: recordedAt, fromMember: madeByMember))
      }
      self.goals = goals
      handledGoalRequests = handled
      markReachedGoals()
      return true
    }
  }
#endif
