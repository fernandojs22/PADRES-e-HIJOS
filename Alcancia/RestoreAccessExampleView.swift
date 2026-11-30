import SwiftUI

struct RestoreAccessExampleView: View {
  let onFinish: () -> Void

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 5) {
            Text("Recupera tu acceso").font(.headline)
            Text("Si ya usabas la app, podrás recuperar tu información sincronizada.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "arrow.clockwise.icloud")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(Color.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }
      Section("Cómo funcionaría") {
        Label(
          "Inicia sesión en iCloud con la cuenta de Apple que usabas antes.",
          systemImage: "person.crop.circle")
        Label("Conéctate a internet para buscar tus datos sincronizados.", systemImage: "wifi")
        Label(
          "Revisa tus alcancías y accesos compartidos disponibles.", systemImage: "checkmark.icloud"
        )
      }
      Section {
        NavigationLink {
          RestoreSuccessExampleView(onFinish: onFinish)
        } label: {
          Label("Recuperar acceso", systemImage: "arrow.clockwise")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        Text("Ejemplo: todavía no se comprueba iCloud ni se recuperan datos.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Recuperar acceso")
    .navigationBarTitleDisplayMode(.inline)
  }
}
