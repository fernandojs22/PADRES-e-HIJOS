import SwiftUI

/// Metas de una alcancía dentro de su detalle.
struct PiggyBankGoalsSection: View {
  @Environment(\.savingsGoalWorkspace) private var workspace
  let bank: String
  let editable: Bool
  var example: SavingsGoal? = nil

  private var goals: [SavingsGoal] {
    workspace.map { $0.goals(for: bank) } ?? (example.map { [$0] } ?? [])
  }

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text("Metas de ahorro").dreamFont(20, .heavy, relativeTo: .title3)
        .accessibilityAddTraits(.isHeader)
      if goals.isEmpty {
        Text("Esta alcancía todavía no tiene metas.").dreamFont(15.5)
          .foregroundStyle(Palette.muted)
      }
      ForEach(goals) { goal in
        NavigationLink {
          GoalDetailExampleView(goal: goal, editable: editable)
        } label: {
          GoalProgressRow(goal: goal)
        }
        .buttonStyle(DreamPressStyle())
        .accessibilityHint("Abre el detalle de esta meta")
      }
      Text("Las metas no reservan dinero.").dreamFont(14.5, relativeTo: .footnote)
        .foregroundStyle(Palette.muted)
    }
    .foregroundStyle(Palette.ink)
    .dreamCard()
  }
}
