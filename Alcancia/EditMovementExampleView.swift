import SwiftUI

struct EditMovementExampleView: View {
  let onFinish: () -> Void
  let originalAmount: String
  let credit: Bool
  @State private var description: String
  @State private var amount: String
  @State private var showingExample = false

  init(title: String, amount: String, credit: Bool, onFinish: @escaping () -> Void = {}) {
    self.originalAmount = amount
    self.credit = credit
    self.onFinish = onFinish
    _description = State(initialValue: title)
    _amount = State(initialValue: String(amount.filter { ("0"..."9").contains($0) }))
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Corrige el movimiento").font(.headline)
            Text("Actualiza los datos para ver un ejemplo de corrección.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "pencil.circle.fill")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section("Datos corregidos") {
        LabeledContent("Importe") {
          TextField("Importe", text: $amount)
            .multilineTextAlignment(.trailing)
            .keyboardType(.numberPad)
            .onChange(of: amount) { _, newValue in
              amount = String(newValue.filter { ("0"..."9").contains($0) })
            }
        }
        if credit {
          DepositConceptPicker(selection: $description)
        } else {
          LabeledContent("Descripción") {
            TextField("Descripción", text: $description)
              .multilineTextAlignment(.trailing)
          }
        }
      }

      Section {
        Button {
          showingExample = true
        } label: {
          Label("Completar corrección", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .disabled(
          !amount.contains { $0 != "0" }
            || description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
        Text("Demostración: no se guardarán cambios ni se modificará el saldo.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Editar movimiento")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Ejemplo de corrección", isPresented: $showingExample) {
      Button("Entendido") { onFinish() }
    } message: {
      Text(
        "Original: \(originalAmount)\n"
          + "Nuevo importe: \(credit ? "+" : "−") $ \(amount)\n"
          + "\(credit ? "Concepto" : "Descripción"): "
          + "\(description.trimmingCharacters(in: .whitespacesAndNewlines))\n\n"
          + "Se conservaría el original y se registrarían movimientos para corregirlo. "
          + "Es una demostración: no se guardó nada."
      )
    }
  }
}

struct EditMovementExampleView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack {
      EditMovementExampleView(title: "Mesada semanal", amount: "+ $ 150", credit: true)
    }
  }
}
