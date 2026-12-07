import SwiftUI

struct PiggyBankGoalsSection: View {
  @Environment(\.savingsGoalWorkspace) private var workspace
  let bank: String
  let editable: Bool
  let example: SavingsGoal

  private var goals: [SavingsGoal] {
    workspace.map { $0.goals(for: bank) } ?? [example]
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
      if editable {
        NavigationLink {
          CreateGoalExampleView(piggyBankName: bank)
        } label: {
          Label("Crear una meta", systemImage: "plus.circle")
        }
      }
      Text("Las metas no reservan dinero.")
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
  }
}
