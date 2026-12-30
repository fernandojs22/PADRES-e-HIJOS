// Modo sencillo del administrador: pantalla anterior al diseño infantil.
#if DEBUG || FAMILY_ICLOUD
import CloudKit
import SwiftData
import SwiftUI

  private func familyAccessLabel(for family: FamilySharingStore.Membership) -> some View {
    let reference = String(family.familyID.uuidString.prefix(8))
    let name = family.familyName ?? family.ownerDisplayName?.trimmingCharacters(in: .whitespacesAndNewlines)
    return Label {
      VStack(alignment: .leading, spacing: 3) {
        Text(family.isOwner ? "Mi familia · Administrador" : "Familia invitada · Miembro")
        Text(name.flatMap { $0.isEmpty ? nil : $0 }.map { "\($0) · \(reference)" } ?? reference)
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    } icon: {
      Image(systemName: family.isOwner ? "person.badge.key" : "person.2")
    }
  }

  struct ClassicFamilyProfileView: View {
    let store: FamilySharingStore
    let membership: FamilySharingStore.Membership
    let onExit: () -> Void
    let manageMembers: () -> AnyView
    @State private var confirmingClose = false
    @State private var showingClosed = false
    @State private var closing = false

    private var isConfirmed: Bool {
      !store.isBusy && store.memberships.contains(membership)
    }

    private var isClosing: Bool {
      membership.isOwner && store.closingFamilyID == membership.familyID
    }

    var body: some View {
      Form {
        Section("Mi acceso") {
          if isConfirmed {
            LabeledContent("Rol", value: membership.isOwner ? "Administrador" : "Miembro")
            LabeledContent("Familia", value: membership.familyName ?? "Familia")
            if !membership.isOwner {
              Label("Solo lectura", systemImage: "eye")
            }
          } else {
            Text(store.isBusy ? "Comprobando acceso…" : "Acceso sin confirmar.")
          }
        }
        memberManagement
        Section("Estado de iCloud") {
          if store.isBusy {
            ProgressView("Esperando a iCloud")
          } else {
            Text(verbatim: AppLanguage.text(store.status))
          }
          Button("Volver a comprobar") {
            Task { await store.refresh() }
          }
          .disabled(store.isBusy)
        }
        if membership.isOwner && (isConfirmed || (isClosing && !store.isBusy)) {
          Section {
            if isClosing {
              Button("Completar cierre", role: .destructive) {
                Task { await closeFamily() }
              }
            } else {
              Button("Cerrar familia", role: .destructive) {
                confirmingClose = true
              }
            }
          }
        }
      }
      .navigationTitle(membership.isOwner ? "Mi familia" : "Familia invitada")
      .navigationBarTitleDisplayMode(.inline)
      .navigationBarBackButtonHidden(closing)
      .overlay { if closing { FamilyActionProgress("Cerrando tu familia…") } }
      .alert("¿Cerrar tu familia?", isPresented: $confirmingClose) {
        Button("Volver", role: .cancel) {}
        Button("Cerrar familia", role: .destructive) {
          Task { await closeFamily() }
        }
      } message: {
        Text("Se archivará tu familia propia y se retirará el acceso a la familia y a sus alcancías. Podrás seguir entrando a las familias que te hayan invitado.")
      }
      .alert("Familia cerrada", isPresented: $showingClosed) {
        Button("Entendido", action: onExit)
      }
    }

    private func closeFamily() async {
      guard !closing else { return }
      closing = true
      defer { closing = false }
      let succeeded = await store.closeFamily(membership)
      AppLanguage.resetAfterClosingFamily(succeeded: succeeded)
      showingClosed = succeeded
    }

    @ViewBuilder
    private var memberManagement: some View {
      if isConfirmed && membership.isOwner && !isClosing {
        Section {
          NavigationLink {
            manageMembers()
          } label: {
            Label("Miembros y alcancías", systemImage: "person.2")
          }
        }
      }
    }
  }
#endif
