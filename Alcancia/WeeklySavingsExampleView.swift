import SwiftUI

struct WeeklySavingsExampleView: View {
  @Environment(\.dreamLayout) private var layout
  @Environment(\.savingsGoalWorkspace) private var workspace
  var goal: SavingsGoal = .skates

  private var currentGoal: SavingsGoal? {
    if let workspace { return workspace.goal(goal.id) }
    return goal
  }

  private var avatar: BankAvatar {
    if let workspace { return workspace.avatar(for: goal) }
    return ExamplePiggyBank.allCases.first { $0.name == goal.bankName }?.bankAvatar ?? .unknown
  }

  private func money(_ value: Int, _ goal: SavingsGoal) -> String {
    MovementWorkspace.amount(value, currency: goal.currency)
  }

  var body: some View {
    DreamScreen(
      title: Text("Cuánto ahorrar"), subtitle: currentGoal.map { Text(verbatim: $0.name) },
      leading: .back
    ) {
      if let goal = currentGoal {
        hero(goal)
        let steps = goal.weeklySteps(limit: 52)
        if !steps.isEmpty {
          DreamSectionTitle("Tu plan por semanas")
          if layout.isTablet { tabletSteps(steps, goal: goal) } else { phoneSteps(steps, goal: goal) }
          if let plan = goal.weeklyPlan(), plan.weeks > steps.count, steps.last?.total != goal.target {
            Text("Mostramos las primeras \(steps.count) semanas.")
              .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
          }
        }
        DreamNote(text: "Este plan es una idea. La meta no guarda ni aparta tu dinero.")
      } else {
        ContentUnavailableView("Meta no disponible", systemImage: "calendar.badge.exclamationmark")
      }
    }
  }

  private func hero(_ goal: SavingsGoal) -> some View {
    let tablet = layout.isTablet
    return ZStack(alignment: .leading) {
      DreamLandscape(horizon: 0.6, showsTrees: false)
      HStack(alignment: .bottom, spacing: -14) {
        DreamCharacter(avatar: avatar, size: tablet ? 180 : 108).offset(y: 8)
        DreamPicture(symbol: goal.displaySymbol, size: tablet ? 130 : 78)
          .padding(.bottom, tablet ? 26 : 16)
      }
      .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
      .padding(.trailing, tablet ? 40 : 8)
      DreamBubble(padding: tablet ? 22 : 13) { suggestion(for: goal) }
        .frame(maxWidth: tablet ? 420 : 215, alignment: .leading)
        .padding(tablet ? 26 : 14)
    }
    .frame(minHeight: tablet ? 260 : 190)
    .fixedSize(horizontal: false, vertical: true)
    .clipShape(RoundedRectangle(cornerRadius: tablet ? 32 : 26, style: .continuous))
    .accessibilityElement(children: .combine)
  }

  @ViewBuilder
  private func suggestion(for goal: SavingsGoal) -> some View {
    let small: CGFloat = layout.isTablet ? 18 : 15
    VStack(alignment: .leading, spacing: 3) {
      if goal.completed {
        Text("Esta meta ya está completada.").dreamFont(small, .bold)
      } else if goal.remaining == 0 {
        Text("Ya tienes suficiente para esta meta.").dreamFont(small, .bold)
      } else if let plan = goal.weeklyPlan() {
        Text("Cada semana").dreamFont(small, .bold).foregroundStyle(Palette.muted)
        Text(verbatim: money(plan.amount, goal))
          .dreamFont(layout.isTablet ? 56 : 38, .heavy, relativeTo: .largeTitle)
          .foregroundStyle(Palette.green)
          .lineLimit(1).minimumScaleFactor(0.5)
        Group {
          if plan.weeks == 1 {
            Text("Te queda una semana o menos.")
          } else {
            Text("durante \(plan.weeks) semanas")
          }
        }
        .dreamFont(small, .bold).foregroundStyle(Palette.muted)
      } else if goal.targetDate == nil {
        Text("El cálculo semanal estará disponible cuando la meta tenga una fecha.")
          .dreamFont(small, .bold)
      } else {
        Text("La fecha pasó. El cálculo semanal necesita una nueva fecha.").dreamFont(small, .bold)
      }
    }
  }

  private func phoneSteps(_ steps: [SavingsGoal.WeeklyStep], goal: SavingsGoal) -> some View {
    LazyVStack(spacing: 0) {
      ForEach(steps) { step in
        HStack(spacing: 12) {
          DreamCoin().frame(width: 40, height: 40).accessibilityHidden(true)
          VStack(alignment: .leading, spacing: 1) {
            stepTitle(step).dreamFont(16.5, .bold, relativeTo: .headline)
            Text("Llegas a \(money(step.total, goal))")
              .dreamFont(14.5, .medium, relativeTo: .subheadline).foregroundStyle(Palette.muted)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          Text(verbatim: "+ \(money(step.amount, goal))").dreamFont(18, .bold, relativeTo: .headline)
            .foregroundStyle(Palette.green)
            .lineLimit(1).minimumScaleFactor(0.7)
        }
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
        if step.id != steps.last?.id { DreamDivider() }
      }
    }
    .padding(.horizontal, 15)
    .padding(.vertical, 4)
    .dreamCard(padding: 0)
  }

  private func tabletSteps(_ steps: [SavingsGoal.WeeklyStep], goal: SavingsGoal) -> some View {
    ScrollView(.horizontal) {
      LazyHStack(spacing: 14) {
        ForEach(steps) { step in
          let last = step.total == goal.target
          VStack(spacing: 8) {
            stepTitle(step).dreamFont(16, .bold, relativeTo: .headline)
            if last {
              DreamPicture(symbol: goal.displaySymbol, size: 64)
            } else {
              DreamCoin().frame(width: 64, height: 64)
            }
            Text(verbatim: "+ \(money(step.amount, goal))")
              .dreamFont(22, .heavy, relativeTo: .title3).foregroundStyle(Palette.green)
              .lineLimit(1).minimumScaleFactor(0.6)
            Text("Llegas a \(money(step.total, goal))")
              .dreamFont(14.5, .medium, relativeTo: .subheadline)
              .foregroundStyle(Palette.muted)
              .lineLimit(2).multilineTextAlignment(.center)
          }
          .frame(width: 142, height: 190)
          .dreamCard(last ? Color(light: 0xFFF8E0, dark: 0x463A1C) : Palette.surface, padding: 12, radius: 26)
          .overlay {
            if last {
              RoundedRectangle(cornerRadius: 26, style: .continuous)
                .strokeBorder(Color(hex: 0xF2B21B), lineWidth: 3)
            }
          }
          .accessibilityElement(children: .combine)
        }
      }
      .padding(.vertical, 8)
    }
    .scrollClipDisabled()
    .frame(height: 230)
  }

  private func stepTitle(_ step: SavingsGoal.WeeklyStep) -> Text {
    let date = step.date.formatted(
      Date.FormatStyle(locale: AppLanguage.currentLocale).day().month(.abbreviated))
      .replacingOccurrences(of: ".", with: "")
    return Text("Semana \(step.id) · \(date)")
  }
}

#Preview {
  NavigationStack { WeeklySavingsExampleView() }
}
