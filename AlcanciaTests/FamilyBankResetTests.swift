import Foundation
import XCTest
@testable import Alcancia

final class FamilyBankResetTests: XCTestCase {
  func testResetClearsLedgerButRetainsPersonalBankAndItsSettings() throws {
    let requestID = UUID()
    let allowance = FamilyBank.WeeklyAllowance(amount: 5000, weekday: 6)
    let bank = FamilyBank(
      id: "member", name: "Mi alcancía", currency: "DOP", personalOwner: "member",
      movements: [.init(id: UUID(), amount: 1000, concept: "Mesada")],
      goals: [.init(
        id: UUID(), name: "Bicicleta", target: 5000, reached: false, completed: false,
        completedByMember: false)],
      handledGoalRequests: [requestID], alias: "Mi ahorro", rejectedRequests: [requestID],
      weeklyAllowance: allowance)

    let empty = try XCTUnwrap(bank.emptied(for: 1))
    XCTAssertEqual(empty.id, bank.id)
    XCTAssertEqual(empty.personalOwner, bank.personalOwner)
    XCTAssertEqual(empty.name, bank.name)
    XCTAssertEqual(empty.displayName, bank.displayName)
    XCTAssertEqual(empty.currency, bank.currency)
    XCTAssertEqual(empty.weeklyAllowance, allowance)
    XCTAssertEqual(empty.balance, 0)
    XCTAssertTrue(empty.movements.isEmpty)
    XCTAssertNil(empty.goals)
    XCTAssertNil(empty.handledGoalRequests)
    XCTAssertNil(empty.rejectedRequests)
  }

  func testResetRejectsObsoleteWritesAndIsIdempotent() throws {
    let bank = FamilyBank(id: "admin", name: "Mi ahorro", currency: "DOP",
                          personalOwner: "admin", movements: [])
    XCTAssertTrue(bank.acceptsLedgerWrites(in: 0))
    let empty = try XCTUnwrap(bank.emptied(for: 2))
    XCTAssertFalse(empty.acceptsLedgerWrites(in: 1))
    XCTAssertTrue(empty.acceptsLedgerWrites(in: 2))
    XCTAssertNil(empty.emptied(for: 1))
    XCTAssertNil(empty.emptied(for: 2))
    XCTAssertEqual(empty.emptied(for: 3)?.resetGeneration, 3)

    let shared = FamilyBank(id: "viaje", name: "Viaje", currency: "DOP",
                            personalOwner: nil, movements: [])
    XCTAssertNil(shared.emptied(for: 2))
  }
}
