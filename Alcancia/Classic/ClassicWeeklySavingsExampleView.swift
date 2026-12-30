// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI

struct ClassicWeeklySavingsExampleView: View {
  @Environment(\.savingsGoalWorkspace) private var workspace
  var goal: SavingsGoal = .skates
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  private var currentGoal: SavingsGoal? {
    if let workspace { return workspace.goal(goal.id) }
    return goal
  }

  var body: some View {
    ScrollView {
      if let goal = currentGoal {
        VStack(alignment: .leading, spacing: 20) {
          Label(goal.shared ? "Ahorro familiar por semana" : "Mi ahorro cada semana",
                systemImage: "calendar.badge.clock")
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
          VStack(alignment: .leading, spacing: 12) {
            HStack {
              Text(goal.name).font(.title2.bold())
              if goal.shared { ClassicSharedPiggyBankBadge() }
            }
            Text("Objetivo: \(MovementWorkspace.amount(goal.target, currency: goal.currency))")
            Text("Disponible: \(MovementWorkspace.amount(goal.available, currency: goal.currency))")
            ProgressView(value: goal.progress)
              .tint(.green)
              .accessibilityLabel("Progreso de la meta")
          }
          .padding(20)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(.white, in: RoundedRectangle(cornerRadius: 20))
          suggestion(for: goal)
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
          Text("El plan es una sugerencia. La meta no reserva dinero ni programa depósitos.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: 600, alignment: .leading)
        .padding(20)
      } else {
        ContentUnavailableView("Meta no disponible", systemImage: "calendar.badge.exclamationmark")
      }
    }
    .background(Color(red: 0.99, green: 0.97, blue: 0.95).ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle(currentGoal?.shared == true ? "Ahorro familiar" : "Mi ahorro cada semana")
    .navigationBarTitleDisplayMode(.inline)
  }

  private func suggestion(for goal: SavingsGoal) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      Label("Ahorro sugerido", systemImage: "sparkles").font(.headline)
      if goal.completed {
        Text("Esta meta ya está completada.")
      } else if goal.remaining == 0 {
        Text("Ya tienes suficiente para esta meta.")
      } else if let plan = goal.weeklyPlan() {
        let amount = MovementWorkspace.amount(plan.amount, currency: goal.currency)
        Text("\(amount) por semana").font(.title.bold())
        Text("Faltan \(MovementWorkspace.amount(goal.remaining, currency: goal.currency)).")
        if plan.weeks == 1 {
          Text("Te queda una semana o menos.")
        } else {
          Text("Repartido en \(plan.weeks) semanas.")
        }
      } else if goal.targetDate == nil {
        Text("El cálculo semanal estará disponible cuando la meta tenga una fecha.")
      } else {
        Text("La fecha pasó. El cálculo semanal necesita una nueva fecha.")
      }
    }
  }
}
