import SwiftUI

struct CreateGoalExampleView: View {
  @Environment(\.familyQuickAmounts) private var quickAmounts
  @Environment(\.dismiss) private var dismiss
  @Environment(\.dreamLayout) private var layout
  @Environment(\.savingsGoalWorkspace) private var workspace
  @State private var draftID = UUID()
  @State private var selectedBankID: String?
  @State private var goalName: String
  @State private var targetAmount: String
  /// Vacío mientras la persona no elige: el nombre sugiere el dibujo.
  @State private var chosenSymbol: String?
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
    _chosenSymbol = State(initialValue: editing?.symbol)
    _hasTargetDate = State(initialValue: editing == nil || editing?.targetDate != nil)
    _targetDate = State(initialValue: editing?.targetDate ?? Calendar.current.startOfDay(for: .now))
  }

  private var draft: SavingsGoalDraft? {
    let name = goalName.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !name.isEmpty, name.count <= SavingsGoalDraft.maximumNameLength,
      let units = Int(targetAmount), (1...(SavingsGoalDraft.maximumTarget / 100)).contains(units)
    else { return nil }
    return SavingsGoalDraft(
      name: name, target: units * 100, targetDate: hasTargetDate ? targetDate : nil,
      symbol: storesSymbol ? chosenSymbol : nil)
  }

  private var storesSymbol: Bool {
    guard let workspace, let destinationID else { return true }
    return workspace.storesSymbol(destinationID)
  }

  private var visibleSymbol: String {
    DreamArtwork.goalSymbol(name: goalName, chosen: storesSymbol ? chosenSymbol : nil)
  }

  private var currency: String? {
    editing?.currency ?? destinationID.flatMap { workspace?.bank($0)?.currency }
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
    DreamScreen(
      title: Text(editing == nil ? "Crear meta" : "Editar meta"),
      subtitle: Text(editing == nil ? "¡Vamos por tu meta!" : "Ajusta lo que quieres lograr"),
      leading: editing == nil ? .back : .close
    ) {
      if layout == .tabletLandscape {
        HStack(alignment: .top, spacing: 20) {
          VStack(alignment: .leading, spacing: 22) {
            fields
            submitButtons
          }
          .dreamCard(padding: 24, radius: 28)
          preview.frame(width: 320)
        }
      } else if layout.isTablet {
        VStack(alignment: .leading, spacing: 22) {
          fields
          preview
          submitButtons
        }
        .dreamCard(padding: 26, radius: 28)
      } else {
        fields
        preview
        submitButtons
      }
    }
    .onChange(of: suggestedDate, initial: true) { _, date in
      if editing == nil, let date, !dateWasEdited { targetDate = date }
    }
    .onChange(of: targetAmount) { _, _ in
      if editing != nil, let suggestedDate, !dateWasEdited { targetDate = suggestedDate }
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

  @ViewBuilder
  private var fields: some View {
    bankField
    VStack(alignment: .leading, spacing: 10) {
      DreamFieldLabel(title: "¿Qué quieres lograr?")
      TextField("Escribe tu meta", text: $goalName)
        .formKeyboard(initialFocus: true)
        .accessibilityLabel("¿Qué quieres lograr?")
        .dreamField()
    }
    if storesSymbol {
      VStack(alignment: .leading, spacing: 10) {
        DreamFieldLabel(title: "Elige un dibujo")
        symbolGrid
      }
    }
    VStack(alignment: .leading, spacing: 10) {
      DreamFieldLabel(title: "¿Cuánto cuesta?")
      DreamAmountField(
        digits: $targetAmount, currency: currency, maximumDigits: 9,
        quickAmounts: quickAmounts.goals)
    }
    VStack(alignment: .leading, spacing: 10) {
      Toggle("Elegir fecha deseada", isOn: $hasTargetDate).tint(Palette.blueFill).dreamField()
      if hasTargetDate {
        DreamDateField(
          date: Binding(get: { targetDate }, set: { targetDate = $0; dateWasEdited = true }),
          range: startDate...
        ) { Text("¿Cuándo quieres lograrlo?") }
        if editing != nil, let suggestedDate {
          Button("Usar fecha sugerida") {
            targetDate = suggestedDate
            dateWasEdited = false
          }
          .dreamFont(15.5, .bold, relativeTo: .subheadline)
        }
        if suggestedDate != nil {
          Text("La mesada semanal sugiere una fecha que puedes cambiar.")
            .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
        }
      }
    }
  }

  @ViewBuilder
  private var bankField: some View {
    if allowsBankSelection, let workspace {
      VStack(alignment: .leading, spacing: 10) {
        DreamFieldLabel(title: "¿Para qué alcancía?")
        BankPickGrid(
          destinations: workspace.availableBanks().map { bank in
            MovementBankDestination(
              id: bank.id, name: bank.name, balance: bank.balance, currency: bank.currency,
              avatar: bank.avatar, tint: bank.tint) { _, _, _, _ in }
          },
          selection: Binding(get: { destinationID ?? "" }, set: { selectedBankID = $0 }))
      }
    } else if let bankName = editing?.bankName ?? piggyBankName {
      let bank = destinationID.flatMap { workspace?.bank($0) }
      HStack(spacing: 10) {
        Text("Alcancía")
        Spacer(minLength: 8)
        if let bank {
          DreamAvatar(avatar: bank.avatar, size: 42, background: bank.tint.circle, border: 3)
        }
        Text(verbatim: bankName).lineLimit(2)
      }
      .dreamField(height: 58)
      .accessibilityElement(children: .combine)
    }
  }

  private var symbolGrid: some View {
    let options = DreamArtwork.goalOptions(for: goalName, chosen: chosenSymbol)
      .map(GoalSymbolOption.init)
    return DreamGrid(items: options, columns: 4, spacing: 9, stretchesLastRow: false) { option in
      DreamPick(
        selected: visibleSymbol == option.id, minHeight: 72,
        action: { chosenSymbol = option.id }
      ) {
        DreamPicture(symbol: option.id, size: layout.isTablet ? 56 : 44)
      }
      .accessibilityLabel(Text(DreamArtwork.name(for: option.id)))
    }
  }

  private var preview: some View {
    let tall = layout == .tabletLandscape
    let name = goalName.trimmingCharacters(in: .whitespacesAndNewlines)
    let bubble = DreamBubble(padding: tall ? 18 : 12) {
      VStack(alignment: .leading, spacing: 2) {
        Text("Tu meta").dreamFont(14.5, .bold, relativeTo: .subheadline)
          .foregroundStyle(Palette.muted)
        Text(verbatim: name.isEmpty ? "…" : name)
          .dreamFont(tall ? 26 : 21, .heavy, relativeTo: .title3)
          .lineLimit(2).minimumScaleFactor(0.7)
        Text(verbatim: MovementWorkspace.amount(
          (Int(targetAmount) ?? 0) * 100, currency: currency))
          .dreamFont(18, .bold, relativeTo: .headline).foregroundStyle(Palette.green)
          .lineLimit(1).minimumScaleFactor(0.6)
      }
    }
    return ZStack(alignment: tall ? .top : .leading) {
      DreamLandscape(
        horizon: 0.62, top: DreamLandscape.dreamTop, low: DreamLandscape.dreamLow,
        showsSun: false, showsTrees: tall)
      DreamPicture(symbol: visibleSymbol, size: tall ? 190 : 104)
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: tall ? .bottom : .trailing)
        .padding(tall ? 70 : 20)
      bubble.padding(tall ? 20 : 12)
        .frame(maxWidth: tall ? .infinity : 230, alignment: tall ? .top : .leading)
    }
    .frame(minHeight: tall ? 480 : 132)
    .fixedSize(horizontal: false, vertical: true)
    .clipShape(RoundedRectangle(cornerRadius: tall ? 32 : 26, style: .continuous))
    .accessibilityElement(children: .combine)
  }

  @ViewBuilder
  private var submitButtons: some View {
    Button { Task { await submit() } } label: {
      DreamButtonLabel(
        saving ? "Guardando…" : (editing == nil ? "Guardar meta" : "Guardar cambios"),
        systemImage: "checkmark.circle.fill", tone: .blue, height: 62, size: 19)
    }
    .buttonStyle(DreamPressStyle())
    .disabled(draft == nil || saving || showingSummary
              || (allowsBankSelection && workspace != nil && destinationID == nil))
    Text(workspace == nil ? "Demostración: los cambios serán temporales."
      : "Al completar tu meta, registraremos su importe como un gasto.")
      .dreamFont(14.5, relativeTo: .footnote)
      .foregroundStyle(Palette.muted)
    if let editing, !editing.completed, workspace?.administrator == true {
      Button { confirmDelete = true } label: {
        DreamButtonLabel("Eliminar meta", systemImage: "trash.fill", tone: .destructive)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(saving)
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

private struct GoalSymbolOption: Identifiable {
  let id: String
}

#Preview {
  NavigationStack { CreateGoalExampleView() }
}
