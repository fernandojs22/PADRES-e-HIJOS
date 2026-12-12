import SwiftUI

struct AddMoneyView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.movementWorkspace) private var workspace
  private let destinations: [MovementBankDestination]
  private let bankName: String?
  private let submit: ((UUID, String, String, Date) async throws -> Void)?
  @State private var saving = false
  @State private var selectedMember: String

  private var isDemo: Bool { workspace == nil && submit == nil && destinations.isEmpty }
  @State private var amount = ""
  @State private var concept = DepositConcepts.weekly
  @State private var date = Date()
  @State private var showingDetails = false
  @State private var requestID = UUID()
  @State private var saveError: String?

  init(
    initialPiggyBank: String = "Xavier", bankName: String? = nil,
    destinations: [MovementBankDestination] = [],
    submit: ((UUID, String, String, Date) async throws -> Void)? = nil
  ) {
    self.bankName = bankName
    self.destinations = destinations
    self.submit = submit
    _selectedMember = State(initialValue: destinations.first?.id ?? initialPiggyBank)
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
            ForEach(destinations) { destination in
              Text(destination.name).tag(destination.id)
            }
          }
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
          Task { await complete() }
        } label: {
          Label(saving ? "Guardando…" : "Completar depósito", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(saving || showingDetails || !amount.contains { $0 != "0" })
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
    .navigationTitle("Poner dinero")
    .navigationBarTitleDisplayMode(.inline)
    .alert(isDemo ? "Detalle del depósito" : "Depósito guardado", isPresented: $showingDetails) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(
        "Alcancía: \(destinations.first { $0.id == selectedMember }?.name ?? bankName ?? selectedMember)\nImporte: $ \(amount)\nConcepto: \(concept)\n"
          + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
          + (isDemo ? "Es una demostración: no se guardó el depósito ni cambió el saldo."
            : "El saldo se actualizó en este dispositivo.")
      )
    }
  }

  private func complete() async {
    guard !saving, !showingDetails else { return }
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
