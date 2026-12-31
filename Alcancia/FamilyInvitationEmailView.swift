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
        DreamPage(
          title: Text("Invitar a una persona"), subtitle: Text("Prepara una invitación privada."),
          leading: .close, backEnabled: !store.isBusy,
          banner: DreamBanner(
            title: Text("¡Ahorremos en familia!"),
            detail: Text("Invita a alguien a tener su propia alcancía."), art: .picture("💌"),
            tabletOnly: true)
        ) {
          VStack(alignment: .leading, spacing: 8) {
            DreamFieldLabel(title: "Destinatario")
            TextField("Correo de iCloud", text: $email)
              .textContentType(.emailAddress)
              .formKeyboard(
                .emailAddress, capitalization: .never,
                initialFocus: !store.isBusy && invitationURL == nil)
              .autocorrectionDisabled()
              .disabled(store.isBusy || invitationURL != nil)
              .dreamField()
            DreamCaption("Usa el correo de la cuenta de Apple de la persona que quieres invitar.")
          }
          .dreamCard()
          if let invitationURL {
            VStack(spacing: 12) {
              if let code = FamilyInvitationAddress.code(from: invitationURL) {
                Text("Código").dreamFont(14.5, .bold).foregroundStyle(Palette.muted)
                Text(verbatim: code).dreamFont(28, .heavy, relativeTo: .title)
                  .textSelection(.enabled)
                  .multilineTextAlignment(.center)
              }
              Button {
                sharingFailed = false
                showingShareSheet = true
              } label: {
                DreamButtonLabel(
                  "Compartir enlace", systemImage: "square.and.arrow.up", tone: .blue)
              }
              .buttonStyle(DreamPressStyle())
            }
            .frame(maxWidth: .infinity)
            .dreamCard()
          } else {
            Button {
              attemptedPreparation = true
              Task {
                invitationURL = await store.invite(
                  email: address, to: membership, includeExpenseTrial: false)
              }
            } label: {
              DreamButtonLabel("Preparar invitación", systemImage: "envelope.fill")
            }
            .buttonStyle(DreamPressStyle())
            .disabled(!canPrepare || store.isBusy)
          }
        } secondary: {
          VStack(alignment: .leading, spacing: 4) {
            DreamFieldLabel(title: "¿Cómo funciona?")
            step(1, "Prepara una invitación para compartir.")
            DreamDivider()
            step(2, "La persona la abre y acepta en su iPhone.")
            DreamDivider()
            step(3, "Después podrá consultar su alcancía.")
          }
          .dreamCard(padding: 14)
          if attemptedPreparation {
            DreamStatusCard(
              title: Text("Estado de iCloud"),
              detail: store.isBusy
                ? Text("Esperando a iCloud")
                : (sharingFailed
                  ? Text("No se pudo compartir el enlace. Puedes intentarlo de nuevo.")
                  : Text(verbatim: AppLanguage.text(store.status))),
              working: store.isBusy)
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

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
      DreamRow(title: Text(text)) {
        Text(number, format: .number).dreamFont(18, .heavy)
          .frame(width: 40, height: 40)
          .background(Palette.sky, in: Circle())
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
