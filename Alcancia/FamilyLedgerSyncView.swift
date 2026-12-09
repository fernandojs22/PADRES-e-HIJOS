#if DEBUG
  import SwiftUI

  struct FamilyLedgerSyncView: View {
    let sync: FamilyLedgerSync
    let family: FamilySharingStore.Membership
    @Binding var portraitStatus: String
    let catalogState: FamilyBankCatalogState
    let refresh: () async -> Void

    var body: some View {
      Form {
        Section("Estado de la alcancía personal") {
          if sync.checkingManually || sync.resetting {
            ProgressView("Comprobando con iCloud…")
          } else {
            LabeledContent("Estado", value: sync.phase.title)
          }
          if case .current(let date) = sync.phase {
            LabeledContent("Última comprobación") { Text(date, style: .time) }
            if let count = sync.synchronizedGoalCount {
              LabeledContent(family.isOwner ? "Metas publicadas" : "Metas recibidas") {
                Text(count, format: .number)
              }
            }
          }
          if let detail = sync.detail { Text(detail).foregroundStyle(.secondary) }
          if let count = sync.memberGoalCount {
            LabeledContent(family.isOwner ? "Metas recibidas del miembro" : "Metas enviadas") {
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
            .disabled(sync.checkingManually || sync.resetting)
        }

        Section("Foto de perfil") {
          Text(family.isOwner ? (catalogState.snapshot.portraitStatus ?? "Aún no se han comprobado las fotos.") : portraitStatus)
        }
        Section {
          Text("La alcancía personal se vincula automáticamente al confirmar la membresía.")
            .foregroundStyle(.secondary)
        }
      }
      .navigationTitle("Sincronización")
      .task { await refresh() }
    }
  }
#endif
