// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI

struct ClassicSavingsGoalsView: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.savingsGoalWorkspace) private var workspace
  var administrator = false
  var refresh: (() async -> Void)? = nil
  @State private var selectedBank: String?
  private let ink = ClassicPalette.ink

  private var isWideTablet: Bool {
    UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
      && !dynamicTypeSize.isAccessibilitySize
  }

  private var banks: [MovementWorkspace.BankOption] { workspace?.availableBanks() ?? [] }

  private var destination: MovementWorkspace.BankOption? {
    if administrator {
      return banks.first { $0.id == selectedBank }
    }
    return banks.first { $0.id == workspace?.personalBankID }
  }

  private var goals: [SavingsGoal] {
    if let workspace {
      if administrator, let destination { return workspace.goals(for: destination.id) }
      return banks.flatMap { workspace.goals(for: $0.id) }
    }
    return [SavingsGoal.skates, .trip, .familyTrip, .book].filter {
      administrator ? selectedBank == nil || $0.bankName == selectedBank : $0.bankName == "Xavier"
    }
  }

  var body: some View {
    if let refresh {
      content.refreshable { await refresh() }
    } else {
      content
    }
  }

  private var content: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Text(administrator ? "Metas de ahorro" : "Mis metas")
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        Text("Cada paso te acerca a lo que quieres lograr.")
          .foregroundStyle(.secondary)

        if administrator {
          let stacked = dynamicTypeSize.isAccessibilitySize
          let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout())
          layout {
            Text("Alcancía").font(.headline)
              .accessibilityHidden(true)
            if !stacked { Spacer() }
            Picker("Alcancía", selection: $selectedBank) {
              Text("Todas").tag(nil as String?)
              if workspace == nil {
                Text("Fernando").tag("Fernando")
                Text("Xavier").tag("Xavier")
                Text("Josefina").tag("Josefina")
                Label("Vacaciones", systemImage: "person.2.fill").tag("Vacaciones")
              } else {
                ForEach(banks) { bank in
                  if bank.shared { Label(bank.name, systemImage: "person.2.fill").tag(bank.id) }
                  else { Text(bank.name).tag(bank.id) }
                }
              }
            }
            .accessibilityValue(
              destination.map { $0.shared ? $0.name + ", compartida" : $0.name }
                ?? (selectedBank == "Vacaciones" ? "Vacaciones, compartida" : selectedBank ?? "Todas"))
            .fixedSize(horizontal: !stacked, vertical: false)
          }
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(16)
          .background(ClassicPalette.surface, in: RoundedRectangle(cornerRadius: 18))
        }

        NavigationLink {
          let exampleName = administrator ? selectedBank : nil
          ClassicCreateGoalExampleView(
            piggyBankName: workspace == nil ? exampleName : destination?.name,
            bankID: destination?.id, allowsBankSelection: administrator && selectedBank == nil)
        } label: {
          Label(administrator ? "Crear una meta" : "Crear mi meta", systemImage: "plus.circle.fill")
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(18)
            .background(ClassicPalette.inkFill, in: RoundedRectangle(cornerRadius: 18))
        }
        .disabled(workspace != nil && (administrator ? banks.isEmpty : destination == nil))
        if workspace != nil && (administrator ? banks.isEmpty : destination == nil) {
          Text(administrator ? "Las alcancías aparecerán cuando termine de comprobarse el acceso."
            : "La alcancía personal aparecerá cuando termine de comprobarse el acceso.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }

        goalSection("En camino", goals: goals.filter { !$0.completed })
        goalSection("Completadas", goals: goals.filter(\.completed))

        Text(workspace == nil ? "Metas de ejemplo."
          : "Al completar una meta, verás su gasto en el historial.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: isWideTablet ? 1000 : 600, alignment: .leading)
      .padding(20)
    }
    .background(ClassicPalette.background.ignoresSafeArea())
    .foregroundStyle(ink)
    .onChange(of: banks.map(\.id), initial: true) { _, identifiers in
      if workspace != nil, let selectedBank, !identifiers.contains(selectedBank) {
        self.selectedBank = nil
      }
    }
    .navigationTitle("Metas")
    .navigationBarTitleDisplayMode(.inline)
  }

  @ViewBuilder
  private func goalSection(_ title: String, goals: [SavingsGoal]) -> some View {
    Text(verbatim: AppLanguage.text(title))
      .font(.title2.bold())
      .accessibilityAddTraits(.isHeader)
    if goals.isEmpty {
      let empty = title == "En camino"
        ? "Todavía no hay metas en camino." : "Todavía no hay metas completadas."
      Text(verbatim: AppLanguage.text(empty))
        .foregroundStyle(.secondary)
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ClassicPalette.surface, in: RoundedRectangle(cornerRadius: 20))
    }
    LazyVGrid(
      columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: isWideTablet ? 2 : 1),
      spacing: 16
    ) {
      ForEach(goals) { goal in
        VStack(alignment: .leading, spacing: 12) {
          ClassicSavingsGoalSummary(goal: goal)
          if (administrator && selectedBank == nil) || (!administrator && goal.shared) {
            Label(goal.bankName, systemImage: goal.shared ? "person.2.fill" : "tag")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
          NavigationLink {
            ClassicGoalDetailExampleView(goal: goal, editable: administrator || !goal.shared)
          } label: {
            Label(administrator || goal.shared ? "Ver la meta" : "Ver mi meta", systemImage: "info.circle")
              .font(.headline)
          }
          if !goal.completed {
            NavigationLink {
              ClassicWeeklySavingsExampleView(goal: goal)
            } label: {
              Label("Ver cuánto ahorrar", systemImage: "calendar")
                .font(.headline)
            }
          }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(ClassicPalette.surface, in: RoundedRectangle(cornerRadius: 20))
      }
    }
  }
}

struct ClassicSavingsGoalSummary: View {
  let goal: SavingsGoal

  var body: some View {
    HStack(spacing: 14) {
      Group {
        if goal.name == "Patines" && !goal.completed {
          Image("Skate")
            .resizable()
            .scaledToFit()
        } else {
          Image(systemName: goal.completed ? "checkmark.seal.fill" : "star.fill")
            .font(.title)
            .foregroundStyle(goal.completed ? .green : .orange)
        }
      }
      .frame(width: 68, height: 68)
      .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
      .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 5) {
        HStack {
          Text(goal.name).font(.headline)
          if goal.shared { ClassicSharedPiggyBankBadge() }
        }
        if goal.completed {
          let amount = MovementWorkspace.amount(goal.target, currency: goal.currency)
          Text("Meta completada · \(amount)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
        } else {
          let available = MovementWorkspace.amount(goal.available, currency: goal.currency)
          let target = MovementWorkspace.amount(goal.target, currency: goal.currency)
          Text("\(available) de \(target)")
            .font(.subheadline)
            .foregroundStyle(.secondary)
          ProgressView(value: goal.progress)
            .tint(ClassicPalette.green)
            .accessibilityLabel("Progreso de \(goal.name)")
        }
      }
    }
  }
}
