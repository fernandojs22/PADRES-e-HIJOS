import Foundation
import XCTest
@testable import Alcancia

@MainActor
final class NotificationAndContributionTests: XCTestCase {
  func testNotificationPreferencesAreIndependentAndPersist() throws {
    var preferences = FamilyNotificationPreferences()
    XCTAssertTrue(preferences.allows(.memberExpense))
    XCTAssertTrue(preferences.allows(.depositReceived))
    preferences.set(false, for: .memberExpense)
    let restored = try JSONDecoder().decode(
      FamilyNotificationPreferences.self, from: JSONEncoder().encode(preferences))
    XCTAssertFalse(restored.allows(.memberExpense))
    XCTAssertTrue(restored.allows(.depositReceived))
    preferences.set(true, for: .memberExpense)
    XCTAssertTrue(preferences.allows(.memberExpense))
  }

  func testDisabledNotificationIsRecordedOnceWithoutRequestingPermission() async {
    let id = UUID().uuidString
    let key = "scheduledFamilyNotification.memberExpense.\(id)"
    defer { UserDefaults.standard.removeObject(forKey: key) }
    let center = FamilySystemNotifications.shared
    let first = await center.schedule(.memberExpense, id: id, reportExisting: false,
                                      isEnabled: { false })
    let retry = await center.schedule(.memberExpense, id: id, reportExisting: false,
                                      isEnabled: { false })
    XCTAssertFalse(first)
    XCTAssertFalse(retry)
    XCTAssertTrue(UserDefaults.standard.bool(forKey: key))
  }

  func testInactiveFamilyDoesNotRecordNotification() async {
    let id = UUID().uuidString
    let key = "scheduledFamilyNotification.depositReceived.\(id)"
    defer { UserDefaults.standard.removeObject(forKey: key) }
    let sent = await FamilySystemNotifications.shared.schedule(
      .depositReceived, id: id, isEnabled: { true }, canDeliver: { false })
    XCTAssertFalse(sent)
    XCTAssertFalse(UserDefaults.standard.bool(forKey: key))
  }

  func testCotitularContributionValidatesMovementBeforeCloudKit() {
    func valid(_ amount: Int, _ concept: String) -> Bool {
      let movement = FamilyBank.Movement(id: UUID(), amount: amount, concept: concept)
      return FamilyBankCatalog.Contribution(
        bankID: "shared", grant: "test-grant", generation: 1, movement: movement).isValid
    }
    XCTAssertTrue(valid(100, "Depósito"))
    XCTAssertTrue(valid(-100, "Gasto"))
    XCTAssertFalse(valid(0, "Gasto"))
    XCTAssertFalse(valid(100_000_001, "Depósito"))
    XCTAssertFalse(valid(100, "  "))
    XCTAssertFalse(valid(100, String(repeating: "a", count: 121)))
  }
}
