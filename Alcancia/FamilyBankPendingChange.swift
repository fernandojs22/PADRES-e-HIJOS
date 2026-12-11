#if DEBUG
  import CloudKit
  import Foundation

  struct FamilyBankPendingChange: Codable, Identifiable {
    struct Member: Codable, Equatable {
      let recordName: String
      let zoneName: String
      let ownerName: String
      let name: String

      init(_ member: FamilySharingStore.ConfirmedMember) {
        recordName = member.id.recordName
        zoneName = member.id.zoneID.zoneName
        ownerName = member.id.zoneID.ownerName
        name = member.name
      }

      var confirmed: FamilySharingStore.ConfirmedMember {
        .init(id: .init(recordName: recordName, zoneID: .init(zoneName: zoneName,
              ownerName: ownerName)), name: name)
      }
    }

    enum Action: Codable {
      case create(FamilyBank, [Member])
      case movement(amount: Int, concept: String, date: Date)
      case goal(FamilyBank.GoalChange)
      case rename(String)
      case allowance(FamilyBank.WeeklyAllowance?)
      case correction(original: UUID, replacement: UInt?, replacementID: UUID, concept: String?)
    }

    let id: UUID
    let bankID: String
    let action: Action
    var ledgerGeneration: Int? = nil
    var createdAt: Date? = .now

    func isConfirmed(in bank: FamilyBank) -> Bool {
      switch action {
      case .create:
        return bank.id == bankID
      case .movement, .correction:
        return bank.movements.contains { $0.id == id }
      case .goal:
        return bank.handledGoalRequests?.contains(id) == true
      case .rename:
        return bank.handledRenameRequests?.contains(id) == true
      case .allowance:
        return bank.handledAllowanceRequests?.contains(id) == true
      }
    }

    func apply(to bank: inout FamilyBank, isOwner: Bool) throws {
      guard bank.id == bankID, isOwner || bank.personalOwner == bankID
      else { throw FamilyBank.Failure.invalidAccess }
      guard !isConfirmed(in: bank) else { return }
      switch action {
      case .create:
        return
      case .movement(let amount, let concept, let date):
        guard isOwner || amount < 0, amount != 0, (-100_000_000...100_000_000).contains(amount),
          !concept.isEmpty, concept.count <= 120
        else { throw FamilyBank.Failure.invalidBank }
        guard bank.balance + amount >= 0 else { throw FamilyBank.Failure.insufficientFunds }
        bank.movements.append(.init(
          id: id, amount: amount, concept: concept, date: date, fromMember: !isOwner))
        bank.markReachedGoals()
      case .goal(let change):
        guard try bank.apply(change, madeByMember: !isOwner, recordedAt: createdAt ?? .distantPast)
        else { throw FamilyBank.Failure.invalidBank }
      case .rename(let name):
        _ = try bank.rename(to: name, memberRequestID: id)
      case .allowance(let allowance):
        guard isOwner else { throw FamilyBank.Failure.invalidAccess }
        guard allowance?.isValid != false else { throw FamilyBank.Failure.invalidBank }
        bank.weeklyAllowance = allowance
        var handled = bank.handledAllowanceRequests ?? []
        handled.insert(id)
        bank.handledAllowanceRequests = handled
      case .correction(let original, let replacement, let replacementID, let concept):
        guard isOwner else { throw FamilyBank.Failure.invalidAccess }
        try bank.correct(
          original, reversalID: id, replacement: replacement, replacementID: replacementID,
          concept: concept, recordedAt: createdAt ?? .distantPast)
      }
    }

    @MainActor
    func send(to catalog: FamilyBankCatalog, bank: FamilyBank) async throws {
      switch action {
      case .create(let draft, let recipients):
        _ = try await catalog.createShared(
          id: id, name: draft.name, currency: draft.currency, symbol: draft.symbol ?? "",
          amount: draft.balance, recipients: Set(recipients.map { $0.confirmed.id }))
      case .movement(let amount, let concept, let date):
        if catalog.family.isOwner {
          _ = try await catalog.addMovement(
            id: id, to: bank, amount: amount, concept: concept, date: date)
        } else {
          try await catalog.submitExpense(
            id: id, bank: bank, amount: -amount, concept: concept, date: date)
        }
      case .goal(let change):
        _ = try await catalog.changeGoal(change, in: bank)
      case .rename(let name):
        _ = try await catalog.rename(id: id, bankID: bankID, name: name)
      case .allowance:
        try await catalog.saveAllowance(self)
      case .correction(let original, let replacement, let replacementID, let concept):
        try await catalog.correctMovement(
          original, in: bankID, reversalID: id, replacement: replacement,
          replacementID: replacementID, concept: concept)
      }
    }
  }
#endif
