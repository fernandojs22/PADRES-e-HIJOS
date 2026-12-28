import SwiftUI

struct MovementDetailView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let date: String
  let author: String
  let credit: Bool
  var stored: MovementWorkspace.Entry?
  var readOnly = false
  @State private var showingDeleteExample = false
  @State private var showingEdit = false
  @State private var didCompleteEdit = false
  @State private var correctionError: String?
  @State private var correcting = false

  private var currentEntry: MovementWorkspace.Entry? {
    guard let stored else { return nil }
    return workspace?.historyEntries.first { $0.historyID == stored.historyID }
  }

  private var isReversed: Bool {
    guard let stored, let workspace else { return false }
    return workspace.historyEntries.contains { $0.bankID == stored.bankID && $0.reverses == stored.id }
  }

  private var canCorrect: Bool {
    guard !readOnly, let stored, workspace?.administrator == true else { return false }
    return stored.kind != .correction && !isReversed
  }

  private var editAction: ((UInt, String, Date?) async throws -> Void)? {
    guard canCorrect, let stored, let workspace else { return nil }
    return { amount, concept, date in try await workspace.correct(stored, amount, concept, date) }
  }

  private var correctionAmount: String {
    (credit ? "−" : "+") + amount.dropFirst()
  }

  var body: some View {
    Group {
      if stored == nil || currentEntry != nil {
        movementForm
      } else {
        DreamScreen(title: Text("Movimiento"), leading: .back) {
          ContentUnavailableView("Movimiento no disponible", systemImage: "doc.text.magnifyingglass")
        }
      }
    }
    .background(Palette.background.ignoresSafeArea())
    .navigationTitle("Movimiento")
    .navigationBarTitleDisplayMode(.inline)
  }

  private var symbol: String {
    DreamArtwork.movementSymbol(
      concept: title, credit: credit, correction: stored?.kind == .correction)
  }

  private var kindName: String {
    AppLanguage.text(stored?.kind.rawValue ?? (credit ? "Depósito" : "Gasto"))
  }

  private var details: some View {
    VStack(spacing: 0) {
      row("Alcancía", stored?.bankName ?? member.name, "star.fill", .sun)
      DreamDivider()
      row("Descripción", title, "tag.fill", .teal)
      DreamDivider()
      row("Fecha", AppLanguage.text(date), "calendar", .blue)
      DreamDivider()
      row("Autor", AppLanguage.text(author), "person.fill", .lilac)
      if currentEntry?.isPending == true {
        DreamDivider()
        DreamRow(title: Text("Pendiente de sincronizar")) {
          DreamTile(systemImage: "clock", color: .coral)
        }
      }
    }
    .dreamCard(padding: 12)
  }

  private func row(
    _ label: LocalizedStringKey, _ value: String, _ systemImage: String, _ color: DreamTileColor
  ) -> some View {
    DreamRow(title: Text(verbatim: value), detail: Text(label)) {
      DreamTile(systemImage: systemImage, color: color)
    }
  }

  private var movementForm: some View {
    DreamPage(
      title: Text("Movimiento"), subtitle: Text("Detalle del movimiento"),
      banner: DreamBanner(
        title: Text(verbatim: kindName), detail: Text(verbatim: title), art: .picture(symbol),
        amount: (amount, credit ? Palette.green : Palette.red))
    ) {
      details
      if stored != nil && workspace?.administrator != true {
        DreamNote(text: "Verde entra, rojo sale. Si algo no está bien, pide ayuda a tu administrador.")
      }
    } secondary: {
      actions
    }
    .sheet(
      isPresented: $showingEdit,
      onDismiss: {
        if didCompleteEdit {
          didCompleteEdit = false
          dismiss()
        }
      }
    ) {
      NavigationStack {
        EditMovementExampleView(
          title: title, amount: amount, credit: credit, minorUnits: stored?.minorUnits,
          movementDate: stored?.date == .distantPast ? nil : stored?.date,
          save: editAction
        ) {
          didCompleteEdit = true
          showingEdit = false
        }
      }
    }
    .alert(stored == nil ? "Eliminar movimiento" : "¿Registrar la corrección?",
      isPresented: $showingDeleteExample
    ) {
      if let stored, let workspace {
        Button("Volver", role: .cancel) {}
        Button("Confirmar") {
          Task {
            correcting = true
            defer { correcting = false }
            do {
              try await workspace.correct(stored, nil, nil, nil)
              dismiss()
            } catch {
              correctionError = error.localizedDescription
            }
          }
        }
      } else {
        Button("Entendido") { dismiss() }
      }
    } message: {
      Text(verbatim:
        AppLanguage.format(
          "Para anular este movimiento de %@, se registraría una corrección de %@. El original permanecería en el historial.\n\n",
          amount, correctionAmount)
          + AppLanguage.text(stored == nil ? "Es una demostración: no se eliminó ni se modificó nada."
            : "El ajuste se guarda en este dispositivo."))
    }
  }
}

extension MovementDetailView {
  @ViewBuilder
  fileprivate var actions: some View {
    if canCorrect {
      Button { showingEdit = true } label: {
        DreamButtonLabel("Editar movimiento", systemImage: "pencil")
      }
      .buttonStyle(DreamPressStyle())
      Button(role: .destructive) { showingDeleteExample = true } label: {
        DreamButtonLabel(
          "Anular movimiento", systemImage: "arrow.uturn.backward.circle", tone: .destructive)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(correcting)
      DreamCaption("Anular o cambiar el importe genera una corrección. El concepto y la fecha se pueden editar directamente.")
    } else if isReversed && !correcting && correctionError == nil {
      DreamStatusCard(
        title: Text("Movimiento compensado"),
        detail: Text("Este movimiento ya tiene un reverso. Si hay un reemplazo, puedes abrirlo desde el historial."),
        systemImage: "arrow.uturn.backward", color: .lilac)
    } else if stored?.kind == .correction {
      DreamStatusCard(
        title: Text("Reverso de un movimiento"), systemImage: "arrow.uturn.backward",
        color: .lilac)
    } else if stored == nil {
      Button { showingEdit = true } label: {
        DreamButtonLabel("Editar movimiento", systemImage: "pencil")
      }
      .buttonStyle(DreamPressStyle())
      Button { showingDeleteExample = true } label: {
        DreamButtonLabel("Eliminar movimiento", systemImage: "trash", tone: .destructive)
      }
      .buttonStyle(DreamPressStyle())
      DreamCaption("Para conservar el historial, los cambios se registrarán como correcciones.")
      DreamCaption("Demostración: no se guardará ninguna corrección ni cambiará el saldo.")
    }
    if correcting {
      DreamStatusCard(title: Text("Confirmando en iCloud…"), working: true)
    } else if let correctionError {
      DreamStatusCard(title: Text(verbatim: correctionError), systemImage: "clock", color: .sun)
    }
  }
}

extension MovementDetailView {
  init(entry: MovementWorkspace.Entry, readOnly: Bool = false) {
    self.init(
      member: entry.bank, title: entry.concept, amount: entry.amount,
      date: entry.date == .distantPast ? "Fecha no registrada"
        : entry.date.formatted(date: .abbreviated, time: .omitted),
      author: entry.fromMember ? entry.bankName : "Administrador",
      credit: entry.minorUnits > 0, stored: entry, readOnly: readOnly)
  }
}

struct MovementDetailView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack {
      MovementDetailView(
        member: .xavier, title: "Mesada semanal", amount: "+ $ 150", date: "Hoy",
        author: "Fernando", credit: true
      )
    }
  }
}
