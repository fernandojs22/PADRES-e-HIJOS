import Foundation
import SwiftData
import XCTest
@testable import Alcancia

@MainActor
final class AlcanciaTests: XCTestCase {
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
