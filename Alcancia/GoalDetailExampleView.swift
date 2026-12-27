import AVKit
import SwiftUI

struct GoalDetailExampleView: View {
  @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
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
    .navigationTitle(currentGoal?.shared == true ? "Meta compartida" : "Mi meta")
    .navigationBarTitleDisplayMode(.inline)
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
      GoalCelebrationView()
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
            target: draft.target, targetDate: draft.targetDate)
        }
        .environment(\.savingsGoalWorkspace, workspace)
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
        LabeledContent(
          "Objetivo", value: MovementWorkspace.amount(goal.target, currency: goal.currency))
        LabeledContent(
          "Disponible", value: MovementWorkspace.amount(goal.available, currency: goal.currency))
        if !goal.completed {
          LabeledContent(
            "Te falta", value: MovementWorkspace.amount(goal.remaining, currency: goal.currency))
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
          Button {
            editingGoal = goal
          } label: {
            Label("Editar meta", systemImage: "pencil")
              .font(.headline)
              .frame(maxWidth: .infinity)
          }
          Button { showingConfirmation = true } label: {
            Label("¡Logré mi meta!", systemImage: "checkmark.seal.fill")
              .font(.headline)
              .frame(maxWidth: .infinity)
          }
          .buttonStyle(PrimaryActionButtonStyle())
          .listRowBackground(Color.clear)
          .disabled(!goal.canComplete || saving)
        } footer: {
          if !goal.canComplete {
            Text("Podrás completar esta meta cuando tengas suficiente dinero disponible.")
          }
        }
      }
      if goal.completed, workspace?.administrator == true {
        Section {
          Button("Eliminar meta", systemImage: "trash", role: .destructive) {
            confirmingDeletion = true
          }
          .disabled(saving)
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

  private func complete() async {
    guard editable, !saving, let goal = currentGoal, goal.canComplete else { return }
    saving = true
    defer { saving = false }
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


private struct GoalCelebrationView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var player: AVPlayer?

  var body: some View {
    Group {
      if let player {
        FullScreenCelebrationPlayer(player: player)
          .ignoresSafeArea()
          .accessibilityLabel("Celebración de meta completada")
      } else {
        Color.black.ignoresSafeArea()
      }
    }
    .task {
      guard let url = Bundle.main.url(forResource: "celebracion-meta", withExtension: "mp4") else {
        dismiss()
        return
      }
      let player = AVPlayer(url: url)
      self.player = player
      player.play()
    }
    .onReceive(
      NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)
    ) { notification in
      guard let item = notification.object as? AVPlayerItem,
        item === player?.currentItem else { return }
      dismiss()
    }
    .onReceive(
      NotificationCenter.default.publisher(for: .AVPlayerItemFailedToPlayToEndTime)
    ) { notification in
      guard let item = notification.object as? AVPlayerItem,
        item === player?.currentItem else { return }
      dismiss()
    }
    .onDisappear { player?.pause() }
  }
}

private struct FullScreenCelebrationPlayer: UIViewRepresentable {
  let player: AVPlayer

  func makeUIView(context: Context) -> CelebrationPlayerView {
    let view = CelebrationPlayerView()
    view.playerLayer.videoGravity = .resizeAspectFill
    view.playerLayer.player = player
    return view
  }

  func updateUIView(_ view: CelebrationPlayerView, context: Context) {
    view.playerLayer.player = player
  }
}

private final class CelebrationPlayerView: UIView {
  override class var layerClass: AnyClass { AVPlayerLayer.self }
  var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}
