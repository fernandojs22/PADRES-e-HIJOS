// Modo sencillo del administrador: pantalla anterior al diseño infantil.
#if DEBUG || FAMILY_ICLOUD
import SwiftUI

  struct ClassicFamilyLedgerSyncView: View {
    let sync: FamilyLedgerSync
    let family: FamilySharingStore.Membership
    @Binding var portraitStatus: String
    let catalogState: FamilyBankCatalogState
    @State private var discardingRejected = false
    @State private var discardError: String?
    let refresh: () async -> Void

    var body: some View {
      Form {
        Section("Estado de la alcancía personal") {
          if sync.checkingManually || sync.resetting {
            ProgressView("Comprobando con iCloud…")
          } else {
            LabeledContent("Estado", value: AppLanguage.text(sync.phase.title))
          }
          if case .current(let date) = sync.phase {
            LabeledContent("Última comprobación") { Text(date, style: .time) }
          }
          #if DEBUG
            if case .current = sync.phase, let count = sync.synchronizedGoalCount {
              LabeledContent(family.isOwner ? "Metas publicadas" : "Metas recibidas") {
                Text(count, format: .number)
              }
            }
            if let detail = sync.detail { Text(verbatim: AppLanguage.text(detail)).foregroundStyle(.secondary) }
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
          #endif
          Button("Comprobar ahora") { Task { await refresh() } }
            .disabled(sync.checkingManually || sync.resetting)
        }

        #if DEBUG
          Section("Foto de perfil") {
            Text(verbatim: AppLanguage.text(
              family.isOwner ? (catalogState.snapshot.portraitStatus ?? "Aún no se han comprobado las fotos.") : portraitStatus))
          }
        #endif
        if !catalogState.pending.isEmpty || catalogState.issue != nil {
          Section("Cambios pendientes") {
            if !catalogState.pending.isEmpty {
              LabeledContent("Guardados en este iPhone", value: "\(catalogState.pending.count)")
            }
            if let issue = catalogState.issue { Text(verbatim: AppLanguage.text(issue)).foregroundStyle(.secondary) }
            if catalogState.hasDiscardableChanges {
              Button("Descartar cambios rechazados", role: .destructive) {
                discardingRejected = true
              }
              .disabled(catalogState.busy)
            }
            if let discardError { Text(discardError).foregroundStyle(.secondary) }
          }
        }
        Section {
          Text("La alcancía personal se vincula automáticamente al confirmar la membresía.")
            .foregroundStyle(.secondary)
        }
      }
      .navigationTitle("Sincronización")
      .confirmationDialog("¿Descartar los cambios rechazados?", isPresented: $discardingRejected) {
        Button("Descartar cambios", role: .destructive) {
          do {
            try catalogState.discardRejectedChanges()
            discardError = nil
          } catch {
            discardError = error.localizedDescription
          }
        }
      } message: {
        Text("Se retirarán los cambios rechazados y los anteriores al reinicio de la familia.")
      }
      .task { await refresh() }
    }
  }
#endif
