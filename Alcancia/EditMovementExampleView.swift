import SwiftUI

struct EditMovementExampleView: View {
  let onFinish: () -> Void
  let originalAmount: String
  let credit: Bool
  let save: ((UInt, String, Date?) async throws -> Void)?
  @State private var saving = false
  @State private var issue: String?
  @State private var description: String
  @State private var amount: String
  @State private var showingExample = false
  @State private var movementDate: Date
  @State private var dateChanged = false
  @State private var dateEnabled: Bool
  private let hasOriginalDate: Bool

  init(
    title: String, amount: String, credit: Bool, minorUnits: Int? = nil,
    movementDate: Date? = nil, save: ((UInt, String, Date?) async throws -> Void)? = nil, onFinish: @escaping () -> Void = {}
  ) {
    self.originalAmount = amount
    self.credit = credit
    self.onFinish = onFinish
    self.save = save
    _description = State(initialValue: title)
    _movementDate = State(initialValue: movementDate ?? .now)
    hasOriginalDate = movementDate != nil || save == nil
    _dateEnabled = State(initialValue: movementDate != nil || save == nil)
    _amount = State(initialValue: minorUnits.map {
      NSDecimalNumber(decimal: Decimal(abs($0)) / 100).stringValue
    } ?? String(amount.filter { ("0"..."9").contains($0) }))
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Corrige el movimiento").font(.headline)
            Text(save == nil ? "Actualiza los datos para ver un ejemplo de corrección."
              : "Cambia el concepto, la fecha o el importe del movimiento.")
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
        LabeledContent("Monto") {
          TextField("Monto", text: $amount)
            .multilineTextAlignment(.trailing)
            .keyboardType(save == nil ? .numberPad : .decimalPad)
            .onChange(of: amount) { _, newValue in
              amount = String(newValue.filter {
                ("0"..."9").contains($0) || (save != nil && ($0 == "." || $0 == ","))
              })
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
        if !hasOriginalDate { Toggle("Asignar una fecha", isOn: $dateEnabled) }
        if dateEnabled {
          DatePicker("Fecha", selection: Binding(
            get: { movementDate },
            set: { movementDate = $0; dateChanged = true }), displayedComponents: .date)
        }
      }

      Section {
        Button {
          Task { await complete() }
        } label: {
          Label("Guardar cambios", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(
          saving || !amount.contains { $0 != "0" }
            || description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        )
        if let issue {
          Text(verbatim: AppLanguage.text(issue)).foregroundStyle(.red)
        } else if save == nil {
          Text("Demostración: no se guardarán cambios ni se modificará el saldo.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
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
      Text(verbatim: AppLanguage.format(
        "Original: %@\nNuevo importe: %@ $ %@\n%@: %@\n\nSe conservaría el original y se registrarían movimientos para corregirlo. Es una demostración: no se guardó nada.",
        originalAmount, credit ? "+" : "−", amount,
        AppLanguage.text(credit ? "Concepto" : "Descripción"),
        description.trimmingCharacters(in: .whitespacesAndNewlines)))
    }
  }

  private func complete() async {
    guard !saving else { return }
    guard let save else { showingExample = true; return }
    let normalized = amount.replacingOccurrences(of: ",", with: ".")
    let parts = normalized.split(separator: ".", omittingEmptySubsequences: false)
    guard parts.count <= 2, (parts.last?.count ?? 0) <= 2 || parts.count == 1,
      let value = Decimal(string: normalized, locale: Locale(identifier: "en_US_POSIX")),
      value > 0, value <= 1_000_000
    else {
      issue = "Ingresa un importe válido con hasta dos decimales."
      return
    }
    saving = true
    defer { saving = false }
    do {
      try await save(NSDecimalNumber(decimal: value * 100).uintValue,
                     description.trimmingCharacters(in: .whitespacesAndNewlines),
                     dateEnabled && (dateChanged || !hasOriginalDate) ? movementDate : nil)
      onFinish()
    } catch {
      issue = error.localizedDescription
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
