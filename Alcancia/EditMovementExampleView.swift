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
    DreamPage(
      title: Text("Editar movimiento"), subtitle: Text("Corrige el movimiento"), leading: .close,
      banner: DreamBanner(
        title: Text("Corrige el movimiento"),
        detail: Text(save == nil ? "Actualiza los datos para ver un ejemplo de corrección."
          : "Cambia el concepto, la fecha o el importe del movimiento."),
        art: .pig, tabletOnly: true)
    ) {
      VStack(alignment: .leading, spacing: 8) {
        DreamFieldLabel(title: "Monto")
        TextField("Monto", text: $amount)
          .formKeyboard(save == nil ? .numberPad : .decimalPad, initialFocus: true)
          .dreamFont(38, .heavy, relativeTo: .largeTitle)
          .padding(.horizontal, 18)
          .padding(.vertical, 10)
          .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
              .strokeBorder(Palette.blue, lineWidth: 2.5)
          }
          .onChange(of: amount) { _, newValue in
            amount = String(newValue.filter {
              ("0"..."9").contains($0) || (save != nil && ($0 == "." || $0 == ","))
            })
          }
        DreamCaption(verbatim: AppLanguage.format("Antes: %@", originalAmount))
      }
      .dreamCard()
      VStack(alignment: .leading, spacing: 10) {
        if credit {
          DreamFieldLabel(title: "Concepto")
          DepositConceptPicker(selection: $description)
            // La tarjeta ocupa media pantalla: la cuadrícula usa las columnas del iPhone.
            .environment(\.dreamLayout, .phone)
        } else {
          DreamFieldLabel(title: "Descripción")
          TextField("Descripción", text: $description).formKeyboard().dreamField()
        }
      }
      .dreamCard()
    } secondary: {
      if !hasOriginalDate {
        Toggle("Asignar una fecha", isOn: $dateEnabled).tint(Palette.blueFill).dreamField()
      }
      if dateEnabled {
        DatePicker("Fecha", selection: Binding(
          get: { movementDate },
          set: { movementDate = $0; dateChanged = true }), displayedComponents: .date)
          .dreamField()
      }
      DreamStatusCard(
        title: Text("Se guardará una corrección"),
        detail: Text("El movimiento original no se borra."), systemImage: "info", color: .sun)
      Button {
        Task { await complete() }
      } label: {
        DreamButtonLabel("Guardar cambios", systemImage: "checkmark.circle.fill", tone: .blue)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(
        saving || !amount.contains { $0 != "0" }
          || description.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      )
      if let issue {
        Text(verbatim: AppLanguage.text(issue)).dreamFont(15, .bold).foregroundStyle(Palette.red)
      } else if save == nil {
        DreamCaption("Demostración: no se guardarán cambios ni se modificará el saldo.")
      }
    }
    .navigationTitle("Editar movimiento")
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
