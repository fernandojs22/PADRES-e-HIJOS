import SwiftUI

struct InvitationStatusView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var selectedInvitation: InvitationExample?
  @State private var showingDeleteConfirmation = false
  @State private var invitations: [InvitationExample] = [
    InvitationExample(
      id: 1, name: "María", status: "Pendiente", detail: "Todavía no ha sido aceptada.",
      symbol: "clock.fill", color: .orange
    ),
    InvitationExample(
      id: 2, name: "Alex", status: "Aceptada", detail: "La persona aceptó la invitación.",
      symbol: "checkmark.circle.fill", color: .green
    ),
    InvitationExample(
      id: 3, name: "Luis", status: "Cancelada", detail: "La invitación ya no está activa.",
      symbol: "xmark.circle.fill", color: .secondary
    ),
  ]

  var body: some View {
    InvitationList(isExample: true) {
      VStack(alignment: .leading, spacing: 4) {
        DreamFieldLabel(title: "Estados de ejemplo")
        ForEach(invitations) { invitation in
          InvitationStatusRow(
            name: invitation.name, status: invitation.status, detail: invitation.detail,
            symbol: invitation.symbol, color: invitation.color
          )
          Button("Eliminar", systemImage: "trash", role: .destructive) {
            selectedInvitation = invitation
            showingDeleteConfirmation = true
          }
          .dreamFont(14.5, .bold)
          .foregroundStyle(Palette.red)
          .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
        }
      }
      .dreamCard(padding: 14)
    } secondary: {
      DreamCaption("Son ejemplos: no representan invitaciones enviadas ni personas vinculadas.")
    }
    .alert("¿Eliminar invitación?", isPresented: $showingDeleteConfirmation) {
      Button("Cancelar", role: .cancel) { selectedInvitation = nil }
      Button("Eliminar invitación", role: .destructive) {
        guard let selectedInvitation else { return }
        invitations.removeAll { $0.id == selectedInvitation.id }
        self.selectedInvitation = nil
        if invitations.isEmpty { dismiss() }
      }
    } message: {
      Text(verbatim: AppLanguage.format(
        "Se quitará la invitación de ejemplo de %@. No se modifica ninguna invitación real.",
        selectedInvitation?.name ?? AppLanguage.text("esta persona")))
    }
  }
}

struct InvitationStatusLink<Destination: View>: View {
  var tone = DreamButtonTone.lilac
  @ViewBuilder let destination: () -> Destination

  var body: some View {
    NavigationLink(destination: destination) {
      DreamButtonLabel("Ver invitaciones", systemImage: "envelope.fill", tone: tone)
    }
    .buttonStyle(DreamPressStyle())
  }
}

private struct InvitationList<Primary: View, Secondary: View>: View {
  let isExample: Bool
  var leading = DreamLeading.back
  @ViewBuilder let primary: () -> Primary
  @ViewBuilder let secondary: () -> Secondary

  var body: some View {
    DreamPage(
      title: Text("Invitaciones"),
      subtitle: Text(isExample ? "Así podrás consultar el estado de cada invitación."
        : "Consulta el estado de cada invitación."),
      leading: leading,
      banner: DreamBanner(
        title: Text("¡Ahorremos en familia!"),
        detail: Text("Invita a alguien a tener su propia alcancía."), art: .picture("💌")),
      primary: primary, secondary: secondary)
    .navigationTitle("Invitaciones")
  }
}

#if DEBUG || FAMILY_ICLOUD
  struct FamilyInvitationStatusView: View {
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    let isActive: () -> Bool

    @State private var showingInvitationForm = false
    @State private var toCancel: FamilySharingStore.InvitationParticipant?
    @State private var result: String?
    @State private var summary: FamilySharingStore.InvitationSummary?
    @State private var refreshing = false

    private var canView: Bool {
      family.isOwner && isActive() && store.accountLedgerKey != nil
        && store.closingFamilyID != family.familyID
    }

    var body: some View {
      InvitationList(isExample: false) {
        VStack(alignment: .leading, spacing: 4) {
          DreamFieldLabel(title: "Estado de las invitaciones")
          if canView {
            switch summary ?? store.cachedInvitations(in: family) {
            case .participants(let participants):
              let pendingCount = participants.filter { $0.status == .pending }.count
              ForEach(participants) { participant in
                row(for: participant)
                if participant.status == .pending, !store.isBusy, !refreshing,
                  participant.recipient != nil || pendingCount == 1 || participant.isOneTimeLink
                {
                  Button("Cancelar invitación", systemImage: "trash", role: .destructive) {
                    toCancel = participant
                  }
                  .dreamFont(14.5, .bold)
                  .foregroundStyle(Palette.red)
                  .frame(maxWidth: .infinity, minHeight: 44, alignment: .trailing)
                }
              }
            case .empty:
              Text("Todavía no hay invitaciones.").dreamFont(15.5)
            case .unavailable:
              Text("No pudimos consultar las invitaciones. Desliza hacia abajo para reintentar.")
                .dreamFont(15.5).foregroundStyle(Palette.muted)
            case nil:
              ProgressView("Consultando iCloud…").frame(maxWidth: .infinity, minHeight: 48)
            }
          } else {
            Text("El acceso a la familia está pendiente de confirmación.")
              .dreamFont(15.5).foregroundStyle(Palette.muted)
          }
          if let result { DreamCaption(verbatim: result) }
        }
        .dreamCard(padding: 14)
      } secondary: {
        if canView {
          Button { showingInvitationForm = true } label: {
            DreamButtonLabel("Invitar a una persona", systemImage: "person.badge.plus")
          }
          .buttonStyle(DreamPressStyle())
          .disabled(store.isBusy)
        }
      }
      .task(id: canView) {
        if canView {
          await refresh()
        } else {
          summary = nil
        }
      }
      .refreshable { await refresh() }
      .sheet(isPresented: $showingInvitationForm) {
        FamilyInvitationEmailView(store: store, membership: family) {
          showingInvitationForm = false
          Task { await refresh() }
        }
      }
      .alert(
        "¿Cancelar esta invitación?",
        isPresented: Binding(get: { toCancel != nil }, set: { if !$0 { toCancel = nil } }),
        presenting: toCancel
      ) { invitation in
        Button("Volver", role: .cancel) {}
        Button("Cancelar invitación", role: .destructive) {
          Task {
            guard canView, !store.isBusy else {
              result = "Vuelve a comprobar el acceso antes de cancelar."
              return
            }
            if await store.cancelPendingInvitation(invitation, in: family) {
              result = nil
              summary = store.cachedInvitations(in: family)
            } else {
              result = store.status
              await refresh()
            }
          }
        }
      } message: { invitation in
        Text("iCloud retirará la invitación pendiente de «\(invitation.title)».")
      }
    }

    private func refresh() async {
      guard canView, !refreshing else { return }
      refreshing = true
      defer { refreshing = false }
      let updated = await store.refreshInvitations(in: family)
      guard !Task.isCancelled, canView else { return }
      summary = updated
    }

    private func row(for participant: FamilySharingStore.InvitationParticipant) -> InvitationStatusRow {
      let status: String
      let detail: String
      let symbol: String
      let color: Color
      switch participant.status {
      case .pending:
        (status, detail, symbol, color) =
          ("Pendiente", "Todavía no ha sido aceptada.", "clock.fill", .orange)
      case .accepted:
        (status, detail, symbol, color) =
          ("Aceptada", "La persona aceptó la invitación.", "checkmark.circle.fill", .green)
      case .removed:
        (status, detail, symbol, color) =
          ("Cancelada", "La invitación ya no está activa.", "xmark.circle.fill", .secondary)
      case .unknown:
        (status, detail, symbol, color) =
          ("Estado sin confirmar", "iCloud todavía no informa el estado.", "questionmark.circle", .secondary)
      }
      return InvitationStatusRow(
        name: participant.title, status: status, detail: detail, symbol: symbol, color: color)
    }
  }
#endif

private struct InvitationExample: Identifiable {
  let id: Int
  let name: String
  let status: String
  let detail: String
  let symbol: String
  let color: Color
}

private struct InvitationStatusRow: View {
  let name: String
  let status: String
  let detail: String
  let symbol: String
  let color: Color

  private var tile: DreamTileColor {
    switch status {
    case "Pendiente": .sun
    case "Aceptada": .green
    default: .lilac
    }
  }

  var body: some View {
    DreamRow(
      // Un correo largo se parte antes de la arroba.
      title: Text(verbatim: name.replacingOccurrences(of: "@", with: "\u{200B}@")), detail: Text(verbatim: AppLanguage.text(detail))
    ) {
      DreamTile(systemImage: symbol.replacingOccurrences(of: ".circle.fill", with: ""), color: tile)
    } trailing: {
      Text(verbatim: AppLanguage.text(status)).dreamFont(13, .bold, relativeTo: .caption)
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(status == "Pendiente" ? Palette.sun : (status == "Aceptada" ? Palette.mint : Palette.lilac), in: Capsule())
    }
  }
}

struct InvitationStatusView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { InvitationStatusView() }
  }
}
