#if DEBUG || FAMILY_ICLOUD
  import SwiftUI

  struct MemberExitPINView: View {
    @Environment(\.dismiss) private var dismiss

    let attempts: MemberExitPINAttempts
    let readPolicy: () async throws -> FamilySharingStore.MemberExitPolicy
    let onExit: () -> Void

    @State private var isChecking = false
    @State private var isProtected = false
    @State private var pin = ""
    @State private var status: String?

    var body: some View {
      NavigationStack {
        DreamEntryPage(
          title: Text("Cerrar sesión"), subtitle: Text("Pide ayuda si no sabes el código."),
          leading: .close, backEnabled: !isChecking
        ) { height in
          DreamCharacter(avatar: .asset("AnimalMiembroChico1"), size: min(height * 0.7, 300))
            .padding(.bottom, -height * 0.05)
        } content: {
          if isChecking {
            DreamStatusCard(title: Text("Comprobando con iCloud…"), working: true)
          } else if isProtected {
            VStack(spacing: 16) {
              VStack(spacing: 4) {
                Text("Escribe tu PIN").dreamFont(22, .heavy, relativeTo: .title2)
                Text("4 números").dreamFont(14.5, .medium).foregroundStyle(Palette.muted)
              }
              DreamPINField(pin: $pin)
              Button(role: .destructive) {
                Task { await check(pin) }
              } label: {
                DreamButtonLabel("Cerrar sesión", tone: .coral)
              }
              .buttonStyle(DreamPressStyle())
              .disabled(!MemberExitPIN.isValid(pin))
            }
            .frame(maxWidth: .infinity)
            .dreamCard(padding: 18)
          } else {
            Button {
              Task { await check(nil) }
            } label: {
              DreamButtonLabel("Volver a comprobar", systemImage: "arrow.clockwise", tone: .soft)
            }
            .buttonStyle(DreamPressStyle())
          }
          if let status {
            DreamStatusCard(
              title: Text(verbatim: AppLanguage.text(status)), systemImage: "info", color: .sun)
          }
          DreamCaption("Pide ayuda al administrador de tu familia si no sabes el código.")
        }
      }
      .interactiveDismissDisabled(isChecking)
      .task { await check(nil) }
    }

    private func check(_ candidate: String?) async {
      guard !isChecking else { return }
      isChecking = true
      status = nil
      defer { isChecking = false }
      do {
        let policy = try await readPolicy()
        guard !Task.isCancelled else { return }
        switch policy {
        case .allowed, .accessEnded:
          attempts.clear()
          onExit()
        case .protected(let credential):
          isProtected = true
          guard let candidate else { return }
          pin = ""
          if attempts.isBlocked() {
            status = "Espera un minuto antes de volver a intentar."
          } else if try credential.matches(candidate) {
            attempts.clear()
            onExit()
          } else {
            attempts.recordFailure()
            status = attempts.isBlocked()
              ? "Demasiados intentos. Espera un minuto."
              : "El código no coincide. Vuelve a intentar."
          }
        }
      } catch {
        pin = ""
        status = AppLanguage.text("No pudimos comprobar el código con iCloud. ")
          + AppLanguage.text("Revisa tu conexión y vuelve a intentar.")
      }
    }
  }
#endif
