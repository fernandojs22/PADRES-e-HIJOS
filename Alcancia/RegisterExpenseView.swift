import Foundation
import SwiftUI

struct RegisterExpenseView: View {
  @Environment(\.familyQuickAmounts) private var quickAmounts
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  @Environment(\.movementReceiptHandler) private var showReceipt
  let member: ExamplePiggyBank?
  private let destinations: [MovementBankDestination]
  private let bankName: String?
  private let bankID: String?
  private let bank: MovementWorkspace.BankOption?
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
    bankName: String? = nil, bankID: String? = nil,
    bank: MovementWorkspace.BankOption? = nil, awaitsConfirmation: Bool = false,
    destinations: [MovementBankDestination] = [],
    submit: ((UUID, String, String, Date) async throws -> Void)? = nil
  ) {
    self.member = member
    self.bankName = bankName
    self.bankID = bankID
    self.bank = bank
    self.destinations = destinations
    self.awaitsConfirmation = awaitsConfirmation
    self.submit = submit
    _selectedMember = State(initialValue: MovementDestinationSelection.initialID(
      ids: destinations.map(\.id), fallback: initialPiggyBank))
  }

  private var selection: MovementFormSelection {
    MovementFormSelection(
      destinations: destinations, selectedID: selectedMember, bank: bank, workspace: workspace)
  }

  /// Un perfil de miembro habla en primera persona; el administrador ve el nombre.
  private var isOwnBank: Bool { member != nil || workspace?.administrator == false }

  private var quickConcepts: [ConceptOption] {
    [("Merienda", "🧃"), ("Juguete", "🧸"), ("Libro", "📚"), ("Regalo", "🎁")].map {
      ConceptOption(concept: AppLanguage.text($0.0), symbol: $0.1)
    }
  }

  private var canSubmit: Bool {
    !saving && !showingDetails
      && MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
      && amount.contains { $0 != "0" }
      && !expenseDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
  }

  var body: some View {
    MovementFormScreen(
      title: "Anotar un gasto", subtitle: "Guarda un gasto ficticio.", selection: selection,
      amount: amount, expense: true, isOwnBank: isOwnBank
    ) {
      MovementBankField(
        label: "¿De qué alcancía?", destinations: destinations, bank: bank,
        bankName: member?.name ?? bankName, isOwnBank: isOwnBank, selection: $selectedMember)
      VStack(alignment: .leading, spacing: 10) {
        DreamFieldLabel(title: isOwnBank ? "¿Cuánto gastaste?" : "Importe")
        DreamAmountField(
          digits: $amount, currency: selection.currency, quickAmounts: quickAmounts.expenses,
          initialFocus: MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id)))
      }
      VStack(alignment: .leading, spacing: 10) {
        DreamFieldLabel(title: isOwnBank ? "¿En qué lo gastaste?" : "Concepto")
        ConceptPickGrid(options: quickConcepts, selection: expenseDescription) {
          expenseDescription = $0.concept
          FormKeyboard.dismiss()
        }
        HStack {
          TextField("Escribe el concepto", text: $expenseDescription)
            .formKeyboard()
            .accessibilityLabel("Concepto")
          Image(systemName: "pencil").foregroundStyle(Palette.muted).accessibilityHidden(true)
        }
        .dreamField()
      }
      DreamDateField(date: $date) { Text("Fecha") }
    } submit: {
      Button { Task { await complete() } } label: {
        DreamButtonLabel(
          saving ? "Guardando…" : "Completar gasto", systemImage: "checkmark.circle.fill",
          tone: .coral, height: 62, size: 19)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(!canSubmit)
      MovementFormStatus(error: saveError, isDemo: isDemo)
    }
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
    guard canSubmit else { return }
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
