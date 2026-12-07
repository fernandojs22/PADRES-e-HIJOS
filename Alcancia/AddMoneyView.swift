import SwiftUI

struct AddMoneyView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  @State private var selectedMember: String
  @State private var amount = ""
  @State private var concept = "Mesada semanal"
  @State private var date = Date()
  @State private var showingDetails = false
  @State private var requestID = UUID()
  @State private var saveError: String?

  init(initialPiggyBank: String = "Xavier") {
    _selectedMember = State(initialValue: initialPiggyBank)
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("¡Cada aporte cuenta!").font(.headline)
            Text(workspace == nil
              ? "Elige una alcancía y agrega un depósito de ejemplo."
              : "Elige una alcancía y guarda un depósito ficticio en este dispositivo.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "banknote.fill")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section("Datos del depósito") {
        Picker("Alcancía", selection: $selectedMember) {
          if workspace != nil { Text("Fernando").tag("Fernando") }
          Text("Xavier").tag("Xavier")
          Text("Josefina").tag("Josefina")
          Label("Vacaciones", systemImage: "person.2.fill").tag("Vacaciones")
        }
        .accessibilityValue(
          selectedMember == "Vacaciones" ? "Vacaciones, compartida" : selectedMember)
        TextField("Importe en unidades enteras", text: $amount)
          .keyboardType(.numberPad)
          .onChange(of: amount) { _, newValue in
            amount = String(newValue.filter { ("0"..."9").contains($0) })
          }
        DepositConceptPicker(selection: $concept)
        DatePicker("Fecha", selection: $date, displayedComponents: .date)
      }

      Section {
        Button {
          complete()
        } label: {
          Label("Completar depósito", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .disabled(!amount.contains { $0 != "0" })
        if let saveError {
          Label(saveError, systemImage: "exclamationmark.circle")
        } else if workspace == nil {
          Text("Demostración: no se guardará ningún movimiento.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Poner dinero")
    .navigationBarTitleDisplayMode(.inline)
    .alert(workspace == nil ? "Detalle del depósito" : "Depósito guardado", isPresented: $showingDetails) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(
        "Alcancía: \(selectedMember)\nImporte: $ \(amount)\nConcepto: \(concept)\n"
          + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
          + (workspace == nil ? "Es una demostración: no se guardó el depósito ni cambió el saldo."
            : "El saldo se actualizó en este dispositivo.")
      )
    }
  }

  private func complete() {
    do {
      try workspace?.save(requestID, selectedMember, .deposit, amount, concept, date)
      saveError = nil
      showingDetails = true
    } catch {
      saveError = error.localizedDescription
    }
  }
}

struct AddMoneyView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { AddMoneyView() }
  }
}
