import Foundation
import Observation
import SwiftUI

struct SavingsGoalWorkspace {
  @Observable
  final class Snapshot {
    var goals: [SavingsGoal] = []
  }

  let snapshot: Snapshot
  let create: @MainActor (UUID, String, SavingsGoalDraft) async throws -> Bool
  let update: @MainActor (UUID, SavingsGoalDraft) async throws -> Bool
  let complete: @MainActor (UUID) async throws -> Bool
  let delete: @MainActor (UUID) async throws -> Void
  let administrator: Bool

  let catalogGoals: @MainActor () -> [SavingsGoal]
  let availableBanks: @MainActor () -> [MovementWorkspace.BankOption]
  let personalBankID: String?
  let personalName: String?
  let weeklyAllowance: @MainActor (String) -> Int?
  let balance: @MainActor (String) -> Int?

  @MainActor
  func goals(for bank: String) -> [SavingsGoal] {
    (snapshot.goals + catalogGoals()).filter { $0.bankID == bank }
  }

  @MainActor
  func goal(_ id: UUID) -> SavingsGoal? {
    (snapshot.goals + catalogGoals()).first { $0.id == id }
  }
}

private struct SavingsGoalWorkspaceKey: EnvironmentKey {
  static let defaultValue: SavingsGoalWorkspace? = nil
}

extension EnvironmentValues {
  var savingsGoalWorkspace: SavingsGoalWorkspace? {
    get { self[SavingsGoalWorkspaceKey.self] }
    set { self[SavingsGoalWorkspaceKey.self] = newValue }
  }
}
