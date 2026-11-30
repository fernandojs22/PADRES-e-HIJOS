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
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Invitaciones de ejemplo").font(.headline)
            Text("Así podrás consultar el estado de cada invitación.")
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

      Section {
        ForEach(invitations) { invitation in
          InvitationExampleRow(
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
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Invitaciones")
    .navigationBarTitleDisplayMode(.inline)
    .alert("¿Eliminar invitación?", isPresented: $showingDeleteConfirmation) {
      Button("Cancelar", role: .cancel) { selectedInvitation = nil }
      Button("Eliminar invitación", role: .destructive) {
        guard let selectedInvitation else { return }
        invitations.removeAll { $0.id == selectedInvitation.id }
        self.selectedInvitation = nil
        if invitations.isEmpty { dismiss() }
      }
    } message: {
      Text(
        "Se quitará la invitación de ejemplo de \(selectedInvitation?.name ?? "esta persona"). "
          + "No se modifica ninguna invitación real."
      )
    }
  }
}

private struct InvitationExample: Identifiable {
  let id: Int
  let name: String
  let status: String
  let detail: String
  let symbol: String
  let color: Color
}

private struct InvitationExampleRow: View {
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
        Text(status).font(.subheadline.weight(.semibold)).foregroundStyle(color)
        Text(detail).font(.footnote).foregroundStyle(.secondary)
      }
    }
    .padding(.vertical, 6)
    .accessibilityElement(children: .combine)
  }
}

struct InvitationStatusView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { InvitationStatusView() }
  }
}
