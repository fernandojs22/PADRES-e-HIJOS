// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import Foundation
import SwiftUI

struct ClassicRegisterExpenseView: View {
  @Environment(\.familyQuickAmounts) private var quickAmounts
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
    _selectedMember = State(initialValue: MovementDestinationSelection.initialID(
      ids: destinations.map(\.id), fallback: initialPiggyBank))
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
            if destinations.count > 1 { Text("Elige una alcancía").tag("") }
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
        TextField("Monto", text: $amount)
          .font(.title2.weight(.semibold))
          .padding(.vertical, 6)
          .formKeyboard(
            .numberPad, initialFocus: MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id)))
          .accessibilityHint("Escribe el importe en unidades enteras.")
          .onChange(of: amount) { _, newValue in
            amount = String(newValue.filter { ("0"..."9").contains($0) })
          }
        ClassicQuickAmountButtons(amounts: quickAmounts.expenses) {
          amount = String($0)
          FormKeyboard.dismiss()
        }
        TextField("Concepto", text: $expenseDescription)
          .formKeyboard()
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
        .buttonStyle(ClassicPrimaryActionButtonStyle(color: ClassicPalette.coralFill))
        .listRowBackground(Color.clear)
        .disabled(
          saving || showingDetails
            || !MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
            || !amount.contains { $0 != "0" }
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
    .background(ClassicPalette.background)
    .classicTint()
    .navigationTitle("Anotar un gasto")
    .navigationBarTitleDisplayMode(.inline)
    .alert(awaitsConfirmation ? "Gasto enviado" : (isDemo ? "Detalle del gasto" : "Gasto guardado"),
      isPresented: $showingDetails
    ) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(verbatim:
        AppLanguage.format(
          "Alcancía: %@\nMonto: $ %@\nDescripción: %@\nFecha: %@\n\n",
          destinationName, amount, expenseDescription,
          date.formatted(.dateTime.year().month(.abbreviated).day().locale(AppLanguage.currentLocale)))
          + AppLanguage.text(awaitsConfirmation ? "El saldo se actualizará si el administrador confirma el gasto."
            : (isDemo ? "Es una demostración: no se guardó el gasto ni cambió el saldo."
              : "El saldo se actualizó en este dispositivo."))
      )
    }
  }

  private func complete() async {
    guard !saving, !showingDetails,
      MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
    else { return }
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
