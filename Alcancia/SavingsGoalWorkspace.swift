import Foundation
import Observation
import SwiftUI

struct SavingsGoalWorkspace {
  @Observable
  final class Snapshot {
    var goals: [SavingsGoal] = []
  }

  let snapshot: Snapshot
  let create: @MainActor (UUID, String, SavingsGoalDraft) throws -> Void
  let update: @MainActor (UUID, SavingsGoalDraft) throws -> Void
  let complete: @MainActor (UUID) throws -> Void

  func goals(for bank: String) -> [SavingsGoal] {
    snapshot.goals.filter { $0.bankName == bank }
  }

  func goal(_ id: UUID) -> SavingsGoal? {
    snapshot.goals.first { $0.id == id }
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
