import Foundation
import SwiftUI

struct RegisterExpenseView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  let member: ExamplePiggyBank?
  @State private var selectedMember: String
  @State private var amount = ""
  @State private var expenseDescription = ""
  @State private var date = Date()
  @State private var showingDetails = false
  @State private var requestID = UUID()
  @State private var saveError: String?

  init(member: ExamplePiggyBank? = nil, initialPiggyBank: String = "Xavier") {
    self.member = member
    _selectedMember = State(initialValue: initialPiggyBank)
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("¡Anota tu gasto!").font(.headline)
            Text(workspace == nil
              ? "Registra un ejemplo para ver los detalles de tu compra."
              : "Guarda un gasto ficticio y consulta cuánto dinero te queda.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "cart.fill")
            .font(.title2)
            .foregroundStyle(.orange)
            .padding(12)
            .background(.orange.opacity(0.14), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section("Datos del gasto") {
        if let member {
          LabeledContent("Tu alcancía", value: member.name)
        } else {
          Picker("Alcancía", selection: $selectedMember) {
            if workspace != nil { Text("Fernando").tag("Fernando") }
            Text("Xavier").tag("Xavier")
            Text("Josefina").tag("Josefina")
            Label("Vacaciones", systemImage: "person.2.fill").tag("Vacaciones")
          }
          .accessibilityValue(
            selectedMember == "Vacaciones" ? "Vacaciones, compartida" : selectedMember)
        }
        TextField("Importe en unidades enteras", text: $amount)
          .keyboardType(.numberPad)
          .onChange(of: amount) { _, newValue in
            amount = String(newValue.filter { ("0"..."9").contains($0) })
          }
        TextField("Descripción", text: $expenseDescription)
        DatePicker("Fecha", selection: $date, displayedComponents: .date)
      }

      Section {
        Button {
          complete()
        } label: {
          Label("Completar gasto", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .disabled(
          !amount.contains { $0 != "0" }
            || expenseDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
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
    .navigationTitle("Anotar un gasto")
    .navigationBarTitleDisplayMode(.inline)
    .alert(workspace == nil ? "Detalle del gasto" : "Gasto guardado", isPresented: $showingDetails) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(
        "Alcancía: \(member?.name ?? selectedMember)\nImporte: $ \(amount)\n"
          + "Descripción: \(expenseDescription)\n"
          + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
          + (workspace == nil ? "Es una demostración: no se guardó el gasto ni cambió el saldo."
            : "El saldo se actualizó en este dispositivo.")
      )
    }
  }

  private func complete() {
    do {
      try workspace?.save(
        requestID, member?.name ?? selectedMember, .expense, amount, expenseDescription, date)
      saveError = nil
      showingDetails = true
    } catch {
      saveError = error.localizedDescription
    }
  }
}

struct RegisterExpenseView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { RegisterExpenseView() }
  }
}
