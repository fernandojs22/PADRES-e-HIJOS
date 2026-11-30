import SwiftUI

struct RestoreSuccessExampleView: View {
  let onFinish: () -> Void
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        Image(systemName: "checkmark.icloud.fill")
          .font(.system(size: 72))
          .foregroundStyle(.green)
          .accessibilityHidden(true)
        Text("¡Listo, ya entraste!")
          .font(.largeTitle.bold())
          .multilineTextAlignment(.center)
          .accessibilityAddTraits(.isHeader)
        Text("En este ejemplo puedes continuar y elegir cómo explorar la app.")
          .font(.title3)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
        Text("Demostración: todavía no se comprueba iCloud ni se recuperan datos o roles reales.")
          .font(.footnote)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
        Button("Continuar") { onFinish() }
          .font(.headline)
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity)
          .padding(18)
          .background(ink, in: RoundedRectangle(cornerRadius: 18))
      }
      .frame(maxWidth: 600)
      .padding(24)
    }
    .background(Color(red: 0.99, green: 0.97, blue: 0.95).ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle("Recuperación de ejemplo")
    .navigationBarTitleDisplayMode(.inline)
  }
}
