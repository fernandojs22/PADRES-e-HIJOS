import SwiftUI

struct MovementReceipt: Identifiable {
  let id: UUID
  let bankName: String
  let bankID: String?
  var isExpense = false
}

private struct MovementReceiptHandlerKey: EnvironmentKey {
  static let defaultValue: ((MovementReceipt) -> Void)? = nil
}

private struct MovementReceiptBannerKey: EnvironmentKey {
  static let defaultValue: ((String?) -> AnyView)? = nil
}

extension EnvironmentValues {
  var movementReceiptHandler: ((MovementReceipt) -> Void)? {
    get { self[MovementReceiptHandlerKey.self] }
    set { self[MovementReceiptHandlerKey.self] = newValue }
  }

  var movementReceiptBanner: ((String?) -> AnyView)? {
    get { self[MovementReceiptBannerKey.self] }
    set { self[MovementReceiptBannerKey.self] = newValue }
  }
}

struct AddMoneyView: View {
  @Environment(\.familyQuickAmounts) private var quickAmounts
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  @Environment(\.movementReceiptHandler) private var showReceipt
  private let destinations: [MovementBankDestination]
  private let bankName: String?
  private let bankID: String?
  private let bank: MovementWorkspace.BankOption?
  private let weeklyAllowance: FamilyBank.WeeklyAllowance?
  private let submit: ((UUID, String, String, Date) async throws -> Void)?
  @State private var saving = false
  @State private var selectedMember: String

  private var isDemo: Bool { workspace == nil && submit == nil && destinations.isEmpty }
  @State private var amount = ""
  @State private var amountWasEdited = false
  @State private var concept = DepositConcepts.weekly
  @State private var date = Date()
  @State private var showingDetails = false
  @State private var requestID = UUID()
  @State private var saveError: String?

  init(
    initialPiggyBank: String = "Xavier", bankName: String? = nil, bankID: String? = nil,
    bank: MovementWorkspace.BankOption? = nil,
    destinations: [MovementBankDestination] = [], weeklyAllowance: FamilyBank.WeeklyAllowance? = nil,
    submit: ((UUID, String, String, Date) async throws -> Void)? = nil
  ) {
    self.bankName = bankName
    self.bankID = bankID
    self.bank = bank
    self.weeklyAllowance = weeklyAllowance
    self.destinations = destinations
    self.submit = submit
    _selectedMember = State(initialValue: MovementDestinationSelection.initialID(
      ids: destinations.map(\.id), fallback: initialPiggyBank))
  }

  private var suggestedAmount: String {
    let allowance = destinations.first { $0.id == selectedMember }?.weeklyAllowance ?? weeklyAllowance
    guard concept == DepositConcepts.weekly, let allowance, allowance.isValid,
      allowance.amount.isMultiple(of: 100),
      Calendar.current.component(.weekday, from: date) == allowance.weekday
    else { return "" }
    return String(allowance.amount / 100)
  }

  private var selection: MovementFormSelection {
    MovementFormSelection(
      destinations: destinations, selectedID: selectedMember, bank: bank, workspace: workspace)
  }

  private var canSubmit: Bool {
    !saving && !showingDetails
      && MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
      && amount.contains { $0 != "0" } && DepositConcepts.isValid(concept)
  }

  var body: some View {
    MovementFormScreen(
      title: "Poner dinero", subtitle: "¡Cada aporte cuenta! Es dinero ficticio.",
      selection: selection, amount: amount, expense: false
    ) {
      MovementBankField(
        label: "¿En qué alcancía?", destinations: destinations, bank: bank, bankName: bankName,
        selection: $selectedMember)
      VStack(alignment: .leading, spacing: 10) {
        DreamFieldLabel(title: "Importe")
        DreamAmountField(
          digits: $amount, currency: selection.currency, quickAmounts: quickAmounts.deposits,
          initialFocus: MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
        ) { amountWasEdited = true }
      }
      VStack(alignment: .leading, spacing: 10) {
        DreamFieldLabel(title: "Concepto")
        DepositConceptPicker(selection: $concept)
      }
      DreamDateField(date: $date) { Text("Fecha") }
    } submit: {
      Button { Task { await complete() } } label: {
        DreamButtonLabel(
          saving ? "Guardando…" : "Completar depósito", systemImage: "checkmark.circle.fill",
          tone: .blue, height: 62, size: 19)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(!canSubmit)
      MovementFormStatus(error: saveError, isDemo: isDemo)
    }
    .onChange(of: suggestedAmount, initial: true) { _, suggestion in
      if !amountWasEdited { amount = suggestion }
    }
    .alert(isDemo ? "Detalle del depósito" : "Depósito guardado", isPresented: $showingDetails) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(verbatim:
        AppLanguage.format(
          "Alcancía: %@\nMonto: $ %@\nConcepto: %@\nFecha: %@\n\n",
          destinations.first { $0.id == selectedMember }?.name ?? bankName ?? selectedMember,
          amount, concept,
          date.formatted(.dateTime.year().month(.abbreviated).day().locale(AppLanguage.currentLocale)))
          + AppLanguage.text(isDemo ? "Es una demostración: no se guardó el depósito ni cambió el saldo."
            : "El saldo se actualizó en este dispositivo.")
      )
    }
  }

  private func complete() async {
    guard canSubmit else { return }
    let name = concept.trimmingCharacters(in: .whitespacesAndNewlines)
    saving = true
    defer { saving = false }
    do {
      if let destination = destinations.first(where: { $0.id == selectedMember }) {
        try await destination.save(requestID, amount, name, date)
      } else if let submit {
        try await submit(requestID, amount, name, date)
      } else {
        try workspace?.save(requestID, selectedMember, .deposit, amount, name, date)
      }
      saveError = nil
      if isDemo {
        showingDetails = true
      } else {
        let destination = destinations.first { $0.id == selectedMember }
        showReceipt?(.init(
          id: requestID, bankName: destination?.name ?? bankName ?? selectedMember,
          bankID: destination?.id ?? bankID))
        dismiss()
      }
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
