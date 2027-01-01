import Foundation
import XCTest
@testable import Alcancia

@MainActor
final class AdministratorPurchaseTests: XCTestCase {
  func testTrialDurationByEnvironment() {
    let start = Date(timeIntervalSince1970: 1_700_000_000)
    XCTAssertEqual(
      AdministratorPurchaseStore.trialEnd(purchased: start, isProduction: false)
        .timeIntervalSince(start), 3_600)
    XCTAssertEqual(
      AdministratorPurchaseStore.trialEnd(purchased: start, isProduction: true)
        .timeIntervalSince(start), 60 * 24 * 3_600)
  }
}
