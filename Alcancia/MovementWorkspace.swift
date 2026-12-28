import Foundation
import Observation
import SwiftUI

struct MovementWorkspace {
  enum Kind: String {
    case deposit = "Depósito"
    case expense = "Gasto"
    case correction = "Corrección"
  }

  struct Entry: Equatable, Identifiable {
    let id: UUID
    let bank: ExamplePiggyBank
    let kind: Kind
    let minorUnits: Int
    let concept: String
    let date: Date
    let fromMember: Bool
    let reverses: UUID?
    var catalogBankID: String?
    var catalogBankName: String?
    var currency: String?
    var portrait: Data? = nil
    var localProfileAsset: String? = nil
    var bankSymbol: String? = nil
    var isPending = false

    var bankID: String { catalogBankID ?? bank.name }
    var bankName: String { catalogBankName ?? bank.name }
    var historyID: String { bankID + ":" + id.uuidString }
    var shared: Bool { bank == .vacaciones }

    var amount: String {
      let value = abs(minorUnits)
      let formatted = MovementWorkspace.amount(value, currency: currency)
      return (minorUnits < 0 ? "− " : "+ ") + formatted
    }
  }

  @Observable
  final class Snapshot {
    var entries: [Entry] = []
  }

  let snapshot: Snapshot
  let personalBankAvailable: Bool
  let save: @MainActor (UUID, String, Kind, String, String, Date) throws -> Void
  let correct: @MainActor (Entry, UInt?, String?, Date?) async throws -> Void
  let catalogHistory: @MainActor () -> [Entry]
  let catalogBanks: @MainActor () -> [BankOption]
  let administrator: Bool

  struct BankOption: Identifiable {
    let id: String
    let name: String
    let shared: Bool
    var balance: Int? = nil
    var currency: String? = nil
    var avatar = BankAvatar.unknown
    var tint = BankTint.mint
  }

  @MainActor
  var historyEntries: [Entry] {
    (entries + catalogHistory()).sorted { $0.date > $1.date }
  }

  @MainActor
  var historyBanks: [BankOption] {
    var options = catalogBanks()
    for entry in entries where !options.contains(where: { $0.id == entry.bankID }) {
      options.append(BankOption(id: entry.bankID, name: entry.bankName, shared: entry.shared))
    }
    if personalBankAvailable && !options.contains(where: { $0.id == ExamplePiggyBank.xavier.name }) {
      options.append(BankOption(id: ExamplePiggyBank.xavier.name, name: "Alcancía vinculada",
                                shared: false, balance: balance(for: .xavier),
                                avatar: administrator ? .unknown : .profile(defaultAsset: "Xavier")))
    }
    return options.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
  }

  @MainActor
  func bank(_ id: String) -> BankOption? { historyBanks.first { $0.id == id } }

  var entries: [Entry] { snapshot.entries }

  func entries(for bank: ExamplePiggyBank) -> [Entry] {
    entries.filter { $0.bank == bank }
  }

  func balance(for bank: ExamplePiggyBank) -> Int {
    entries(for: bank).reduce(0) { $0 + $1.minorUnits }
  }

  static func amount(_ minorUnits: Int, currency: String? = nil) -> String {
    let prefix = currency == "USD" ? "US$ " : "$ "
    let value = (Decimal(minorUnits) / 100).formatted(
      .number.locale(AppLanguage.currentLocale).precision(.fractionLength(0...2)))
    return prefix + value
  }
}

private struct MovementWorkspaceKey: EnvironmentKey {
  static let defaultValue: MovementWorkspace? = nil
}

extension EnvironmentValues {
  var movementWorkspace: MovementWorkspace? {
    get { self[MovementWorkspaceKey.self] }
    set { self[MovementWorkspaceKey.self] = newValue }
  }
}

struct MovementBankDestination: Identifiable {
  let id: String
  let name: String
  var weeklyAllowance: FamilyBank.WeeklyAllowance? = nil
  var balance: Int? = nil
  var currency: String? = nil
  var avatar = BankAvatar.unknown
  var tint = BankTint.mint
  let save: (UUID, String, String, Date) async throws -> Void
}
