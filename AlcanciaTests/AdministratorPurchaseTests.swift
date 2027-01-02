import CloudKit
import Foundation
import StoreKit
import XCTest
@testable import Alcancia

@MainActor
final class AdministratorPurchaseTests: XCTestCase {
  func testRefundOnlyForActiveVerifiedSandboxTransactions() {
    func canRefund(
      _ environment: AppStore.Environment, verified: Bool = true, revoked: Date? = nil
    ) -> Bool {
      AdministratorPurchaseDiagnostic.canRequestRefund(
        environment: environment, isVerified: verified, revocationDate: revoked)
    }
    XCTAssertTrue(canRefund(.sandbox))
    XCTAssertFalse(canRefund(.production))
    XCTAssertFalse(canRefund(.xcode))
    XCTAssertFalse(canRefund(.sandbox, verified: false))
    XCTAssertFalse(canRefund(.sandbox, revoked: Date(timeIntervalSince1970: 1_700_000_000)))
  }

  func testRestoreResultKeepsErrorAndReportsMissingPurchase() {
    XCTAssertEqual(
      AdministratorPurchaseStore.restoreResult(syncError: "Sin conexión", hasAccess: false),
      "Sin conexión")
    XCTAssertEqual(
      AdministratorPurchaseStore.restoreResult(syncError: "Sin conexión", hasAccess: true),
      "Sin conexión")
    XCTAssertEqual(
      AdministratorPurchaseStore.restoreResult(syncError: nil, hasAccess: false),
      "No encontramos una compra para restaurar.")
    XCTAssertNil(AdministratorPurchaseStore.restoreResult(syncError: nil, hasAccess: true))
    XCTAssertEqual(
      AppLanguage.text(
        "No encontramos una compra para restaurar.", locale: Locale(identifier: "en_US")),
      "We couldn’t find a purchase to restore.")
  }

  func testOnlyOneConfirmedOwnFamilyOpensAutomatically() {
    func family(_ zone: String, owner: Bool) -> FamilySharingStore.Membership {
      .init(id: CKRecordZone.ID(zoneName: zone), familyID: UUID(), isOwner: owner)
    }
    let own = family("propia", owner: true)
    let invited = family("invitada", owner: false)
    let other = family("otra", owner: true)
    func opened(
      _ families: [FamilySharingStore.Membership], confirmed: Bool = true
    ) -> FamilySharingStore.Membership? {
      FamilyAccessView.automaticFamily(in: families, isConfirmed: confirmed)
    }
    XCTAssertEqual(opened([invited, own]), own)
    XCTAssertNil(opened([own], confirmed: false))
    XCTAssertNil(opened([invited]))
    XCTAssertNil(opened([own, other]))
    XCTAssertNil(opened([]))
  }

  func testTrialLastsSixtyDaysFromTheOriginalPurchase() {
    let start = Date(timeIntervalSince1970: 1_700_000_000)
    let end = AdministratorPurchaseStore.trialEnd(purchased: start)
    XCTAssertEqual(end.timeIntervalSince(start), 60 * 24 * 3_600)
    func hasAccess(after seconds: TimeInterval) -> Bool {
      AdministratorPurchaseStore.hasAccess(
        .trial(until: end), now: start.addingTimeInterval(seconds))
    }
    XCTAssertTrue(hasAccess(after: 3_601), "Ya no vence en una hora")
    XCTAssertTrue(hasAccess(after: 59 * 24 * 3_600))
    XCTAssertTrue(hasAccess(after: 60 * 24 * 3_600 - 1))
    XCTAssertFalse(hasAccess(after: 60 * 24 * 3_600))
    XCTAssertFalse(hasAccess(after: 61 * 24 * 3_600))
  }

  func testAccessExpiresAtTrialDeadlineAndPurchaseRestoresIt() {
    let deadline = Date(timeIntervalSince1970: 1_700_000_000)
    XCTAssertTrue(AdministratorPurchaseStore.hasAccess(.trial(until: deadline), now: deadline.addingTimeInterval(-1)))
    XCTAssertFalse(AdministratorPurchaseStore.hasAccess(.trial(until: deadline), now: deadline))
    XCTAssertFalse(AdministratorPurchaseStore.hasAccess(.expired, now: deadline))
    XCTAssertFalse(AdministratorPurchaseStore.hasAccess(.unavailable, now: deadline))
    XCTAssertTrue(AdministratorPurchaseStore.hasAccess(.purchased, now: deadline))
  }
}
