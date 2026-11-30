import SwiftUI

enum WelcomeSuccessKind {
  case administrator
  case invitation
}

struct WelcomeSuccessExampleView: View {
  let kind: WelcomeSuccessKind
  @Environment(\.dismiss) private var dismiss
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        Image(systemName: "checkmark.seal.fill")
          .font(.system(size: 72))
          .foregroundStyle(.green)
          .accessibilityHidden(true)
        Text(kind == .administrator ? "¡Todo listo para comenzar!" : "¡Invitación aceptada!")
          .font(.largeTitle.bold())
          .multilineTextAlignment(.center)
          .accessibilityAddTraits(.isHeader)
        Text(
          kind == .administrator
            ? "Tu perfil de administrador está listo en este ejemplo."
            : "En este ejemplo ya puedes consultar tu alcancía compartida."
        )
        .font(.title3)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)

        VStack(alignment: .leading, spacing: 12) {
          Label(
            kind == .administrator ? "Crear y administrar alcancías" : "Consultar tu alcancía",
            systemImage: "sparkles"
          )
          Label(
            kind == .administrator ? "Invitar a integrantes" : "Registrar gastos y crear metas",
            systemImage: "checkmark.circle"
          )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(20)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))

        Text(
          "Resultado de ejemplo: no se creó ninguna cuenta ni se aceptó una invitación real."
        )
        .font(.footnote)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)

        Button("Volver") { dismiss() }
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
    .navigationTitle("Resultado de ejemplo")
    .navigationBarTitleDisplayMode(.inline)
  }
}
