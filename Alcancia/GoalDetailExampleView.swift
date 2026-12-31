import SwiftUI

struct GoalDetailExampleView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dreamLayout) private var layout
  @Environment(\.savingsGoalWorkspace) private var workspace
  @State private var example: SavingsGoal
  @State private var editingGoal: SavingsGoal?
  @State private var wasDeleted = false
  @State private var showingConfirmation = false
  @State private var confirmingDeletion = false
  @State private var showingCompleted = false
  @State private var showingCelebration = false
  @State private var saving = false
  @State private var confirmed = true
  @State private var completedExpense = ""
  @State private var celebratedGoal: SavingsGoal?
  @State private var celebratedBalance: Int?
  @State private var error: String?

  let editable: Bool

  init(goal: SavingsGoal = .skates, editable: Bool = true) {
    _example = State(initialValue: goal)
    self.editable = editable
  }

  private var currentGoal: SavingsGoal? {
    if let workspace { return workspace.goal(example.id) }
    return example
  }

  var body: some View {
    DreamScreen(
      title: Text(verbatim: currentGoal?.name ?? AppLanguage.text("Mi meta")),
      subtitle: currentGoal.map(status), leading: .back
    ) {
      if let goal = currentGoal {
        if goal.completed { completedContent(goal) } else { pendingContent(goal) }
        Text(workspace == nil ? "Datos de ejemplo."
          : "Completar la meta registra un gasto en tu alcancía.")
          .dreamFont(14.5, relativeTo: .footnote)
          .foregroundStyle(Palette.muted)
      } else {
        ContentUnavailableView("Meta no disponible", systemImage: "star.slash")
      }
    }
    .alert("¿Completaste tu meta?", isPresented: $showingConfirmation) {
      Button("Cancelar", role: .cancel) {}
      Button("¡Logré mi meta!") { Task { await complete() } }
        .disabled(currentGoal?.canComplete != true)
    } message: {
      if workspace == nil {
        Text("Esta es una confirmación de ejemplo.")
      } else if let goal = currentGoal {
        let amount = MovementWorkspace.amount(goal.target, currency: goal.currency)
        Text("Se registrará un gasto de \(amount) por «\(goal.name)».")
      }
    }
    .alert(
      confirmed ? "¡Lograste tu meta!" : "Solicitud enviada", isPresented: $showingCompleted
    ) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(verbatim: workspace == nil ? AppLanguage.text("Completaste el ejemplo.") : completedExpense)
    }
    .alert(
      "No pudimos actualizar la meta",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("Entendido", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
    .alert("¿Eliminar esta meta?", isPresented: $confirmingDeletion) {
      Button("Cancelar", role: .cancel) {}
      Button("Eliminar meta", role: .destructive) {
        Task {
          guard let workspace, !saving else { return }
          saving = true
          defer { saving = false }
          do {
            try await workspace.delete(example.id)
            dismiss()
          } catch {
            self.error = error.localizedDescription
          }
        }
      }
    } message: {
      Text("Se quitará la meta. El gasto registrado al completarla seguirá en el historial.")
    }
    .fullScreenCover(isPresented: $showingCelebration, onDismiss: { dismiss() }) {
      GoalCelebrationView(goal: celebratedGoal, avatar: avatar, balance: celebratedBalance)
    }
    .sheet(item: $editingGoal, onDismiss: {
      if wasDeleted { dismiss() }
    }) { goal in
      NavigationStack {
        CreateGoalExampleView(editing: goal, onDelete: {
          wasDeleted = true
          editingGoal = nil
        }) { draft in
          example = SavingsGoal(
            id: goal.id, bankName: goal.bankName, name: draft.name, available: goal.available,
            target: draft.target, targetDate: draft.targetDate, symbol: draft.symbol)
        }
        .environment(\.savingsGoalWorkspace, workspace)
      }
    }
  }

  private var avatar: BankAvatar {
    if let workspace { return workspace.avatar(for: example) }
    return ExamplePiggyBank.allCases.first { $0.name == example.bankName }?.bankAvatar ?? .unknown
  }

  private func status(_ goal: SavingsGoal) -> Text {
    if goal.completed { return Text("Meta completada") }
    guard let date = goal.targetDate else { return Text("En camino · sin fecha") }
    let text = date.formatted(
      Date.FormatStyle(locale: AppLanguage.currentLocale).day().month(.wide).year())
    return Text("Para el \(text)")
  }

  private func money(_ value: Int, of goal: SavingsGoal) -> String {
    MovementWorkspace.amount(value, currency: goal.currency)
  }

  private func progressBubble(_ goal: SavingsGoal) -> some View {
    DreamBubble(padding: layout.isTablet ? 16 : 11) {
      VStack(alignment: .leading, spacing: 0) {
        Text(goal.canComplete ? "¡Ya te alcanza!" : "Estás en camino")
          .dreamFont(14.5, .bold, relativeTo: .subheadline).foregroundStyle(Palette.muted)
        Text(verbatim: "\(goal.percent)%")
          .dreamFont(layout.isTablet ? 42 : 32, .heavy, relativeTo: .title)
          .foregroundStyle(Palette.green)
      }
    }
  }

  @ViewBuilder
  private func pendingContent(_ goal: SavingsGoal) -> some View {
    // En iPhone el avance va encima del camino para no tapar al personaje.
    if !layout.isTablet { progressBubble(goal) }
    GoalTrail(
      goal: goal, avatar: avatar, height: layout.isTablet ? 380 : 262, horizon: 0.46,
      showsTrees: true
    ) {
      if layout.isTablet { progressBubble(goal).padding(14) }
    }
    if goal.shared {
      HStack(spacing: 8) {
        Text(verbatim: goal.bankName).dreamFont(16, .bold)
        DreamTag.shared
      }
    }
    amounts(goal)
    if editable {
      Button { showingConfirmation = true } label: {
        DreamButtonLabel(
          "¡Logré mi meta!", systemImage: "checkmark.seal.fill",
          tone: goal.canComplete ? .success : .blue, height: 62, size: 20)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(!goal.canComplete || saving)
      if !goal.canComplete {
        Text("Podrás completar esta meta cuando tengas suficiente dinero disponible.")
          .dreamFont(14.5, relativeTo: .footnote)
          .foregroundStyle(Palette.muted)
      }
    }
    DreamPair {
      NavigationLink { WeeklySavingsExampleView(goal: goal) } label: {
        DreamButtonLabel("Ver cuánto ahorrar", systemImage: "calendar", tone: .blue, size: 16)
      }
      if editable {
        Button { editingGoal = goal } label: {
          DreamButtonLabel("Editar meta", systemImage: "pencil", tone: .soft, size: 16)
        }
      }
    }
    .buttonStyle(DreamPressStyle())
  }

  private func amounts(_ goal: SavingsGoal) -> some View {
    DreamPair(spacing: layout.isTablet ? 16 : 9) {
      amountCard("Tienes", money(goal.available, of: goal), color: Color(light: 0xCFF6E1, dark: 0x1B4A3A))
      amountCard("Te falta", money(goal.remaining, of: goal), color: Color(light: 0xFFE7E3, dark: 0x55303A))
      amountCard("Cuesta", money(goal.target, of: goal), color: Color(light: 0xFFF0C2, dark: 0x4D3E1B))
    }
  }

  private func amountCard(_ title: LocalizedStringKey, _ value: String, color: Color) -> some View {
    VStack(spacing: 2) {
      Text(title).dreamFont(14.5, .bold, relativeTo: .subheadline)
        .foregroundStyle(Palette.cardMuted)
      Text(verbatim: value).dreamFont(layout.isTablet ? 30 : 21, .heavy, relativeTo: .title3)
        .lineLimit(1).minimumScaleFactor(0.5)
    }
    .frame(maxWidth: .infinity)
    .dreamCard(color, padding: 12, radius: 20)
    .accessibilityElement(children: .combine)
  }

  @ViewBuilder
  private func completedContent(_ goal: SavingsGoal) -> some View {
    VStack(spacing: 12) {
      DreamPicture(symbol: goal.displaySymbol, size: layout.isTablet ? 160 : 120)
        .accessibilityHidden(true)
      HStack(spacing: 8) {
        DreamTile(systemImage: "checkmark", color: .green, size: 36)
        Text("Meta completada").dreamFont(21, .heavy, relativeTo: .title3)
      }
      Text(verbatim: money(goal.target, of: goal)).dreamFont(30, .heavy, relativeTo: .title)
        .foregroundStyle(Palette.green)
      if goal.shared { DreamTag.shared }
    }
    .frame(maxWidth: .infinity)
    .dreamCard(Palette.butter, padding: 24, radius: 28)
    if workspace?.administrator == true {
      Button { confirmingDeletion = true } label: {
        DreamButtonLabel("Eliminar meta", systemImage: "trash.fill", tone: .destructive)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(saving)
    }
  }

  private func complete() async {
    guard editable, !saving, let goal = currentGoal, goal.canComplete else { return }
    saving = true
    defer { saving = false }
    celebratedGoal = goal
    celebratedBalance = goal.available - goal.target
    do {
      if let workspace {
        confirmed = try await workspace.complete(goal.id)
      } else {
        example.completed = true
      }
      completedExpense = confirmed
        ? AppLanguage.format(
          "Anotamos el gasto de %@. Si está pendiente, se sincronizará.",
          MovementWorkspace.amount(goal.target, currency: goal.currency))
        : AppLanguage.text("El gasto y la meta se actualizarán cuando el administrador confirme la solicitud.")
      if confirmed && !reduceMotion {
        showingCelebration = true
      } else {
        showingCompleted = true
      }
    } catch {
      self.error = (error as? LocalizedError)?.errorDescription ?? "Vuelve a intentar."
    }
  }
}
