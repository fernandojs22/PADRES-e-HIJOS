import Foundation
import SwiftUI

struct RegisterExpenseView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  @Environment(\.movementReceiptHandler) private var showReceipt
  let member: ExamplePiggyBank?
  private let destinations: [MovementBankDestination]
  private let bankName: String?
  private let bankID: String?
  private let awaitsConfirmation: Bool
  private let submit: ((UUID, String, String, Date) async throws -> Void)?
  @State private var saving = false

  private var isDemo: Bool { workspace == nil && submit == nil && destinations.isEmpty }
  private var destinationName: String {
    destinations.first { $0.id == selectedMember }?.name ?? bankName ?? member?.name ?? selectedMember
  }
  @State private var selectedMember: String
  @State private var amount = ""
  @State private var expenseDescription = ""
  @State private var date = Date()
  @State private var showingDetails = false
  @State private var requestID = UUID()
  @State private var saveError: String?

  init(
    member: ExamplePiggyBank? = nil, initialPiggyBank: String = "Xavier",
    bankName: String? = nil, bankID: String? = nil, awaitsConfirmation: Bool = false,
    destinations: [MovementBankDestination] = [],
    submit: ((UUID, String, String, Date) async throws -> Void)? = nil
  ) {
    self.member = member
    self.bankName = bankName
    self.bankID = bankID
    self.destinations = destinations
    self.awaitsConfirmation = awaitsConfirmation
    self.submit = submit
    _selectedMember = State(initialValue: destinations.first?.id ?? initialPiggyBank)
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("¡Anota tu gasto!").font(.headline)
            Text(isDemo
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
        if !destinations.isEmpty {
          Picker("Alcancía", selection: $selectedMember) {
            ForEach(destinations) { destination in
              Text(destination.name).tag(destination.id)
            }
          }
          .pickerStyle(.menu)
        } else if member != nil || bankName != nil {
          LabeledContent("Tu alcancía", value: destinationName)
        } else {
          Picker("Alcancía", selection: $selectedMember) {
            if workspace == nil {
              Text("Xavier").tag("Xavier")
              Text("Josefina").tag("Josefina")
              Label("Vacaciones", systemImage: "person.2.fill").tag("Vacaciones")
            } else {
              Text("Alcancía del miembro").tag("Xavier")
            }
          }
          .accessibilityValue(
            selectedMember == "Vacaciones" ? "Vacaciones, compartida" : selectedMember)
        }
        TextField("Importe", text: $amount)
          .font(.title2.weight(.semibold))
          .padding(.vertical, 6)
          .keyboardType(.numberPad)
          .accessibilityHint("Escribe el importe en unidades enteras.")
          .onChange(of: amount) { _, newValue in
            amount = String(newValue.filter { ("0"..."9").contains($0) })
          }
        TextField("Concepto", text: $expenseDescription)
          .font(.title2.weight(.semibold))
          .padding(.vertical, 6)
        DatePicker("Fecha", selection: $date, displayedComponents: .date)
      }

      Section {
        Button {
          Task { await complete() }
        } label: {
          Label(saving ? "Guardando…" : "Completar gasto", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryActionButtonStyle(color: Palette.coral))
        .listRowBackground(Color.clear)
        .disabled(
          saving || showingDetails || !amount.contains { $0 != "0" }
            || expenseDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
        if let saveError {
          Label(saveError, systemImage: "exclamationmark.circle")
        } else if isDemo {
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
    .alert(awaitsConfirmation ? "Gasto enviado" : (isDemo ? "Detalle del gasto" : "Gasto guardado"),
      isPresented: $showingDetails
    ) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(
        "Alcancía: \(destinationName)\nImporte: $ \(amount)\n"
          + "Descripción: \(expenseDescription)\n"
          + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
          + (awaitsConfirmation ? "El saldo se actualizará si el administrador confirma el gasto."
            : (isDemo ? "Es una demostración: no se guardó el gasto ni cambió el saldo."
              : "El saldo se actualizó en este dispositivo."))
      )
    }
  }

  private func complete() async {
    guard !saving, !showingDetails else { return }
    saving = true
    defer { saving = false }
    do {
      if let destination = destinations.first(where: { $0.id == selectedMember }) {
        try await destination.save(requestID, amount, expenseDescription, date)
      } else if let submit {
        try await submit(requestID, amount, expenseDescription, date)
      } else {
        try workspace?.save(requestID, destinationName, .expense, amount, expenseDescription, date)
      }
      saveError = nil
      if isDemo || (awaitsConfirmation && showReceipt == nil) {
        showingDetails = true
      } else {
        let destination = destinations.first { $0.id == selectedMember }
        showReceipt?(.init(
          id: requestID, bankName: destinationName, bankID: destination?.id ?? bankID,
          isExpense: true))
        dismiss()
      }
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
