import SwiftUI

struct SyncStatusExampleView: View {
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Label("Conexión y sincronización", systemImage: "icloud")
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        Text("Así podrás reconocer el estado de tus cambios.")
          .foregroundStyle(.secondary)

        exampleCard(
          "Actualizado", subtitle: "Ejemplo: los cambios se han sincronizado.",
          symbol: "checkmark.icloud.fill", color: .green)
        exampleCard(
          "Pendiente de enviar", subtitle: "Ejemplo: hay cambios esperando para sincronizarse.",
          symbol: "arrow.triangle.2.circlepath.icloud.fill", color: .orange)
        exampleCard(
          "Sin conexión", subtitle: "Ejemplo: la sincronización se retomará cuando sea posible.",
          symbol: "wifi.slash", color: .blue)

        Label {
          Text(
            "Vista de demostración: no se comprueba la conexión ni se sincronizan datos todavía."
          )
          .font(.footnote)
        } icon: {
          Image(systemName: "info.circle")
            .accessibilityHidden(true)
        }
        .foregroundStyle(.secondary)
      }
      .frame(maxWidth: 600, alignment: .leading)
      .padding(20)
    }
    .background(Color(red: 0.99, green: 0.97, blue: 0.95).ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle("Sincronización")
    .navigationBarTitleDisplayMode(.inline)
  }

  private func exampleCard(
    _ title: String, subtitle: String, symbol: String, color: Color
  ) -> some View {
    HStack(alignment: .top, spacing: 14) {
      Image(systemName: symbol)
        .font(.title2)
        .foregroundStyle(color)
        .frame(width: 52, height: 52)
        .background(color.opacity(0.12), in: Circle())
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 6) {
        Text(verbatim: AppLanguage.text(title)).font(.headline)
        Text(verbatim: AppLanguage.text(subtitle)).font(.subheadline).foregroundStyle(.secondary)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(18)
    .background(.white, in: RoundedRectangle(cornerRadius: 20))
    .accessibilityElement(children: .combine)
  }
}

struct SyncStatusExampleView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { SyncStatusExampleView() }
  }
}
