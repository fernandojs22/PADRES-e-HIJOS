import SwiftUI

struct WeeklySavingsExampleView: View {
  var goal: SavingsGoalExample = .skates
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Label("Mi ahorro cada semana", systemImage: "calendar.badge.clock")
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        Text("Un ejemplo para avanzar hacia tu meta.")
          .foregroundStyle(.secondary)
        VStack(alignment: .leading, spacing: 12) {
          HStack {
            Text("Tu meta: \(goal.name)").font(.title2.bold())
            if goal.shared { SharedPiggyBankBadge() }
          }
          Text("Objetivo: $ \(goal.target) · Disponible: $ \(goal.available)")
          Text("Faltan $ \(goal.remaining)").font(.headline)
          ProgressView(value: goal.progress)
            .tint(.green)
            .accessibilityLabel("Progreso de la meta")
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))
        VStack(alignment: .leading, spacing: 10) {
          Label("Ahorro sugerido", systemImage: "sparkles").font(.headline)
          Text("$ \(goal.weekly) por semana").font(.title.bold())
          Text("Ejemplo: del 28 de diciembre de 2026 al 8 de febrero de 2027 son 6 semanas.")
            .font(.subheadline)
          Text("$ \(goal.remaining) entre 6 semanas, redondeado hacia arriba.")
            .font(.subheadline.weight(.semibold))
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 20))
        Text("Este plan es un ejemplo. Las metas no reservan dinero ni garantizan depósitos.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: 600, alignment: .leading)
      .padding(20)
    }
    .background(Color(red: 0.99, green: 0.97, blue: 0.95).ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle("Mi ahorro cada semana")
    .navigationBarTitleDisplayMode(.inline)
  }
}

struct WeeklySavingsExampleView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { WeeklySavingsExampleView() }
  }
}
