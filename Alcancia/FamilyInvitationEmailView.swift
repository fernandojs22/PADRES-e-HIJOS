#if DEBUG || FAMILY_ICLOUD
  import SwiftUI
  import UIKit

  enum FamilyInvitationAddress {
    static func url(from input: String) -> URL? {
      let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
      if isCode(value) {
        return URL(string: "https://www.icloud.com/share/\(value)")
      }
      guard let components = URLComponents(string: value),
        components.scheme == "https", let host = components.host?.lowercased(),
        ["www.icloud.com", "icloud.com"].contains(host),
        components.user == nil, components.password == nil, components.port == nil,
        components.path.hasPrefix("/share/")
      else { return nil }
      return components.url
    }

    static func code(from url: URL) -> String? {
      guard url.query == nil, url.pathComponents.count == 3,
        url.pathComponents[1] == "share",
        let code = url.pathComponents.last, isCode(code)
      else { return nil }
      return code
    }

    private static func isCode(_ value: String) -> Bool {
      !value.isEmpty && value.utf8.count <= 256
        && value.utf8.allSatisfy { byte in
          (48...57).contains(byte) || (65...90).contains(byte) || (97...122).contains(byte)
            || byte == 45 || byte == 95
        }
    }
  }

  struct FamilyInvitationEmailView: View {
    @Environment(\.dismiss) private var dismiss
    let store: FamilySharingStore
    let membership: FamilySharingStore.Membership
    let onShared: () -> Void

    @State private var email = ""
    @State private var invitationURL: URL?
    @State private var attemptedPreparation = false
    @State private var showingShareSheet = false
    @State private var sharingFailed = false

    private var address: String {
      email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canPrepare: Bool {
      let parts = address.split(separator: "@", omittingEmptySubsequences: false)
      return parts.count == 2 && parts.allSatisfy { !$0.isEmpty }
        && !address.contains(where: \.isWhitespace)
    }

    var body: some View {
      NavigationStack {
        Form {
          Section {
            TextField("Correo de iCloud", text: $email)
              .textContentType(.emailAddress)
              .keyboardType(.emailAddress)
              .textInputAutocapitalization(.never)
              .autocorrectionDisabled()
              .disabled(store.isBusy || invitationURL != nil)
          } header: {
            Text("Destinatario")
          } footer: {
            Text("Usa el correo de la cuenta de Apple de la persona que quieres invitar.")
          }
          Section {
            if let invitationURL {
              if let code = FamilyInvitationAddress.code(from: invitationURL) {
                LabeledContent("Código", value: code).textSelection(.enabled)
              }
              Button {
                sharingFailed = false
                showingShareSheet = true
              } label: {
                Label("Compartir enlace", systemImage: "square.and.arrow.up")
              }
              .buttonStyle(PrimaryActionButtonStyle())
              .listRowBackground(Color.clear)
            } else {
              Button("Preparar invitación") {
                attemptedPreparation = true
                Task {
                  invitationURL = await store.invite(
                    email: address, to: membership, includeExpenseTrial: false)
                }
              }
              .buttonStyle(PrimaryActionButtonStyle())
              .listRowBackground(Color.clear)
              .disabled(!canPrepare || store.isBusy)
            }
          }
          if attemptedPreparation {
            Section("Estado de iCloud") {
              if store.isBusy {
                ProgressView("Esperando a iCloud")
              } else if sharingFailed {
                Text("No se pudo compartir el enlace. Puedes intentarlo de nuevo.")
              } else {
                Text(verbatim: AppLanguage.text(store.status))
              }
            }
          }
        }
        .navigationTitle("Invitar a una persona")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cerrar") { dismiss() }.disabled(store.isBusy)
          }
        }
      }
      .interactiveDismissDisabled(store.isBusy)
      .sheet(isPresented: $showingShareSheet) {
        if let invitationURL {
          FamilyInvitationShareSheet(url: invitationURL) { completed, failed in
            showingShareSheet = false
            sharingFailed = failed
            if completed && !failed { onShared() }
          }
        }
      }
    }
  }

  private struct FamilyInvitationShareSheet: UIViewControllerRepresentable {
    let url: URL
    let onCompletion: @MainActor (Bool, Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
      var message = AppLanguage.text("Te invito a mi familia en Cofre de Sueños.")
      if let code = FamilyInvitationAddress.code(from: url) {
        message += AppLanguage.format("\nCódigo para «Tengo una invitación»: %@", code)
      }
      let controller = UIActivityViewController(
        activityItems: [message, url],
        applicationActivities: nil
      )
      controller.completionWithItemsHandler = { activity, completed, _, error in
        let shared = completed && activity != .copyToPasteboard
        let failed = error != nil
        Task { @MainActor in onCompletion(shared, failed) }
      }
      return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
  }
#endif
