import Foundation
import XCTest
@testable import Alcancia

final class FamilyQuickAmountsTests: XCTestCase {
  func testSavedCatalogPreservesOrderAndEmptyLists() throws {
    let amounts = FamilyQuickAmounts(deposits: [40, 15], expenses: [], goals: [250, 500])
    let snapshot = FamilyQuickAmounts.Snapshot(revision: 3, amounts: amounts)
    let restored = try JSONDecoder().decode(
      FamilyQuickAmounts.Snapshot.self, from: JSONEncoder().encode(snapshot))
    XCTAssertEqual(restored, snapshot)
    XCTAssertEqual(restored.amounts[.deposit], [40, 15])
    XCTAssertEqual(restored.amounts[.expense], [])
    XCTAssertTrue(restored.amounts.isValid)
  }

  func testRejectsAmountsOutsideFormLimitsAndDuplicatesWithinEachList() {
    for invalid in [[9, 9], [0], [-1], [FamilyQuickAmounts.maximumAmount + 1], [1, 2, 3, 4, 5]] {
      let amounts = FamilyQuickAmounts(deposits: [], expenses: [], goals: invalid)
      XCTAssertFalse(amounts.isValid, "Accepted invalid suggestions: \(invalid)")
    }
    XCTAssertTrue(FamilyQuickAmounts(deposits: [20], expenses: [20], goals: []).isValid)
  }
}
