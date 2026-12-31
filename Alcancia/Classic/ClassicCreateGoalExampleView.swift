// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI

struct ClassicCreateGoalExampleView: View {
  @Environment(\.familyQuickAmounts) private var quickAmounts
  @Environment(\.dismiss) private var dismiss
  @Environment(\.savingsGoalWorkspace) private var workspace
  @State private var draftID = UUID()
  @State private var selectedBankID: String?
  @State private var goalName: String
  @State private var targetAmount: String
  @State private var hasTargetDate: Bool
  @State private var targetDate: Date
  @State private var dateWasEdited = false
  @State private var showingSummary = false
  @State private var saving = false
  @State private var confirmed = true
  @State private var error: String?
  @State private var confirmDelete = false
  @State private var deleted = false

  let piggyBankName: String?
  let bankID: String?
  let editing: SavingsGoal?
  let allowsBankSelection: Bool
  let onExampleEdit: ((SavingsGoalDraft) -> Void)?
  let onDelete: (() -> Void)?

  init(
    piggyBankName: String? = nil, bankID: String? = nil, editing: SavingsGoal? = nil,
    allowsBankSelection: Bool = false,
    onDelete: (() -> Void)? = nil, onExampleEdit: ((SavingsGoalDraft) -> Void)? = nil
  ) {
    self.piggyBankName = piggyBankName
    self.bankID = bankID
    self.editing = editing
    self.allowsBankSelection = allowsBankSelection
    self.onDelete = onDelete
    self.onExampleEdit = onExampleEdit
    _goalName = State(initialValue: editing?.name ?? "")
    _targetAmount = State(initialValue: editing.map { String($0.target / 100) } ?? "")
    _hasTargetDate = State(initialValue: editing == nil || editing?.targetDate != nil)
    _targetDate = State(initialValue: editing?.targetDate ?? Calendar.current.startOfDay(for: .now))
  }

  private var draft: SavingsGoalDraft? {
    let name = goalName.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty, name.count <= SavingsGoalDraft.maximumNameLength,
      let units = Int(targetAmount), (1...(SavingsGoalDraft.maximumTarget / 100)).contains(units)
    else { return nil }
    return SavingsGoalDraft(
      name: name, target: units * 100, targetDate: hasTargetDate ? targetDate : nil)
  }

  private var startDate: Date {
    let today = Calendar.current.startOfDay(for: .now)
    return min(today, editing?.targetDate ?? today)
  }

  private var destinationID: String? {
    if allowsBankSelection, let workspace {
      let ids = workspace.availableBanks().map(\.id)
      if let selectedBankID { return ids.contains(selectedBankID) ? selectedBankID : nil }
      return ids.count == 1 ? ids[0] : nil
    }
    return editing?.bankID ?? bankID ?? piggyBankName ?? workspace?.personalBankID
  }

  private var bankPicker: some View {
    Section("Alcancía") {
      Picker("Alcancía", selection: Binding(
        get: { destinationID }, set: { selectedBankID = $0 }
      )) {
        Text("Elige una alcancía").tag(nil as String?)
        ForEach(workspace?.availableBanks() ?? []) { bank in
          Text(bank.name).tag(bank.id as String?)
        }
      }
    }
  }

  private var suggestedDate: Date? {
    guard let workspace, editing == nil || workspace.administrator,
      let destination = destinationID,
      let weekly = workspace.weeklyAllowance(destination), weekly > 0,
      let balance = workspace.balance(destination),
      let units = Int(targetAmount), (1...(SavingsGoalDraft.maximumTarget / 100)).contains(units)
    else { return nil }
    return SavingsGoalDraft.suggestedDate(target: units * 100, balance: balance, weekly: weekly)
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 5) {
            Text(editing == nil ? "¡Vamos por tu meta!" : "Ajusta lo que quieres lograr")
              .font(.headline)
            Text("Piensa en algo que quieras comprar o lograr.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "star.fill")
            .font(.title2)
            .foregroundStyle(.orange)
            .padding(12)
            .background(Color.yellow.opacity(0.16), in: Circle())
            .accessibilityHidden(true)
        }
      }
      if allowsBankSelection, workspace != nil {
        bankPicker
      } else if let bankName = editing?.bankName ?? piggyBankName {
        Section("Alcancía") { LabeledContent("Alcancía", value: bankName) }
      }
      Section {
        TextField("¿Qué quieres lograr?", text: $goalName)
          .formKeyboard(initialFocus: true)
        LabeledContent("¿Cuánto cuesta?") {
          TextField("Monto", text: $targetAmount)
            .formKeyboard(.numberPad)
            .multilineTextAlignment(.trailing)
            .onChange(of: targetAmount) { _, value in
              targetAmount = String(value.filter { ("0"..."9").contains($0) }.prefix(9))
            }
        }
        ClassicQuickAmountButtons(amounts: quickAmounts.goals) {
          targetAmount = String($0)
          FormKeyboard.dismiss()
        }
        Toggle("Elegir fecha deseada", isOn: $hasTargetDate)
        if hasTargetDate {
          if editing != nil, let suggestedDate {
            Button("Usar fecha sugerida") {
              targetDate = suggestedDate
              dateWasEdited = false
            }
          }
          DatePicker(
            "¿Cuándo quieres lograrlo?", selection: Binding(
              get: { targetDate },
              set: { targetDate = $0; dateWasEdited = true }),
            in: startDate..., displayedComponents: .date)
        }
      } header: {
        Text("Tu meta")
      } footer: {
        Text("Ingresa el monto en unidades enteras. La fecha es opcional.")
        if suggestedDate != nil {
          Text("La mesada semanal sugiere una fecha que puedes cambiar.")
        }
      }
      Section {
        Button {
          Task { await submit() }
        } label: {
          let title = saving ? "Guardando…" : (editing == nil ? "Guardar meta" : "Guardar cambios")
          Label(LocalizedStringKey(title), systemImage: "checkmark.circle.fill")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(ClassicPrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(draft == nil || saving || showingSummary
                  || (allowsBankSelection && workspace != nil && destinationID == nil))
        Text(workspace == nil ? "Demostración: los cambios serán temporales."
          : "Al completar tu meta, registraremos su importe como un gasto.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      if let editing, !editing.completed,
        workspace?.administrator == true
      {
        Section {
          Button("Eliminar meta", systemImage: "trash", role: .destructive) {
            confirmDelete = true
          }
          .disabled(saving)
        }
      }
    }
    .onChange(of: suggestedDate, initial: true) { _, date in
      if editing == nil, let date, !dateWasEdited { targetDate = date }
    }
    .onChange(of: targetAmount) { _, _ in
      if editing != nil, let suggestedDate, !dateWasEdited { targetDate = suggestedDate }
    }
    .scrollContentBackground(.hidden)
    .background(ClassicPalette.background)
    .classicTint()
    .navigationTitle(editing == nil ? "Crear meta" : "Editar meta")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      if editing != nil {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancelar") { dismiss() }
        }
      }
    }
    .alert(
      workspace == nil ? "Tu meta de ejemplo" : (confirmed ? "Meta guardada" : "Solicitud enviada"),
      isPresented: $showingSummary
    ) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(confirmed ? goalName : "La meta se actualizará cuando el administrador sincronice.")
    }
    .alert("¿Eliminar esta meta?", isPresented: $confirmDelete) {
      Button("Cancelar", role: .cancel) {}
      Button("Eliminar meta", role: .destructive) {
        Task {
          guard let editing, let workspace, !saving else { return }
          saving = true
          defer { saving = false }
          do {
            try await workspace.delete(editing.id)
            deleted = true
          } catch {
            self.error = error.localizedDescription
          }
        }
      }
    } message: {
      Text("La meta se retirará de la alcancía.")
    }
    .alert("Meta eliminada", isPresented: $deleted) {
      Button("Entendido") {
        if let onDelete { onDelete() } else { dismiss() }
      }
    }
    .alert(
      "No pudimos guardar la meta",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("Entendido", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
  }

  private func submit() async {
    guard let draft, !saving, !showingSummary else { return }
    saving = true
    defer { saving = false }
    do {
      if let workspace {
        if let editing {
          confirmed = try await workspace.update(editing.id, draft)
        } else {
          guard let destination = destinationID else {
            throw CocoaError(.validationMissingMandatoryProperty)
          }
          confirmed = try await workspace.create(draftID, destination, draft)
        }
      } else {
        onExampleEdit?(draft)
      }
      if workspace != nil && confirmed {
        dismiss()
      } else {
        showingSummary = true
      }
    } catch {
      self.error = (error as? LocalizedError)?.errorDescription ?? "Vuelve a intentar."
    }
  }
}
