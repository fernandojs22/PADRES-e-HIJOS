#if DEBUG || FAMILY_ICLOUD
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
      case contribution(FamilyBankCatalog.Contribution)
      case goal(FamilyBank.GoalChange)
      case rename(String)
      case allowance(FamilyBank.WeeklyAllowance?)
      case correction(
        original: UUID, replacement: UInt?, replacementID: UUID, concept: String?, date: Date? = nil)
    }

    let id: UUID
    let bankID: String
    let action: Action
    var ledgerGeneration: Int? = nil
    var createdAt: Date? = .now

    var contributionGrant: String? {
      guard case .contribution(let request) = action else { return nil }
      return request.grant
    }

    var isOwnerLedgerWrite: Bool {
      switch action {
      case .movement, .correction: return true
      default: return false
      }
    }

    func isConfirmed(in bank: FamilyBank) -> Bool {
      switch action {
      case .create:
        return bank.id == bankID
      case .movement, .contribution:
        return bank.movements.contains { $0.id == id }
      case .correction:
        return bank.handledMovementEdits?.contains(id) == true || bank.movements.contains { $0.id == id }
      case .goal:
        return bank.handledGoalRequests?.contains(id) == true
      case .rename:
        return bank.handledRenameRequests?.contains(id) == true
      case .allowance:
        return bank.handledAllowanceRequests?.contains(id) == true
      }
    }

    func apply(to bank: inout FamilyBank, isOwner: Bool) throws {
      guard bank.id == bankID,
        isOwner || bank.personalOwner == bankID || (bank.personalOwner == nil && contributionGrant != nil)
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
      case .contribution(let request):
        let movement = request.movement
        guard !isOwner, request.bankID == bank.id, request.isValid,
          bank.personalOwner == nil || movement.amount > 0
        else { throw FamilyBank.Failure.invalidAccess }
        guard bank.balance + movement.amount >= 0 else { throw FamilyBank.Failure.insufficientFunds }
        bank.movements.append(movement)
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
      case .correction(let original, let replacement, let replacementID, let concept, let date):
        guard isOwner else { throw FamilyBank.Failure.invalidAccess }
        try bank.correct(
          original, reversalID: id, replacement: replacement, replacementID: replacementID,
          concept: concept, date: date, recordedAt: createdAt ?? .distantPast)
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
      case .contribution(let request):
        try await catalog.submitContribution(request)
      case .goal(let change):
        _ = try await catalog.changeGoal(change, in: bank)
      case .rename(let name):
        _ = try await catalog.rename(id: id, bankID: bankID, name: name)
      case .allowance:
        try await catalog.saveAllowance(self)
      case .correction(let original, let replacement, let replacementID, let concept, let date):
        try await catalog.correctMovement(
          original, in: bankID, reversalID: id, replacement: replacement,
          replacementID: replacementID, concept: concept, date: date)
      }
    }
  }
#endif
