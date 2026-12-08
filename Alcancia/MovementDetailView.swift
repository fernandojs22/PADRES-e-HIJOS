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
  @State private var showingDeleteExample = false
  @State private var showingEdit = false
  @State private var didCompleteEdit = false
  @State private var correctionError: String?
  @State private var correcting = false

  private var canCorrect: Bool {
    guard let stored, let workspace, workspace.administrator, stored.kind != .correction else { return false }
    return !workspace.historyEntries.contains { $0.bankID == stored.bankID && $0.reverses == stored.id }
  }

  private var editAction: ((UInt, String) async throws -> Void)? {
    guard canCorrect, let stored, let workspace else { return nil }
    return { amount, concept in try await workspace.correct(stored, amount, concept) }
  }

  private var correctionAmount: String {
    (credit ? "−" : "+") + amount.dropFirst()
  }

  var body: some View {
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
        LabeledContent("Importe", value: amount)
        LabeledContent("Descripción", value: title)
        LabeledContent("Fecha", value: date)
        LabeledContent("Autor", value: author)
      }

      if canCorrect {
        Section {
          Button("Editar movimiento", systemImage: "pencil") { showingEdit = true }
          Button("Anular movimiento", systemImage: "arrow.uturn.backward.circle", role: .destructive) {
            showingDeleteExample = true
          }
          .disabled(correcting)
          if let correctionError {
            Label(correctionError, systemImage: "exclamationmark.circle")
          }
        } footer: {
          Text("Se añadirá un movimiento que compensa el original.")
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
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Movimiento")
    .navigationBarTitleDisplayMode(.inline)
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
              try await workspace.correct(stored, nil, nil)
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
      Text(
        "Para anular este movimiento de \(amount), se registraría una corrección "
          + "de \(correctionAmount). El original permanecería en el historial.\n\n"
          + (stored == nil ? "Es una demostración: no se eliminó ni se modificó nada."
            : "El ajuste se guarda en este dispositivo.")
      )
    }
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
