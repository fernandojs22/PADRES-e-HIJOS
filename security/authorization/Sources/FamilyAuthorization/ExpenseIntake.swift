import Foundation

/// Evaluates a member's expense before the administrator commits a ledger entry.
public enum ExpenseIntake {
  public struct Request {
    public let id: UUID
    public let bankID: UUID
    public let amountInMinorUnits: Int

    public init(id: UUID, bankID: UUID, amountInMinorUnits: Int) {
      self.id = id
      self.bankID = bankID
      self.amountInMinorUnits = amountInMinorUnits
    }
  }

  /// Resolve these values in the administrator's trusted storage and CloudKit metadata.
  /// The request must not be used to supply its own identity or permissions.
  public struct VerifiedContext {
    public let family: FamilyAuthorization.Family
    public let inboxMemberID: UUID
    public let creatorID: UUID?
    public let lastEditorID: UUID?
    public let bankID: UUID
    public let bank: FamilyAuthorization.PiggyBank
    public let maximumAmountInMinorUnits: Int

    public init(
      family: FamilyAuthorization.Family,
      inboxMemberID: UUID,
      creatorID: UUID?,
      lastEditorID: UUID?,
      bankID: UUID,
      bank: FamilyAuthorization.PiggyBank,
      maximumAmountInMinorUnits: Int
    ) {
      self.family = family
      self.inboxMemberID = inboxMemberID
      self.creatorID = creatorID
      self.lastEditorID = lastEditorID
      self.bankID = bankID
      self.bank = bank
      self.maximumAmountInMinorUnits = maximumAmountInMinorUnits
    }
  }

  public struct RequestKey: Hashable {
    public let familyID: UUID
    public let memberID: UUID
    public let requestID: UUID
  }

  public struct Entry: Equatable {
    public let key: RequestKey
    public let bankID: UUID
    public let amountInMinorUnits: Int

    public init(key: RequestKey, bankID: UUID, amountInMinorUnits: Int) {
      self.key = key
      self.bankID = bankID
      self.amountInMinorUnits = amountInMinorUnits
    }
  }

  public static func key(for request: Request, context: VerifiedContext) -> RequestKey {
    RequestKey(familyID: context.family.id, memberID: context.inboxMemberID, requestID: request.id)
  }

  public enum Decision: Equatable {
    case append(Entry)
    case alreadyRecorded(Entry)
    case accessDenied
    case invalidAmount
    case requestConflict
  }

  /// Read the existing entry using key(for:context:) and append atomically with authorization.
  /// An append decision is not a confirmation of persistence.
  public static func evaluate(
    _ request: Request, context: VerifiedContext, existingEntry: Entry?
  ) -> Decision {
    let memberID = context.inboxMemberID
    guard context.creatorID == memberID, context.lastEditorID == memberID,
      context.family.activeRoles[memberID] == .member, request.bankID == context.bankID,
      FamilyAuthorization.allows(.recordExpense(context.bank), userID: memberID, in: context.family)
    else { return .accessDenied }

    let proposedEntry = Entry(
      key: key(for: request, context: context), bankID: context.bankID,
      amountInMinorUnits: request.amountInMinorUnits)
    if let existingEntry {
      return existingEntry == proposedEntry ? .alreadyRecorded(existingEntry) : .requestConflict
    }
    guard request.amountInMinorUnits > 0,
      request.amountInMinorUnits <= context.maximumAmountInMinorUnits
    else { return .invalidAmount }
    return .append(proposedEntry)
  }
}
