import FamilyAuthorization
import Foundation
import XCTest

final class FamilyAuthorizationTests: XCTestCase {
  private typealias Policy = FamilyAuthorization

  private let familyID = UUID()
  private let administrator = UUID()
  private let member = UUID()
  private let otherMember = UUID()
  private let outsider = UUID()

  private var family: Policy.Family {
    Policy.Family(
      id: familyID, status: .active,
      activeRoles: [administrator: .administrator, member: .member, otherMember: .member])
  }

  private var personalBank: Policy.PiggyBank {
    Policy.PiggyBank(familyID: familyID, access: .personal(ownerID: member))
  }

  private var sharedBank: Policy.PiggyBank {
    Policy.PiggyBank(familyID: familyID, access: .shared(viewerIDs: [member, outsider]))
  }

  func testAdministratorCanManageActiveFamilyAndAuthorizedBanks() {
    let actions: [Policy.Action] = [
      .archiveFamily, .manageInvitations, .createPiggyBank, .readBalanceAndHistory(personalBank),
      .recordDeposit(personalBank), .recordExpense(sharedBank), .readGoals(sharedBank),
      .manageGoals(personalBank), .recordCorrection(sharedBank),
    ]
    for action in actions {
      XCTAssertTrue(Policy.allows(action, userID: administrator, in: family))
      XCTAssertFalse(Policy.allows(action, userID: nil, in: family))
    }
  }

  func testMemberCanReadAndManageGoalsAndExpensesForOwnBank() {
    let actions: [Policy.Action] = [
      .readBalanceAndHistory(personalBank), .readGoals(personalBank), .manageGoals(personalBank),
      .recordExpense(personalBank),
    ]
    for action in actions {
      XCTAssertTrue(Policy.allows(action, userID: member, in: family))
      XCTAssertFalse(Policy.allows(action, userID: otherMember, in: family))
    }
  }

  func testMemberCannotUseAdministratorOperationsEvenOnOwnBank() {
    let actions: [Policy.Action] = [
      .archiveFamily, .manageInvitations, .createPiggyBank, .recordDeposit(personalBank),
      .recordCorrection(personalBank),
    ]
    for action in actions {
      XCTAssertFalse(Policy.allows(action, userID: member, in: family))
    }
  }

  func testSharedBankLimitsMemberToBalanceAndHistory() {
    XCTAssertTrue(Policy.allows(.readBalanceAndHistory(sharedBank), userID: member, in: family))
    XCTAssertFalse(
      Policy.allows(.readBalanceAndHistory(sharedBank), userID: otherMember, in: family))
    let actions: [Policy.Action] = [
      .readGoals(sharedBank), .manageGoals(sharedBank), .recordDeposit(sharedBank),
      .recordExpense(sharedBank), .recordCorrection(sharedBank),
    ]
    for action in actions {
      XCTAssertFalse(Policy.allows(action, userID: member, in: family))
    }
  }

  func testBankFromAnotherFamilyRemainsOutsideAdministratorScope() {
    let foreignBank = Policy.PiggyBank(
      familyID: UUID(), access: .shared(viewerIDs: [administrator]))
    let actions: [Policy.Action] = [
      .readBalanceAndHistory(foreignBank), .readGoals(foreignBank), .manageGoals(foreignBank),
      .recordDeposit(foreignBank), .recordExpense(foreignBank), .recordCorrection(foreignBank),
    ]
    for action in actions {
      XCTAssertFalse(Policy.allows(action, userID: administrator, in: family))
    }
  }

  func testMissingOrRevokedMembershipOverridesResourceAccess() {
    let afterRevocation = Policy.Family(
      id: familyID, status: .active, activeRoles: [administrator: .administrator])
    XCTAssertFalse(Policy.allows(.readBalanceAndHistory(sharedBank), userID: outsider, in: family))
    XCTAssertFalse(
      Policy.allows(.readBalanceAndHistory(sharedBank), userID: member, in: afterRevocation))
    XCTAssertFalse(
      Policy.allows(.recordExpense(personalBank), userID: member, in: afterRevocation))
  }

  func testArchivedFamilyKeepsHistoryAvailableToAdministratorOnly() {
    let archived = Policy.Family(id: familyID, status: .archived, activeRoles: family.activeRoles)
    XCTAssertTrue(
      Policy.allows(.readBalanceAndHistory(personalBank), userID: administrator, in: archived))
    XCTAssertFalse(
      Policy.allows(.readBalanceAndHistory(personalBank), userID: member, in: archived))
    XCTAssertFalse(Policy.allows(.readBalanceAndHistory(sharedBank), userID: member, in: archived))
    let actions: [Policy.Action] = [
      .archiveFamily, .manageInvitations, .createPiggyBank, .readGoals(personalBank),
      .manageGoals(sharedBank), .recordDeposit(personalBank), .recordExpense(sharedBank),
      .recordCorrection(personalBank),
    ]
    for action in actions {
      XCTAssertFalse(Policy.allows(action, userID: administrator, in: archived))
    }
  }
}
