#if DEBUG
  import CloudKit
  import SwiftUI

  struct ExpenseSharingTrialView: View {
    let store: FamilySharingStore
    var family: FamilySharingStore.Membership?
    var invitedFamilyID: UUID?
    @State private var members: [FamilySharingStore.ExpenseTrialMember] = []
    @State private var selectedMember: FamilySharingStore.ExpenseTrialMember?
    @State private var links: [ExpenseSharingTrial.PreparedLink] = []
    @State private var status = "Usa únicamente los datos ficticios de esta pantalla."
    @State private var isBusy = false

    var body: some View {
      Form {
        if let family, family.isOwner {
          Section("Miembros de esta familia") {
            ForEach(members) { member in
              Button {
                selectedMember = member
                links = []
                run {
                  links = try await ExpenseSharingTrial.prepareLinks(
                    for: member, in: family, store: store)
                  return "Ambos enlaces están listos para \(member.name)."
                }
              } label: {
                Label(member.name, systemImage: "person.circle")
              }
              .accessibilityHint("Prepara el acceso de este miembro al buzón y al historial")
            }
            Button("Actualizar miembros") { loadMembers(for: family) }
          }
          if let selectedMember, !links.isEmpty {
            Section {
              ForEach(links) { link in
                ShareLink(
                  item: link.url, message: Text("Te comparto el acceso a la prueba de gastos.")
                ) {
                  Label(link.id.title, systemImage: "square.and.arrow.up")
                }
              }
            } header: {
              Text("Compartir con \(selectedMember.name)")
            } footer: {
              Text("Envía los dos enlaces para que el miembro acepte ambos accesos.")
            }
          }
          Section("Confirmación") {
            Button("Confirmar gasto ficticio") {
              run { try await ExpenseSharingTrial.confirm(in: store, family: family) }
            }
          }
        } else {
          Section("Prueba del miembro") {
            Button("Enviar gasto ficticio") {
              run {
                try await ExpenseSharingTrial.send(
                  in: store, familyID: family?.familyID ?? invitedFamilyID)
              }
            }
            Button("Comprobar permiso del historial") {
              run {
                try await ExpenseSharingTrial.checkReadOnly(
                  in: store, familyID: family?.familyID ?? invitedFamilyID)
              }
            }
            Text("Primero abre y acepta los dos enlaces de prueba del administrador.")
              .foregroundStyle(.secondary)
          }
        }
        Section("Resultado") {
          if isBusy {
            ProgressView("Esperando a iCloud")
          } else {
            Text(status)
          }
        }
      }
      .disabled(isBusy)
      .navigationTitle("Prueba de gastos")
      .navigationBarTitleDisplayMode(.inline)
      .task {
        if let family, family.isOwner { loadMembers(for: family) }
      }
    }

    private func loadMembers(for family: FamilySharingStore.Membership) {
      run {
        members = []
        selectedMember = nil
        links = []
        members = try await store.expenseTrialMembers(in: family)
        return members.isEmpty
          ? "Aún no hay miembros confirmados disponibles para la prueba."
          : "Elige un miembro para preparar sus dos enlaces."
      }
    }

    private func run(_ operation: @escaping () async throws -> String) {
      guard !isBusy else { return }
      isBusy = true
      Task {
        defer { isBusy = false }
        do {
          status = try await operation()
        } catch {
          status = ExpenseSharingTrial.message(for: error)
        }
      }
    }
  }

  struct ExpenseTrialInvitationView: View {
    let trial: ExpenseSharingTrial
    let invitation: FamilySharingStore.Invitation
    let store: FamilySharingStore
    let onOpen: () -> Void
    @State private var isBusy = false
    @State private var isAccepted = false
    @State private var status = ""

    var body: some View {
      NavigationStack {
        Form {
          Section {
            Text(trial.title)
            if isAccepted {
              Button("Abrir prueba") {
                store.invitation = nil
                onOpen()
              }
            } else {
              Button("Aceptar invitación") {
                isBusy = true
                Task {
                  defer { isBusy = false }
                  do {
                    try await trial.accept(invitation.metadata, in: store)
                    isAccepted = true
                    status = "Acceso de prueba confirmado por iCloud."
                  } catch {
                    status = ExpenseSharingTrial.message(for: error)
                  }
                }
              }
            }
            if isBusy {
              ProgressView("Esperando a iCloud")
            } else if !status.isEmpty {
              Text(status)
            }
          }
        }
        .disabled(isBusy)
        .navigationTitle("Invitación de prueba")
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cerrar") { store.invitation = nil }
              .disabled(isBusy)
          }
        }
      }
      .interactiveDismissDisabled(isBusy)
    }
  }
#endif
