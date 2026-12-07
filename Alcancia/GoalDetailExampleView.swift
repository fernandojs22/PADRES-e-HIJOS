import SwiftUI

struct GoalDetailExampleView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.savingsGoalWorkspace) private var workspace
  @State private var example: SavingsGoal
  @State private var showingEdit = false
  @State private var showingConfirmation = false
  @State private var showingCompleted = false
  @State private var completedExpense = ""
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
    Group {
      if let goal = currentGoal {
        goalForm(goal)
      } else {
        ContentUnavailableView("Meta no disponible", systemImage: "star.slash")
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Mi meta")
    .navigationBarTitleDisplayMode(.inline)
    .alert("¿Completaste tu meta?", isPresented: $showingConfirmation) {
      Button("Cancelar", role: .cancel) {}
      Button("¡Logré mi meta!") { complete() }
        .disabled(currentGoal?.canComplete != true)
    } message: {
      if workspace == nil {
        Text("Esta es una confirmación de ejemplo.")
      } else if let goal = currentGoal {
        let amount = MovementWorkspace.amount(goal.target)
        Text("Se registrará un gasto de \(amount) por «\(goal.name)».")
      }
    }
    .alert("¡Lograste tu meta!", isPresented: $showingCompleted) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(workspace == nil ? "Completaste el ejemplo." : completedExpense)
    }
    .alert(
      "No pudimos completar la meta",
      isPresented: Binding(get: { error != nil }, set: { if !$0 { error = nil } })
    ) {
      Button("Entendido", role: .cancel) {}
    } message: {
      Text(error ?? "")
    }
    .sheet(isPresented: $showingEdit) {
      if let goal = currentGoal {
        NavigationStack {
          CreateGoalExampleView(editing: goal) { draft in
            example = SavingsGoal(
              id: goal.id, bankName: goal.bankName, name: draft.name, available: goal.available,
              target: draft.target, targetDate: draft.targetDate)
          }
          .environment(\.savingsGoalWorkspace, workspace)
        }
      }
    }
  }

  private func goalForm(_ goal: SavingsGoal) -> some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 5) {
            HStack {
              Text(goal.name).font(.title2.bold())
              if goal.shared { SharedPiggyBankBadge() }
            }
            Text(goal.completed ? "Meta completada" : "En camino").foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: goal.completed ? "checkmark.seal.fill" : "star.fill")
            .foregroundStyle(goal.completed ? .green : .orange)
            .padding(12)
            .background(Color.yellow.opacity(0.16), in: Circle())
        }
      }
      Section("Tu progreso") {
        LabeledContent("Objetivo", value: MovementWorkspace.amount(goal.target))
        LabeledContent("Disponible", value: MovementWorkspace.amount(goal.available))
        if !goal.completed {
          LabeledContent("Te falta", value: MovementWorkspace.amount(goal.remaining))
        }
        ProgressView(value: goal.progress)
          .tint(.green)
          .accessibilityLabel("Progreso de la meta")
        LabeledContent("Fecha deseada") {
          if let date = goal.targetDate {
            Text(date, format: .dateTime.day().month(.wide).year())
          } else {
            Text("Sin fecha")
          }
        }
        if !goal.completed {
          NavigationLink {
            WeeklySavingsExampleView(goal: goal)
          } label: {
            Label("Ver cuánto ahorrar", systemImage: "calendar")
          }
        }
      }
      if editable && !goal.completed {
        Section {
          Button { showingEdit = true } label: {
            Label("Editar meta", systemImage: "pencil")
              .font(.headline)
              .frame(maxWidth: .infinity)
          }
          Button { showingConfirmation = true } label: {
            Label("¡Logré mi meta!", systemImage: "checkmark.seal.fill")
              .font(.headline)
              .frame(maxWidth: .infinity)
          }
          .disabled(!goal.canComplete)
          .opacity(goal.canComplete ? 1 : 0.45)
        } footer: {
          if !goal.canComplete {
            Text("Podrás completar esta meta cuando tengas suficiente dinero disponible.")
          }
        }
      }
      Section {
        Text(workspace == nil ? "Datos de ejemplo."
          : "Completar la meta registra un gasto en tu alcancía.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
  }

  private func complete() {
    guard editable, let goal = currentGoal, goal.canComplete else { return }
    do {
      if let workspace {
        try workspace.complete(goal.id)
      } else {
        example.completed = true
      }
      completedExpense = "Guardamos el gasto de \(MovementWorkspace.amount(goal.target))."
      showingCompleted = true
    } catch {
      self.error = (error as? LocalizedError)?.errorDescription ?? "Vuelve a intentar."
    }
  }
}
