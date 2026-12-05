#if DEBUG
  import CloudKit
  import SwiftUI

  struct FamilyAccessView: View {
    enum Mode {
      case administrator
      case invitation
      case recovery

      var title: String {
        switch self {
        case .administrator: return "Comenzar"
        case .invitation: return "Tengo una invitación"
        case .recovery: return "Recuperar acceso"
        }
      }
    }

    let store: FamilySharingStore
    let mode: Mode

    var body: some View {
      Form {
        Section {
          switch mode {
          case .administrator:
            Text("Crea una familia de prueba en iCloud. Podrás invitar a alguien desde tu iPhone.")
            Button("Crear familia de prueba") {
              Task { await store.createFamily() }
            }
          case .invitation:
            Text("Abre el enlace privado que te enviaron en Mensajes o Mail en este iPhone.")
            Text("Si ya aceptaste la invitación, puedes volver a comprobar tu acceso aquí.")
              .foregroundStyle(.secondary)
          case .recovery:
            Text(
              "Usa la misma cuenta de iCloud con la que creaste tu familia o aceptaste la invitación."
            )
          }
          Button("Comprobar mi acceso") {
            Task { await store.refresh() }
          }
        }
        .disabled(store.isBusy)

        Section("Estado de iCloud") {
          if store.isBusy {
            ProgressView("Esperando a iCloud")
          } else {
            Text(store.status)
          }
        }

        if !store.memberships.isEmpty {
          Section("Familias de prueba") {
            ForEach(store.memberships) { membership in
              NavigationLink {
                FamilyProfileView(store: store, membership: membership)
              } label: {
                Label(
                  membership.isOwner ? "Mi familia · Administrador" : "Familia invitada · Miembro",
                  systemImage: membership.isOwner ? "person.badge.key" : "person.2"
                )
              }
            }
          }
        }
      }
      .navigationTitle(mode.title)
      .navigationBarTitleDisplayMode(.inline)
    }
  }

  private struct FamilyProfileView: View {
    let store: FamilySharingStore
    let membership: FamilySharingStore.Membership
    @State private var showingSharing = false
    @State private var shareFailed = false

    private var isConfirmed: Bool {
      !store.isBusy
        && store.memberships.contains {
          $0.id == membership.id && $0.familyID == membership.familyID
            && $0.isOwner == membership.isOwner
        }
    }

    var body: some View {
      Form {
        Section("Mi acceso") {
          if isConfirmed {
            LabeledContent("Rol", value: membership.isOwner ? "Administrador" : "Miembro")
            LabeledContent("Familia", value: "Familia de prueba")
            if !membership.isOwner {
              Label("Solo lectura", systemImage: "eye")
            }
          } else {
            Text("Acceso pendiente de confirmar.")
          }
        }
        if isConfirmed && membership.isOwner {
          Section("Invitaciones") {
            Button("Invitar a una persona") { openSharing(create: true) }
            Button("Ver o retirar invitaciones") { openSharing(create: false) }
            Text(
              "Apple te permitirá elegir a la persona invitada. El acceso es privado y de solo lectura."
            )
            .foregroundStyle(.secondary)
          }
        }
        Section("Estado de iCloud") {
          if store.isBusy {
            ProgressView("Esperando a iCloud")
          } else {
            Text(store.status)
          }
          Button("Volver a comprobar") {
            Task { await store.refresh() }
          }
          .disabled(store.isBusy)
        }
      }
      .navigationTitle("Mi perfil")
      .navigationBarTitleDisplayMode(.inline)
      .sheet(
        isPresented: $showingSharing,
        onDismiss: {
          Task { await store.finishSharing(failed: shareFailed) }
        },
        content: {
          if let share = store.share {
            CloudShareController(share: share, container: store.container) {
              shareFailed = true
              showingSharing = false
            }
          }
        }
      )
    }

    private func openSharing(create: Bool) {
      Task {
        shareFailed = false
        await store.prepareShare(create: create)
        showingSharing = store.share != nil
      }
    }
  }

  struct FamilyInvitationView: View {
    let store: FamilySharingStore
    let invitation: FamilySharingStore.Invitation

    var body: some View {
      NavigationStack {
        Form {
          Section {
            if store.confirmedInvitation == invitation.id && !store.isBusy {
              Label("¡Listo! Ya puedes ver la familia de prueba.", systemImage: "checkmark.circle")
              Button("Entendido") { store.invitation = nil }
            } else {
              Text("Puedes aceptar el acceso de solo lectura a una familia de prueba.")
              Button("Aceptar invitación") {
                Task { await store.accept(invitation) }
              }
              .disabled(store.isBusy)
            }
            if store.isBusy {
              ProgressView("Esperando a iCloud")
            } else {
              Text(store.status)
            }
          }
        }
        .navigationTitle("Invitación privada")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cerrar") { store.invitation = nil }
              .disabled(store.isBusy)
          }
        }
      }
      .interactiveDismissDisabled(store.isBusy)
    }
  }
#endif
