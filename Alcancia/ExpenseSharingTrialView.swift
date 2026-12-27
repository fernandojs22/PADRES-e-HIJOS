#if DEBUG
  import CloudKit
  import SwiftUI

  struct ExpenseSharingTrialView: View {
    let store: FamilySharingStore
    var family: FamilySharingStore.Membership?
    var invitedFamilyID: UUID?
    @State private var members: [FamilySharingStore.ConfirmedMember] = []
    @State private var hasTrialAccess = false
    @State private var status = "Usa únicamente los datos ficticios de esta pantalla."
    @State private var isBusy = false

    var body: some View {
      Form {
        if let family, family.isOwner {
          Section("Miembros de esta familia") {
            ForEach(members) { member in
              Button {
                run {
                  try await ExpenseSharingTrial.prepareAccess(
                    for: member.id, in: family, store: store)
                  return AppLanguage.format(
                    "%@ puede activar el acceso a gastos al abrir su familia.", member.name)
                }
              } label: {
                Label(member.name, systemImage: "person.circle")
              }
              .accessibilityHint("Prepara el acceso de este miembro al buzón y al historial")
            }
            Button("Actualizar miembros") { loadMembers(for: family) }
          }
          Section("Confirmación") {
            Button("Confirmar gasto ficticio") {
              run { try await ExpenseSharingTrial.confirm(in: store, family: family) }
            }
          }
        } else if family == nil || hasTrialAccess {
          Section("Acceso del miembro") {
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
          }
        } else if let family {
          Button("Comprobar acceso") { checkAccess(for: family) }
        }
        Section("Resultado") {
          if isBusy {
            ProgressView("Esperando a iCloud")
          } else {
            Text(verbatim: AppLanguage.text(status))
          }
        }
      }
      .disabled(isBusy)
      .navigationTitle("Acceso a gastos")
      .navigationBarTitleDisplayMode(.inline)
      .task {
        if let family {
          if family.isOwner {
            loadMembers(for: family)
          } else {
            checkAccess(for: family)
          }
        }
      }
    }

    private func loadMembers(for family: FamilySharingStore.Membership) {
      run {
        members = []
        members = try await store.confirmedMembers(in: family)
        return members.isEmpty
          ? "Aún no hay miembros confirmados disponibles."
          : "Elige un miembro para habilitar su acceso a gastos."
      }
    }

    private func checkAccess(for family: FamilySharingStore.Membership) {
      run {
        hasTrialAccess = try await ExpenseSharingTrial.activateAccess(for: family, in: store)
        return hasTrialAccess
          ? "El acceso a gastos está listo."
          : "El administrador todavía debe habilitar tu acceso a gastos."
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
              Button("Abrir acceso") {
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
                    status = "Acceso confirmado por iCloud."
                  } catch {
                    status = ExpenseSharingTrial.message(for: error)
                  }
                }
              }
            }
            if isBusy {
              ProgressView("Esperando a iCloud")
            } else if !status.isEmpty {
              Text(verbatim: AppLanguage.text(status))
            }
          }
        }
        .disabled(isBusy)
        .navigationTitle("Invitación de acceso")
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
