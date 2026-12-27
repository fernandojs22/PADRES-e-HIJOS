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
        ContentUnavailableView("Movimiento no disponible", systemImage: "doc.text.magnifyingglass")
      }
    }
    .background(Palette.background.ignoresSafeArea())
    .navigationTitle("Movimiento")
    .navigationBarTitleDisplayMode(.inline)
  }

  private var movementForm: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Detalle del movimiento").font(.headline)
            Text(stored == nil ? "Consulta los datos de este movimiento de ejemplo."
              : "Consulta los datos de este movimiento.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "doc.text.magnifyingglass")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section(stored == nil ? "Datos de ejemplo" : "Datos del movimiento") {
        LabeledContent("Alcancía", value: stored?.bankName ?? member.name)
        LabeledContent("Tipo", value: stored?.kind.rawValue ?? (credit ? "Depósito" : "Gasto"))
        LabeledContent("Monto", value: amount)
        LabeledContent("Descripción", value: title)
        LabeledContent("Fecha", value: date)
        LabeledContent("Autor", value: author)
        if currentEntry?.isPending == true {
          Label("Pendiente de sincronizar", systemImage: "clock")
            .foregroundStyle(.secondary)
        }
      }

      if canCorrect {
        Section {
          Button("Editar movimiento", systemImage: "pencil") { showingEdit = true }
            .buttonStyle(PrimaryActionButtonStyle(color: .white, labelColor: Palette.ink))
            .listRowBackground(Color.clear)
          Button("Anular movimiento", systemImage: "arrow.uturn.backward.circle", role: .destructive) {
            showingDeleteExample = true
          }
          .buttonStyle(PrimaryActionButtonStyle(color: Palette.coral))
          .listRowBackground(Color.clear)
          .disabled(correcting)
        } footer: {
          Text("Anular o cambiar el importe genera una corrección. El concepto y la fecha se pueden editar directamente.")
        }
      } else if isReversed && !correcting && correctionError == nil {
        Section {
          Label("Movimiento compensado", systemImage: "arrow.uturn.backward.circle")
          Text("Este movimiento ya tiene un reverso. Si hay un reemplazo, puedes abrirlo desde el historial.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      } else if stored?.kind == .correction {
        Section {
          Label("Reverso de un movimiento", systemImage: "arrow.uturn.backward.circle")
        }
      } else if stored == nil {
        Section {
          Button {
            showingEdit = true
          } label: {
            Label("Editar movimiento", systemImage: "pencil")
              .frame(maxWidth: .infinity)
          }
          Button {
            showingDeleteExample = true
          } label: {
            Label("Eliminar movimiento", systemImage: "trash")
              .frame(maxWidth: .infinity)
              .foregroundStyle(.red)
          }
          Text("Para conservar el historial, los cambios se registrarán como correcciones.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        } footer: {
          Text("Demostración: no se guardará ninguna corrección ni cambiará el saldo.")
        }
      }
      if correcting || correctionError != nil {
        Section {
          if correcting {
            ProgressView("Confirmando en iCloud…")
          } else if let correctionError {
            Label(correctionError, systemImage: "clock")
          }
        }
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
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
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cerrar") { showingEdit = false }
          }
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
