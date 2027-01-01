import Foundation
import XCTest
@testable import Alcancia

@MainActor
final class FamilyPreferenceSyncTests: XCTestCase {
  func testOwnerIdentitySurvivesOfflineAndDoesNotEraseYear() throws {
    let key = "test-owner-\(UUID())"
    let file = URL.applicationSupportDirectory.appending(path: "Preferences-\(key).identity.json")
    let profileFile = URL.applicationSupportDirectory.appending(path: "Preferences-\(key).json")
    defer { try? FileManager.default.removeItem(at: file); try? FileManager.default.removeItem(at: profileFile) }
    let date = try XCTUnwrap(ISO8601DateFormatter().date(from: "1984-01-01T12:00:00Z"))
    try FamilyPreferenceSync().saveProfile(at: key, gender: .masculine, birthDate: date)
    try FamilyPreferenceSync().saveGreeting("Papá", at: key)
    try FamilyPreferenceSync().savePortrait(Data([1, 2, 3]), animal: "AnimalAdminHombre1", at: key)
    let values = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: file)) as? [String: Any])
    let greeting = try XCTUnwrap(values["greeting"] as? [String: Any])
    let portraitEdit = try XCTUnwrap(values["portrait"] as? [String: Any])
    let portrait = try XCTUnwrap(portraitEdit["value"] as? [String: Any])
    XCTAssertEqual(greeting["value"] as? String, "Papá")
    XCTAssertEqual(portrait["animal"] as? String, "AnimalAdminHombre1")
    XCTAssertEqual(portrait["data"] as? String, Data([1, 2, 3]).base64EncodedString())
    XCTAssertEqual(FamilyPreferenceSync().profile(at: key, local: nil)?.birthDate, date)
  }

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
