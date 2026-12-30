// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI

struct ClassicPiggyBankGoalsSection: View {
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
        ClassicSavingsGoalSummary(goal: goal)
        NavigationLink {
          ClassicGoalDetailExampleView(goal: goal, editable: editable)
        } label: {
          Label("Ver la meta", systemImage: "info.circle")
        }
        if !goal.completed {
          NavigationLink {
            ClassicWeeklySavingsExampleView(goal: goal)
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
