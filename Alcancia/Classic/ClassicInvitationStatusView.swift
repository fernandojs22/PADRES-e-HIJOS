// Modo sencillo del administrador: pantalla anterior al diseño infantil.
#if DEBUG || FAMILY_ICLOUD
import SwiftUI

struct ClassicInvitationStatusView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var selectedInvitation: ClassicInvitationExample?
  @State private var showingDeleteConfirmation = false
  @State private var invitations: [ClassicInvitationExample] = [
    ClassicInvitationExample(
      id: 1, name: "María", status: "Pendiente", detail: "Todavía no ha sido aceptada.",
      symbol: "clock.fill", color: .orange
    ),
    ClassicInvitationExample(
      id: 2, name: "Alex", status: "Aceptada", detail: "La persona aceptó la invitación.",
      symbol: "checkmark.circle.fill", color: .green
    ),
    ClassicInvitationExample(
      id: 3, name: "Luis", status: "Cancelada", detail: "La invitación ya no está activa.",
      symbol: "xmark.circle.fill", color: .secondary
    ),
  ]

  var body: some View {
    ClassicInvitationList(isExample: true) {
      Section {
        ForEach(invitations) { invitation in
          ClassicInvitationStatusRow(
            name: invitation.name, status: invitation.status, detail: invitation.detail,
            symbol: invitation.symbol, color: invitation.color
          )
          .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
              selectedInvitation = invitation
              showingDeleteConfirmation = true
            } label: {
              Label("Eliminar", systemImage: "trash")
            }
          }
        }
      } header: {
        Text("Estados de ejemplo")
      } footer: {
        Text("Son ejemplos: no representan invitaciones enviadas ni personas vinculadas.")
      }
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

struct ClassicInvitationStatusLink<Destination: View>: View {
  @ViewBuilder let destination: () -> Destination

  var body: some View {
    NavigationLink(destination: destination) {
      Label("Ver invitaciones", systemImage: "envelope.badge")
        .font(.headline)
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(Color.blue.opacity(0.10), in: RoundedRectangle(cornerRadius: 18))
    }
  }
}

private struct ClassicInvitationList<Content: View>: View {
  let isExample: Bool
  @ViewBuilder let content: () -> Content

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text(isExample ? "Invitaciones de ejemplo" : "Invitaciones de la familia").font(.headline)
            Text(isExample ? "Así podrás consultar el estado de cada invitación."
              : "Consulta el estado de cada invitación.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "envelope.open.fill")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      content()
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Invitaciones")
    .navigationBarTitleDisplayMode(.inline)
  }
}

  struct ClassicFamilyInvitationStatusView: View {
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
      ClassicInvitationList(isExample: false) {
        Section("Estado de las invitaciones") {
          if canView {
            switch summary ?? store.cachedInvitations(in: family) {
            case .participants(let participants):
              let pendingCount = participants.filter { $0.status == .pending }.count
              ForEach(participants) { participant in
                row(for: participant)
                  .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    if participant.status == .pending, !store.isBusy, !refreshing,
                      participant.recipient != nil || pendingCount == 1 || participant.isOneTimeLink
                    {
                      Button("Eliminar", systemImage: "trash", role: .destructive) {
                        toCancel = participant
                      }
                    }
                  }
              }
            case .empty:
              Text("Todavía no hay invitaciones.")
            case .unavailable:
              Text("No pudimos consultar las invitaciones. Desliza hacia abajo para reintentar.")
                .foregroundStyle(.secondary)
            case nil:
              ProgressView("Consultando iCloud…")
            }
          } else {
            Text("El acceso a la familia está pendiente de confirmación.")
              .foregroundStyle(.secondary)
          }
          if let result { Text(result).font(.footnote).foregroundStyle(.secondary) }
        }
        if canView {
          Section {
            Button { showingInvitationForm = true } label: {
              Label("Invitar a una persona", systemImage: "person.badge.plus")
            }
            .buttonStyle(ClassicPrimaryActionButtonStyle())
            .listRowBackground(Color.clear)
            .disabled(store.isBusy)
          }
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
        ClassicFamilyInvitationEmailView(store: store, membership: family) {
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

    private func row(for participant: FamilySharingStore.InvitationParticipant) -> ClassicInvitationStatusRow {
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
      return ClassicInvitationStatusRow(
        name: participant.title, status: status, detail: detail, symbol: symbol, color: color)
    }
  }

private struct ClassicInvitationExample: Identifiable {
  let id: Int
  let name: String
  let status: String
  let detail: String
  let symbol: String
  let color: Color
}

private struct ClassicInvitationStatusRow: View {
  let name: String
  let status: String
  let detail: String
  let symbol: String
  let color: Color

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      Image(systemName: symbol)
        .foregroundStyle(color)
        .font(.title3)
        .frame(width: 32, height: 32)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(name).font(.headline)
        Text(verbatim: AppLanguage.text(status)).font(.subheadline.weight(.semibold)).foregroundStyle(color)
        Text(verbatim: AppLanguage.text(detail)).font(.footnote).foregroundStyle(.secondary)
      }
    }
    .padding(.vertical, 6)
    .accessibilityElement(children: .combine)
  }
}
#endif
