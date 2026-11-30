import SwiftUI

struct MovementDetailView: View {
  @Environment(\.dismiss) private var dismiss
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let date: String
  let author: String
  let credit: Bool
  @State private var showingDeleteExample = false
  @State private var showingEdit = false
  @State private var didCompleteEdit = false

  private var correctionAmount: String {
    (credit ? "−" : "+") + amount.dropFirst()
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Detalle del movimiento").font(.headline)
            Text("Consulta los datos de este movimiento de ejemplo.")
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

      Section("Datos de ejemplo") {
        LabeledContent("Alcancía", value: member.name)
        LabeledContent("Tipo", value: credit ? "Depósito" : "Gasto")
        LabeledContent("Importe", value: amount)
        LabeledContent("Descripción", value: title)
        LabeledContent("Fecha", value: date)
        LabeledContent("Autor", value: author)
      }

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
        EditMovementExampleView(title: title, amount: amount, credit: credit) {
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
    .alert("Eliminar movimiento", isPresented: $showingDeleteExample) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(
        "Para anular este movimiento de \(amount), se registraría una corrección "
          + "de \(correctionAmount). El original permanecería en el historial.\n\n"
          + "Es una demostración: no se eliminó ni se modificó nada."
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
