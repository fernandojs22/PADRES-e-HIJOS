#if DEBUG
  import SwiftUI

  struct FamilyLedgerSyncView: View {
    let sync: FamilyLedgerSync
    let family: FamilySharingStore.Membership
    let store: FamilySharingStore
    let refresh: () async -> Void
    let link: (FamilySharingStore.ConfirmedMember) async -> Void

    @State private var members: [FamilySharingStore.ConfirmedMember] = []
    @State private var selection: FamilySharingStore.ConfirmedMember?
    @State private var isLoading = false
    @State private var failedToLoad = false

    var body: some View {
      Form {
        Section("Estado de la alcancía personal") {
          if sync.checkingManually || sync.linking || sync.resetting {
            ProgressView("Comprobando con iCloud…")
          } else {
            LabeledContent("Estado", value: sync.phase.title)
          }
          if case .current(let date) = sync.phase {
            LabeledContent("Última comprobación") { Text(date, style: .time) }
            if let count = sync.synchronizedGoalCount {
              LabeledContent(family.isOwner ? "Metas publicadas de Xavier" : "Metas recibidas") {
                Text(count, format: .number)
              }
            }
          }
          if let detail = sync.detail { Text(detail).foregroundStyle(.secondary) }
          if let count = sync.memberGoalCount {
            LabeledContent(family.isOwner ? "Metas recibidas de Xavier" : "Metas enviadas") {
              Text(count, format: .number)
            }
          }
          if let balance = sync.publishedBalance {
            LabeledContent("Saldo del historial en iCloud", value: MovementWorkspace.amount(balance))
          }
          if let spending = sync.memberLocalSpending, spending > 0 {
            LabeledContent("Gastos solo en este iPhone", value: MovementWorkspace.amount(spending))
          }
          Button("Comprobar ahora") { Task { await refresh() } }
            .disabled(sync.checkingManually || sync.linking || sync.resetting)
        }

        if family.isOwner {
          Section {
            if isLoading {
              ProgressView("Consultando miembros…")
            } else if failedToLoad {
              Button("Volver a consultar los miembros") { Task { await loadMembers() } }
            } else if members.isEmpty {
              Text("Todavía no hay miembros confirmados.")
            } else {
              ForEach(members) { member in
                Button(member.name, systemImage: "person.crop.circle") { selection = member }
                  .disabled(
                    sync.linking || sync.checkingManually || sync.resetting || sync.resetPending)
              }
            }
          } header: {
            Text("Vincular la alcancía de Xavier")
          } footer: {
            Text("Selecciona la cuenta que recibirá los movimientos y las metas de la alcancía.")
          }
        }
        Section {
          Text("El historial es de consulta. Las metas nuevas del miembro viajan por su buzón.")
            .foregroundStyle(.secondary)
        }
      }
      .navigationTitle("Sincronización")
      .task {
        await refresh()
        if family.isOwner { await loadMembers() }
      }
      .alert(
        "¿Vincular la alcancía de Xavier?",
        isPresented: Binding(get: { selection != nil }, set: { if !$0 { selection = nil } }),
        presenting: selection
      ) { member in
        Button("Cancelar", role: .cancel) {}
        Button("Vincular") { Task { await link(member) } }
      } message: { member in
        Text("\(member.name) recibirá los movimientos y las metas de esta alcancía en su iPhone.")
      }
    }

    private func loadMembers() async {
      isLoading = true
      defer { isLoading = false }
      do {
        members = try await store.confirmedMembers(in: family)
        failedToLoad = false
      } catch {
        failedToLoad = true
      }
    }
  }
#endif
