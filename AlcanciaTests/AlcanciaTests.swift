import Foundation
import SwiftData
import SwiftUI
import XCTest
import UIKit
@testable import Alcancia

@MainActor
final class AlcanciaTests: XCTestCase {
  func testNativeGoalCelebrationRendersWithExistingChest() throws {
    XCTAssertNotNil(UIImage(named: "WelcomeChestTransparent"))
    XCTAssertNotNil(Bundle.main.url(forResource: "celebracion-meta", withExtension: "m4a"))
    XCTAssertNil(Bundle.main.url(forResource: "celebracion-meta", withExtension: "mp4"))
    XCTAssertEqual(
      AppLanguage.text("¡Meta\ncompletada!", locale: Locale(identifier: "en_US")),
      "Goal\ncomplete!")
    let renderer = ImageRenderer(content: GoalCelebrationView())
    renderer.proposedSize = ProposedViewSize(width: 390, height: 844)
    let image = try XCTUnwrap(renderer.uiImage)
    let attachment = XCTAttachment(image: image)
    attachment.name = "Celebración nativa SwiftUI"
    attachment.lifetime = .keepAlways
    add(attachment)
  }

  func testLanguageSelectionAndEnglishTranslations() {
    XCTAssertEqual(AppLanguage.locale(for: "en").identifier, "en_US")
    XCTAssertEqual(AppLanguage.locale(for: "es").identifier, "es_DO")
    XCTAssertEqual(
      AppLanguage.locale(for: AppLanguage.system).identifier,
      Locale(identifier: Locale.preferredLanguages.first ?? "es").identifier)
    XCTAssertEqual(AppLanguage.text("Poner dinero", locale: Locale(identifier: "en_US")), "Add money")
    XCTAssertEqual(AppLanguage.text("Poner dinero", locale: Locale(identifier: "es_DO")), "Poner dinero")
    XCTAssertEqual(AppLanguage.text("English", locale: Locale(identifier: "en_US")), "English")
    XCTAssertEqual(AppLanguage.text("English", locale: Locale(identifier: "es_DO")), "Inglés")
    let template = AppLanguage.text(
      "Se registró un depósito en «%@».", locale: Locale(identifier: "en_US"))
    XCTAssertEqual(String(format: template, "Viaje"), "A deposit was recorded in “Viaje”.")
  }

  func testEnglishProfileLabelsAndDynamicMessages() {
    let locale = Locale(identifier: "en_US")
    let labels = [
      "Mi perfil": "My profile", "Idioma": "Language", "Por defecto": "Default",
      "Administrador": "Administrator", "Miembro": "Member", "Poner dinero": "Add money",
      "Anotar un gasto": "Record spending", "Metas": "Goals", "Guardar cambios": "Save changes",
    ]
    for (key, expected) in labels {
      XCTAssertEqual(AppLanguage.text(key, locale: locale), expected, key)
    }
    let template = AppLanguage.text(
      "Alcancía: %@\nMonto: $ %@\nDescripción: %@\nFecha: %@\n\n", locale: locale)
    let result = String(format: template, "100% Xavier", "25", "Libro", "Dec 26, 2026")
    XCTAssertEqual(
      result,
      "Piggy bank: 100% Xavier\nAmount: $ 25\nDescription: Libro\nDate: Dec 26, 2026\n\n")
    let goal = AppLanguage.text("Se registrará un gasto de %@ por «%@».", locale: locale)
    XCTAssertEqual(String(format: goal, "$ 25", "Bicicleta"),
                   "Spending of $ 25 will be recorded for “Bicicleta”.")
    let count = AppLanguage.text("Fotos de miembros recibidas: %lld.", locale: locale)
    XCTAssertEqual(String(format: count, 3), "Member photos received: 3.")
  }

  func testLanguageResetsOnlyAfterSuccessfulFamilyClosure() {
    let suiteName = "cofre.tests.language.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suiteName)!
    defer { defaults.removePersistentDomain(forName: suiteName) }
    defaults.set("en", forKey: AppLanguage.preferenceKey)
    AppLanguage.resetAfterClosingFamily(succeeded: false, defaults: defaults)
    XCTAssertEqual(defaults.string(forKey: AppLanguage.preferenceKey), "en")
    AppLanguage.resetAfterClosingFamily(succeeded: true, defaults: defaults)
    XCTAssertNil(defaults.string(forKey: AppLanguage.preferenceKey))
  }

  func testBirthYearDefaultsToJanuaryFirstOfCurrentYear() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let components = calendar.dateComponents([.year, .month, .day], from: BirthYearField.currentYearDate)
    XCTAssertEqual(components.year, Calendar.current.component(.year, from: .now))
    XCTAssertEqual(components.month, 1)
    XCTAssertEqual(components.day, 1)
  }

  func testInvitationCardDependsOnMembershipNotRefresh() {
    XCTAssertTrue(FamilyBankHomeCards.shouldShowInvitation(
      isOwner: true, hasMembers: false, hasOwnerBank: true))
    XCTAssertFalse(FamilyBankHomeCards.shouldShowInvitation(
      isOwner: true, hasMembers: true, hasOwnerBank: true))
    XCTAssertFalse(FamilyBankHomeCards.shouldShowInvitation(
      isOwner: false, hasMembers: false, hasOwnerBank: true))
    XCTAssertFalse(FamilyBankHomeCards.shouldShowInvitation(
      isOwner: true, hasMembers: false, hasOwnerBank: false))
  }

  func testBothProfilesRenderInSpanishAndEnglish() {
    for locale in ["es_DO", "en_US"] {
      for role in [AppRole.administrator, .member] {
        let content = ProfileExampleView(
          role: role, familyManagement: { AnyView(EmptyView()) }, onExit: {}
        )
        .environment(\.locale, Locale(identifier: locale))
        let renderer = ImageRenderer(content: content)
        renderer.proposedSize = ProposedViewSize(width: 390, height: 844)
        XCTAssertNotNil(renderer.uiImage)
      }
    }
  }

  func testMovementDestinationRequiresSelectionWhenThereAreMultipleBanks() {
    let ids = ["parent", "child"]
    XCTAssertEqual(MovementDestinationSelection.initialID(ids: ids, fallback: "demo"), "")
    XCTAssertFalse(MovementDestinationSelection.isValid("", ids: ids))
    XCTAssertTrue(MovementDestinationSelection.isValid("child", ids: ids))
    XCTAssertFalse(MovementDestinationSelection.isValid("removed", ids: ids))
  }

  func testEmptyLegacyBankIsHiddenOnlyWhenOwnerBankIsAlone() {
    XCTAssertFalse(MovementDestinationSelection.includesLegacyBank(
      isReady: true, hasOnlyOwnerBank: true, hasLegacyActivity: false))
    XCTAssertTrue(MovementDestinationSelection.includesLegacyBank(
      isReady: true, hasOnlyOwnerBank: true, hasLegacyActivity: true))
    XCTAssertTrue(MovementDestinationSelection.includesLegacyBank(
      isReady: true, hasOnlyOwnerBank: false, hasLegacyActivity: false))
    XCTAssertFalse(MovementDestinationSelection.includesLegacyBank(
      isReady: false, hasOnlyOwnerBank: false, hasLegacyActivity: true))
  }

  func testMovementDestinationSelectsTheOnlyBank() {
    XCTAssertEqual(MovementDestinationSelection.initialID(ids: ["parent"], fallback: "demo"), "parent")
    XCTAssertEqual(MovementDestinationSelection.initialID(ids: [], fallback: "demo"), "demo")
  }

  func testAnimalAvatarsExistForAllRolesAndGenders() {
    for owner in [false, true] {
      for gender in [FamilyOnboardingProfile.Gender.masculine, .feminine] {
        let names = gender.avatars(isOwner: owner)
        XCTAssertEqual(names.count, 6)
        for name in names { XCTAssertNotNil(UIImage(named: name), name) }
      }
    }
  }

  func testLegacyProfileWithoutPhotoStillDecodes() throws {
    let profile = FamilyOnboardingProfile(
      nickname: "Alex", gender: .unspecified, birthDate: nil, avatar: "👤")
    let encoded = try JSONEncoder().encode(profile)
    var object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    object.removeValue(forKey: "avatarPhoto")
    let legacy = try JSONSerialization.data(withJSONObject: object)
    let restored = try JSONDecoder().decode(FamilyOnboardingProfile.self, from: legacy)
    XCTAssertEqual(restored.nickname, "Alex")
    XCTAssertNil(restored.avatarPhoto)
  }

  func testSuggestedDateUsesRemainingBalance() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let start = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1))!
    let result = SavingsGoalDraft.suggestedDate(
      target: 30_000, balance: 15_000, weekly: 4_000, now: start, calendar: calendar)
    XCTAssertEqual(result, calendar.date(byAdding: .weekOfYear, value: 4, to: start))
  }

  func testDepositAndExpenseAreIdempotentAndRejectOverspending() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: LocalMovementLedger.familySchema, configurations: configuration)
    let context = container.mainContext
    let ledger = LocalMovementLedger(context: context)
    let deposit = UUID()
    let expense = UUID()
    for _ in 0..<2 {
      try ledger.record(id: deposit, bank: .personal, kind: .deposit,
                        unsignedMinorUnits: 10_000, concept: "Mesada", role: .administrator)
      try ledger.record(id: expense, bank: .personal, kind: .expense,
                        unsignedMinorUnits: 3_000, concept: "Compra", role: .member)
    }
    XCTAssertThrowsError(try ledger.record(
      id: UUID(), bank: .personal, kind: .expense, unsignedMinorUnits: 7_001,
      concept: "Compra", role: .member))
    let entries = try context.fetch(FetchDescriptor<LocalMovement>())
    XCTAssertEqual(entries.count, 2)
    XCTAssertEqual(LocalMovementLedger.balance(entries, in: .personal), 7_000)
  }

  func testAmountValidationRejectsInvalidAndOutOfRangeValues() {
    XCTAssertEqual(LocalMovementLedger.minorUnits(from: "1"), 100)
    XCTAssertEqual(LocalMovementLedger.minorUnits(from: "1000000"), 100_000_000)
    for invalid in ["0", "-1", "1000001", "1.5", "abc", ""] {
      XCTAssertNil(LocalMovementLedger.minorUnits(from: invalid))
    }
  }

  func testMemberCannotDepositOrSpendFromOtherBanks() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: LocalMovementLedger.familySchema, configurations: configuration)
    let context = container.mainContext
    let ledger = LocalMovementLedger(context: context)

    for (bank, kind) in [(LocalPiggyBank.personal, LocalMovementKind.deposit),
                         (.shared, .expense), (.secondary, .expense)] {
      XCTAssertThrowsError(try ledger.record(
        id: UUID(), bank: bank, kind: kind, unsignedMinorUnits: 100,
        concept: "Prueba", role: .member)) { error in
          guard case LocalMovementLedger.Failure.notAllowed = error else {
            return XCTFail("Se esperaba un rechazo por permisos.")
          }
        }
    }
    XCTAssertTrue(try context.fetch(FetchDescriptor<LocalMovement>()).isEmpty)
  }

  func testGoalDateWhenBalanceAlreadyReachesTargetAndWithoutAllowance() {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
    let start = calendar.date(from: DateComponents(year: 2027, month: 1, day: 1))!
    XCTAssertEqual(SavingsGoalDraft.suggestedDate(
      target: 10_000, balance: 12_000, weekly: 1_000, now: start, calendar: calendar), start)
    XCTAssertNil(SavingsGoalDraft.suggestedDate(
      target: 10_000, balance: 0, weekly: 0, now: start, calendar: calendar))
  }

  func testPerformanceCalculatingBalance() throws {
    let configuration = ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    let container = try ModelContainer(for: LocalMovementLedger.familySchema, configurations: configuration)
    let context = container.mainContext
    let ledger = LocalMovementLedger(context: context)
    for index in 0..<1_000 {
      try ledger.record(id: UUID(), bank: .personal, kind: .deposit,
                        unsignedMinorUnits: 100, concept: "Depósito \(index)", role: .administrator)
    }
    let entries = try context.fetch(FetchDescriptor<LocalMovement>())
    measure {
      XCTAssertEqual(LocalMovementLedger.balance(entries, in: .personal), 100_000)
    }
  }
}
