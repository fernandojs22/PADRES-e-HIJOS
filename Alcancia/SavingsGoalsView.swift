import SwiftUI

struct SavingsGoalsView: View {
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Text("Mis metas")
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        Text("Cada paso te acerca a lo que quieres lograr.")
          .foregroundStyle(.secondary)

        NavigationLink {
          CreateGoalExampleView()
        } label: {
          Label("Crear una meta", systemImage: "plus.circle.fill")
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(18)
            .background(ink, in: RoundedRectangle(cornerRadius: 18))
        }

        Text("En camino")
          .font(.title2.bold())
          .accessibilityAddTraits(.isHeader)
        VStack(alignment: .leading, spacing: 12) {
          HStack(spacing: 14) {
            Image("Skate")
              .resizable()
              .scaledToFit()
              .frame(width: 68, height: 68)
              .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
              .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
              Text("Patines").font(.headline)
              Text("$ 420 de $ 1,200")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
          }
          ProgressView(value: 0.35)
            .tint(Color(red: 0.04, green: 0.55, blue: 0.30))
            .accessibilityLabel("Progreso de Patines")
            .accessibilityValue("35 por ciento")
          Text("Te faltan $ 780")
            .font(.subheadline)
            .foregroundStyle(.secondary)
          NavigationLink {
            GoalDetailExampleView()
          } label: {
            Label("Ver detalle de la meta", systemImage: "info.circle")
              .font(.headline)
              .padding(.top, 4)
          }
          NavigationLink {
            WeeklySavingsExampleView()
          } label: {
            Label("Ver plan semanal", systemImage: "calendar")
              .font(.headline)
              .padding(.top, 4)
          }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))

        Text("Completadas")
          .font(.title2.bold())
          .accessibilityAddTraits(.isHeader)
        HStack(spacing: 14) {
          Image(systemName: "checkmark.seal.fill")
            .font(.title)
            .foregroundStyle(.green)
            .frame(width: 54, height: 54)
            .background(Color.green.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
          VStack(alignment: .leading, spacing: 5) {
            Text("Libro de aventuras").font(.headline)
            Text("Meta completada · $ 300")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))

        Text("Metas de ejemplo. Las metas no reservan dinero ni modifican tu saldo.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: 600, alignment: .leading)
      .padding(20)
    }
    .background(Color(red: 0.99, green: 0.97, blue: 0.95).ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle("Metas")
    .navigationBarTitleDisplayMode(.inline)
  }
}

struct SavingsGoalsView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { SavingsGoalsView() }
  }
}
