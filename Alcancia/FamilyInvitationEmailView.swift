#if DEBUG
  import SwiftUI
  import UIKit

  struct FamilyInvitationEmailView: View {
    @Environment(\.dismiss) private var dismiss
    let store: FamilySharingStore
    let membership: FamilySharingStore.Membership

    @State private var email = ""
    @State private var invitationURL: URL?
    @State private var attemptedPreparation = false
    @State private var showingShareSheet = false
    @State private var finishedSharing = false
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
            if invitationURL != nil {
              Button {
                finishedSharing = false
                sharingFailed = false
                showingShareSheet = true
              } label: {
                Label("Compartir enlace", systemImage: "square.and.arrow.up")
              }
            } else {
              Button("Preparar invitación") {
                attemptedPreparation = true
                Task { invitationURL = await store.invite(email: address, to: membership) }
              }
              .disabled(!canPrepare || store.isBusy)
            }
          } header: {
            Text("Destinatario")
          } footer: {
            Text("Usa el correo de la cuenta de Apple de la persona que quieres invitar.")
          }
          if attemptedPreparation {
            Section("Estado de iCloud") {
              if store.isBusy {
                ProgressView("Esperando a iCloud")
              } else if sharingFailed {
                Text("No se pudo compartir el enlace. Puedes intentarlo de nuevo.")
              } else {
                Text(store.status)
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
      .sheet(
        isPresented: $showingShareSheet,
        onDismiss: {
          if finishedSharing { dismiss() }
        },
        content: {
          if let invitationURL {
            FamilyInvitationShareSheet(url: invitationURL) { completed, failed in
              finishedSharing = completed && !failed
              sharingFailed = failed
              showingShareSheet = false
            }
          }
        }
      )
    }
  }

  private struct FamilyInvitationShareSheet: UIViewControllerRepresentable {
    let url: URL
    let onCompletion: @MainActor (Bool, Bool) -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
      let controller = UIActivityViewController(
        activityItems: ["Te invito a mi familia en Cofre de Sueños.", url],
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
