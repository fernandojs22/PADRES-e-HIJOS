#if DEBUG || FAMILY_ICLOUD
  import SwiftUI

  struct FamilyLedgerSyncView: View {
    let sync: FamilyLedgerSync
    let family: FamilySharingStore.Membership
    @Binding var portraitStatus: String
    let catalogState: FamilyBankCatalogState
    @State private var discardingRejected = false
    @State private var discardError: String?
    let refresh: () async -> Void

    private var checking: Bool { sync.checkingManually || sync.resetting }

    private var isCurrent: Bool {
      if case .current = sync.phase { return true }
      return false
    }

    private var checkedAt: Text {
      if case .current(let date) = sync.phase {
        return Text("Última comprobación: \(date, style: .time)")
      }
      return Text("Toca Comprobar ahora para revisar iCloud.")
    }

    var body: some View {
      DreamPage(
        title: Text("Sincronización"), subtitle: Text("Así van tus cambios en iCloud."),
        banner: DreamBanner(
          title: Text(verbatim: AppLanguage.text(sync.phase.title)), detail: checkedAt,
          art: .picture(isCurrent ? "✅" : "☁️"))
      ) {
        VStack(spacing: 10) {
          DreamRow(
            title: Text("Estado de la alcancía personal"),
            detail: checking
              ? Text("Comprobando con iCloud…")
              : Text(verbatim: AppLanguage.text(sync.phase.title))
          ) {
            if checking {
              ProgressView().frame(width: 42, height: 42)
            } else {
              DreamTile(
                systemImage: isCurrent ? "checkmark" : "icloud.fill",
                color: isCurrent ? .green : .teal)
            }
          }
          Button {
            Task { await refresh() }
          } label: {
            DreamButtonLabel("Comprobar ahora", systemImage: "arrow.clockwise", tone: .blue)
          }
          .buttonStyle(DreamPressStyle())
          .disabled(checking)
        }
        .dreamCard(padding: 12)
        DreamCaption("La alcancía personal se vincula automáticamente al confirmar la membresía.")
      } secondary: {
        if !catalogState.pending.isEmpty || catalogState.issue != nil {
          VStack(spacing: 10) {
            DreamRow(
              title: Text("Cambios pendientes"),
              detail: catalogState.pending.isEmpty
                ? nil : Text(isPadDevice ? "Guardados en este iPad" : "Guardados en este iPhone")
            ) {
              DreamTile(systemImage: "clock", color: .sun)
            } trailing: {
              if !catalogState.pending.isEmpty {
                Text(catalogState.pending.count, format: .number).dreamFont(26, .heavy)
              }
            }
            if let issue = catalogState.issue { DreamCaption(verbatim: AppLanguage.text(issue)) }
            if catalogState.hasDiscardableChanges {
              Button(role: .destructive) {
                discardingRejected = true
              } label: {
                DreamButtonLabel("Descartar cambios rechazados", tone: .destructive)
              }
              .buttonStyle(DreamPressStyle())
              .disabled(catalogState.busy)
            }
            if let discardError { DreamCaption(verbatim: discardError) }
          }
          .dreamCard(padding: 12)
        }
        #if DEBUG
          VStack(alignment: .leading, spacing: 6) {
            DreamFieldLabel(title: "Foto de perfil")
            Text(verbatim: AppLanguage.text(
              family.isOwner ? (catalogState.snapshot.portraitStatus ?? "Aún no se han comprobado las fotos.") : portraitStatus))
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
          }
          .dreamFont(14, relativeTo: .footnote)
          .dreamCard(padding: 14)
        #endif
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
