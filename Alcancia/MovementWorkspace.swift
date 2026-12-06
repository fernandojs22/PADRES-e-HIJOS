import Foundation
import Observation
import SwiftUI

struct MovementWorkspace {
  enum Kind: String {
    case deposit = "Depósito"
    case expense = "Gasto"
    case correction = "Corrección"
  }

  struct Entry: Identifiable {
    let id: UUID
    let bank: ExamplePiggyBank
    let kind: Kind
    let minorUnits: Int
    let concept: String
    let date: Date
    let fromMember: Bool
    let reverses: UUID?

    var amount: String {
      (minorUnits < 0 ? "− " : "+ ") + MovementWorkspace.amount(abs(minorUnits))
    }
  }

  @Observable
  final class Snapshot {
    var entries: [Entry] = []
  }

  let snapshot: Snapshot
  let save: @MainActor (UUID, String, Kind, String, String, Date) throws -> Void
  let correct: @MainActor (UUID) throws -> Void
  let retryNotifications: @MainActor () -> Void

  var entries: [Entry] { snapshot.entries }

  func entries(for bank: ExamplePiggyBank) -> [Entry] {
    entries.filter { $0.bank == bank }
  }

  func balance(for bank: ExamplePiggyBank) -> Int {
    entries(for: bank).reduce(0) { $0 + $1.minorUnits }
  }

  static func amount(_ minorUnits: Int) -> String {
    "$ " + (Decimal(minorUnits) / 100).formatted(.number.precision(.fractionLength(0...2)))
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
