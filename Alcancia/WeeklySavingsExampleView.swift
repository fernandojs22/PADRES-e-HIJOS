import SwiftUI

struct WeeklySavingsExampleView: View {
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Label("Plan semanal", systemImage: "calendar.badge.clock")
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        Text("Un ejemplo para alcanzar tu meta de patines.")
          .foregroundStyle(.secondary)

        VStack(alignment: .leading, spacing: 12) {
          Text("Tu meta: Patines").font(.title2.bold())
          Text("Objetivo: $ 1,200 · Disponible: $ 420")
          Text("Faltan $ 780").font(.headline)
          ProgressView(value: 0.35)
            .tint(.green)
            .accessibilityLabel("Progreso de la meta")
            .accessibilityValue("35 por ciento")
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))

        VStack(alignment: .leading, spacing: 10) {
          Label("Ahorro sugerido", systemImage: "sparkles").font(.headline)
          Text("$ 130 por semana").font(.title.bold())
          Text("Ejemplo: del 28 de diciembre de 2026 al 8 de febrero de 2027 son 6 semanas.")
            .font(.subheadline)
          Text("$ 780 ÷ 6 semanas = $ 130 por semana")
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
    .navigationTitle("Plan semanal")
    .navigationBarTitleDisplayMode(.inline)
  }
}

struct WeeklySavingsExampleView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { WeeklySavingsExampleView() }
  }
}
