import Foundation
import XCTest
@testable import Alcancia

@MainActor
final class FamilyPreferenceSyncTests: XCTestCase {
  func testOfflineEditsSurviveReopeningAndKeepFamilyScopesSeparate() throws {
    let key = "test-preferences-\(UUID())"
    let otherKey = key + "-other-family"
    let file = URL.applicationSupportDirectory.appending(path: "Preferences-\(key).json")
    defer { try? FileManager.default.removeItem(at: file) }

    let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "2014-01-01T12:00:00Z"))
    let initial = FamilyPreferenceSync()
    try initial.saveProfile(at: key, gender: .feminine, birthDate: date)
    try initial.saveConcepts([], profileKey: key)

    let reopened = FamilyPreferenceSync()
    try reopened.saveProfile(at: key, gender: .masculine, birthDate: nil)
    let restored = try XCTUnwrap(FamilyPreferenceSync().profile(at: key, local: nil))
    XCTAssertEqual(restored.gender, .masculine)
    XCTAssertEqual(restored.birthDate, date)
    XCTAssertEqual(reopened.concepts(profileKey: key, storageKey: nil), [])
    XCTAssertNil(reopened.profile(at: otherKey, local: nil))
    XCTAssertEqual(reopened.concepts(profileKey: otherKey, storageKey: nil), DepositConcepts.defaults)
  }
}
