import FamilyAuthorization
import Foundation
import XCTest

final class ExpenseIntakeTests: XCTestCase {
  private let familyID = UUID()
  private let bankID = UUID()
  private let memberID = UUID()
  private let requestID = UUID()

  func testValidRequestProducesCandidateForOwnBank() throws {
    let context = context()
    let entry = try proposedEntry(in: context)
    XCTAssertEqual(entry.key, ExpenseIntake.key(for: request(), context: context))
    XCTAssertEqual(entry.key.memberID, memberID)
    XCTAssertEqual(entry.bankID, bankID)
    XCTAssertEqual(entry.amountInMinorUnits, 150)
  }

  func testIdenticalRetryAndChangedAmountHaveDifferentResults() throws {
    let context = context()
    let entry = try proposedEntry(in: context)
    XCTAssertEqual(
      ExpenseIntake.evaluate(request(), context: context, existingEntry: entry),
      .alreadyRecorded(entry))
    XCTAssertEqual(
      ExpenseIntake.evaluate(request(amount: 175), context: context, existingEntry: entry),
      .requestConflict)
  }

  func testRevocationAndClosingApplyEvenToRetries() throws {
    let entry = try proposedEntry(in: context())
    for context in [context(role: nil), context(status: .closing), context(status: .archived)] {
      XCTAssertEqual(
        ExpenseIntake.evaluate(request(), context: context, existingEntry: entry), .accessDenied)
    }
  }

  func testMissingOrDifferentAuthorAndEditorAreDenied() {
    for context in [
      context(metadata: (nil, memberID)), context(metadata: (memberID, nil)),
      context(metadata: (UUID(), memberID)), context(metadata: (memberID, UUID())),
    ] {
      XCTAssertEqual(
        ExpenseIntake.evaluate(request(), context: context, existingEntry: nil), .accessDenied)
    }
  }

  func testOtherBankAndSharedBankAreDenied() {
    XCTAssertEqual(
      ExpenseIntake.evaluate(request(bank: UUID()), context: context(), existingEntry: nil),
      .accessDenied)
    for bank in [
      FamilyAuthorization.PiggyBank(familyID: familyID, access: .shared(viewerIDs: [memberID])),
      FamilyAuthorization.PiggyBank(familyID: familyID, access: .personal(ownerID: UUID())),
      FamilyAuthorization.PiggyBank(familyID: UUID(), access: .personal(ownerID: memberID)),
    ] {
      XCTAssertEqual(
        ExpenseIntake.evaluate(request(), context: context(bank: bank), existingEntry: nil),
        .accessDenied)
    }
  }

  func testNonPositiveAndExcessiveAmountsAreDenied() {
    for amount in [0, -1, 1_001, Int.max] {
      XCTAssertEqual(
        ExpenseIntake.evaluate(request(amount: amount), context: context(), existingEntry: nil),
        .invalidAmount)
    }
  }

  private func context(
    metadata: (UUID?, UUID?)? = nil,
    role: FamilyAuthorization.Role? = .member,
    status: FamilyAuthorization.FamilyStatus = .active,
    bank: FamilyAuthorization.PiggyBank? = nil
  ) -> ExpenseIntake.VerifiedContext {
    let family = FamilyAuthorization.Family(
      id: familyID, status: status, activeRoles: role.map { [memberID: $0] } ?? [:])
    let (creatorID, lastEditorID) = metadata ?? (memberID, memberID)
    return ExpenseIntake.VerifiedContext(
      family: family, inboxMemberID: memberID, creatorID: creatorID,
      lastEditorID: lastEditorID, bankID: bankID,
      bank: bank ?? .init(familyID: familyID, access: .personal(ownerID: memberID)),
      maximumAmountInMinorUnits: 1_000)
  }

  private func request(bank: UUID? = nil, amount: Int = 150) -> ExpenseIntake.Request {
    ExpenseIntake.Request(id: requestID, bankID: bank ?? bankID, amountInMinorUnits: amount)
  }

  private func proposedEntry(in context: ExpenseIntake.VerifiedContext) throws
    -> ExpenseIntake.Entry
  {
    let decision = ExpenseIntake.evaluate(request(), context: context, existingEntry: nil)
    let entry: ExpenseIntake.Entry? =
      if case .append(let value) = decision {
        value
      } else {
        nil
      }
    return try XCTUnwrap(entry)
  }
}
