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
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  @Environment(\.movementReceiptHandler) private var showReceipt
  private let destinations: [MovementBankDestination]
  private let bankName: String?
  private let bankID: String?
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
    destinations: [MovementBankDestination] = [], weeklyAllowance: FamilyBank.WeeklyAllowance? = nil,
    submit: ((UUID, String, String, Date) async throws -> Void)? = nil
  ) {
    self.bankName = bankName
    self.bankID = bankID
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

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("¡Cada aporte cuenta!").font(.headline)
            Text(isDemo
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
        if !destinations.isEmpty {
          Picker("Alcancía", selection: $selectedMember) {
            if destinations.count > 1 { Text("Elige una alcancía").tag("") }
            ForEach(destinations) { destination in
              Text(destination.name).tag(destination.id)
            }
          }
          .pickerStyle(.menu)
        } else if let bankName {
          LabeledContent("Alcancía", value: bankName)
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
        TextField("Monto", text: Binding(
          get: { amount },
          set: {
            amountWasEdited = true
            amount = String($0.filter { ("0"..."9").contains($0) })
          }))
          .font(.title2.weight(.semibold))
          .padding(.vertical, 6)
          .keyboardType(.numberPad)
          .accessibilityHint("Escribe el importe en unidades enteras.")
        DepositConceptPicker(selection: $concept)
        DatePicker("Fecha", selection: $date, displayedComponents: .date)
      }

      Section {
        Button {
          Task { await complete() }
        } label: {
          Label(saving ? "Guardando…" : "Completar depósito", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(
          saving || showingDetails
            || !MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
            || !amount.contains { $0 != "0" })
        if let saveError {
          Label(saveError, systemImage: "exclamationmark.circle")
        } else if isDemo {
          Text("Demostración: no se guardará ningún movimiento.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
    }
    .onChange(of: suggestedAmount, initial: true) { _, suggestion in
      if !amountWasEdited { amount = suggestion }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Poner dinero")
    .navigationBarTitleDisplayMode(.inline)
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
    guard !saving, !showingDetails,
      MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
    else { return }
    saving = true
    defer { saving = false }
    do {
      if let destination = destinations.first(where: { $0.id == selectedMember }) {
        try await destination.save(requestID, amount, concept, date)
      } else if let submit {
        try await submit(requestID, amount, concept, date)
      } else {
        try workspace?.save(requestID, selectedMember, .deposit, amount, concept, date)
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
