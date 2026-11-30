import SwiftUI

struct InvitationWelcomeExampleView: View {

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 5) {
            Text("¿Te invitaron?").font(.headline)
            Text("Tu invitación te ayudará a unirte a una alcancía compartida.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "envelope.open.fill")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(Color.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }
      Section("Cómo funcionaría") {
        Label("Abre el enlace privado que recibiste por Mensajes o correo.", systemImage: "link")
        Label("Revisa quién te invita y qué alcancía compartirá contigo.", systemImage: "person.2")
        Label(
          "Acepta la invitación con tu cuenta de Apple autorizada.", systemImage: "checkmark.circle"
        )
      }
      Section {
        NavigationLink {
          WelcomeSuccessExampleView(kind: .invitation)
        } label: {
          Label("Continuar", systemImage: "arrow.right.circle.fill")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        Text("Ejemplo: todavía no se abren ni se aceptan invitaciones reales.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Invitación")
    .navigationBarTitleDisplayMode(.inline)
  }
}
