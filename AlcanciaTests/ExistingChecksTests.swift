import XCTest

@MainActor
final class ExistingChecksTests: XCTestCase {
  func testFamilySessionSelection() throws {
    try FamilySessionSelectionChecks.main()
  }

  func testMemberExitPIN() throws {
    try MemberExitPINChecks.main()
  }

  func testFamilyBankProfileAndCache() throws {
    try FamilyBankProfileChecks.main()
  }

  func testFamilyBankPortrait() throws {
    try FamilyBankPortraitChecks.main()
  }

  func testLedgerGoalsAndSynchronizationReplicas() throws {
    try LocalLedgerVerification.main()
  }
}
