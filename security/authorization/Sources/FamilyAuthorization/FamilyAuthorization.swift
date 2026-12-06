import Foundation

public enum FamilyAuthorization {
  public enum Role {
    case administrator
    case member
  }

  public enum FamilyStatus {
    case active
    case closing
    case archived
  }

  public struct Family {
    public let id: UUID
    public let status: FamilyStatus
    public let activeRoles: [UUID: Role]

    public init(id: UUID, status: FamilyStatus, activeRoles: [UUID: Role]) {
      self.id = id
      self.status = status
      self.activeRoles = activeRoles
    }
  }

  public struct PiggyBank {
    public enum Access {
      case personal(ownerID: UUID)
      case shared(viewerIDs: Set<UUID>)
    }

    public let familyID: UUID
    public let access: Access

    public init(familyID: UUID, access: Access) {
      self.familyID = familyID
      self.access = access
    }
  }

  public enum Action {
    case manageInvitations
    case archiveFamily
    case createPiggyBank
    case readBalanceAndHistory(PiggyBank)
    case readGoals(PiggyBank)
    case manageGoals(PiggyBank)
    case recordDeposit(PiggyBank)
    case recordExpense(PiggyBank)
    case recordCorrection(PiggyBank)
  }

  /// Call with an authenticated ID and current family and bank data resolved by the trusted
  /// service. Values supplied by a client must not be used to construct this context.
  public static func allows(_ action: Action, userID: UUID?, in family: Family) -> Bool {
    guard let userID, let role = family.activeRoles[userID] else { return false }

    switch action {
    case .manageInvitations, .archiveFamily, .createPiggyBank:
      return family.status == .active && role == .administrator
    case .readBalanceAndHistory(let bank):
      guard bank.familyID == family.id else { return false }
      if role == .administrator { return true }
      guard family.status == .active else { return false }
      switch bank.access {
      case .personal(let ownerID): return ownerID == userID
      case .shared(let viewerIDs): return viewerIDs.contains(userID)
      }
    case .readGoals(let bank), .manageGoals(let bank), .recordExpense(let bank):
      guard family.status == .active, bank.familyID == family.id else { return false }
      if role == .administrator { return true }
      guard case .personal(let ownerID) = bank.access else { return false }
      return ownerID == userID
    case .recordDeposit(let bank), .recordCorrection(let bank):
      return family.status == .active && bank.familyID == family.id && role == .administrator
    }
  }
}
