import SwiftUI

struct PiggyBankGoalsSection: View {
  @Environment(\.savingsGoalWorkspace) private var workspace
  let bank: String
  let editable: Bool
  var example: SavingsGoal? = nil

  private var goals: [SavingsGoal] {
    workspace.map { $0.goals(for: bank) } ?? (example.map { [$0] } ?? [])
  }

  var body: some View {
    Section("Metas de ahorro") {
      if goals.isEmpty {
        Text("Esta alcancía todavía no tiene metas.")
          .foregroundStyle(.secondary)
      }
      ForEach(goals) { goal in
        SavingsGoalSummary(goal: goal)
        NavigationLink {
          GoalDetailExampleView(goal: goal, editable: editable)
        } label: {
          Label("Ver la meta", systemImage: "info.circle")
        }
        if !goal.completed {
          NavigationLink {
            WeeklySavingsExampleView(goal: goal)
          } label: {
            Label("Ver cuánto ahorrar", systemImage: "calendar")
          }
        }
      }
      Text("Las metas no reservan dinero.")
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
  }
}
