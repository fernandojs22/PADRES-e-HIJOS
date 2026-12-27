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
        Form {
          if isChecking {
            ProgressView("Comprobando con iCloud…")
          } else if isProtected {
            Section {
              SecureField("PIN de 4 dígitos", text: $pin)
                .keyboardType(.numberPad)
              Button("Cerrar sesión", role: .destructive) {
                Task { await check(pin) }
              }
              .disabled(!MemberExitPIN.isValid(pin))
            } footer: {
              Text("Pide ayuda al administrador de tu familia si no sabes el código.")
            }
          } else {
            Button("Volver a comprobar") {
              Task { await check(nil) }
            }
          }
          if let status {
            Text(verbatim: AppLanguage.text(status))
          }
        }
        .navigationTitle("Cerrar sesión")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cancelar") { dismiss() }
              .disabled(isChecking)
          }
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
