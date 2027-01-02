import SwiftUI

struct SavingsGoalsView: View {
  @Environment(\.dreamLayout) private var layout
  @Environment(\.savingsGoalWorkspace) private var workspace
  var administrator = false
  var refresh: (() async -> Void)? = nil
  @State private var selectedBank: String?

  private var banks: [MovementWorkspace.BankOption] { workspace?.availableBanks() ?? [] }

  /// Alcancías del filtro. La demostración usa nombres de ejemplo.
  private var filterBanks: [MovementWorkspace.BankOption] {
    guard workspace == nil else { return banks }
    return ExamplePiggyBank.allCases.map {
      .init(id: $0.name, name: $0.name, shared: $0 == .vacaciones)
    }
  }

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

  private var pending: [SavingsGoal] { goals.filter { !$0.completed } }
  /// Las completadas más recientes van primero.
  private var completed: [SavingsGoal] {
    goals.filter(\.completed).sorted {
      ($0.completedDate ?? .distantPast) > ($1.completedDate ?? .distantPast)
    }
  }

  /// El miembro ve primero su meta propia, dibujada como un camino.
  private var featured: SavingsGoal? {
    administrator ? nil : pending.first { !$0.shared } ?? pending.first
  }

  private var cannotCreate: Bool {
    workspace != nil && (administrator ? banks.isEmpty : destination == nil)
  }

  var body: some View {
    if let refresh {
      content.refreshable { await refresh() }
    } else {
      content
    }
  }

  private var content: some View {
    DreamScreen(
      title: Text(administrator ? "Metas de ahorro" : "Mis metas"),
      subtitle: Text("Cada paso te acerca a lo que quieres lograr.")
    ) {
      if layout.isTablet { createLink.frame(width: 240) }
    } content: {
      if administrator { filters }
      if !layout.isTablet { createLink }
      if cannotCreate {
        Text(administrator ? "Las alcancías aparecerán cuando termine de comprobarse el acceso."
          : "La alcancía personal aparecerá cuando termine de comprobarse el acceso.")
          .dreamFont(14.5, relativeTo: .footnote)
          .foregroundStyle(Palette.muted)
      }
      if let featured { featuredCard(featured) }
      let others = pending.filter { $0.id != featured?.id }
      if pending.isEmpty { emptyMessage("Todavía no hay metas en camino.") }
      goalPages(others, label: "Metas en progreso") { goalCard($0) }
      DreamSectionTitle("Completadas")
      if completed.isEmpty { emptyMessage("Todavía no hay metas completadas.") }
      goalPages(completed, label: "Metas completadas") { completedRow($0) }
      Text(workspace == nil ? "Metas de ejemplo."
        : "Al completar una meta, verás su gasto en el historial.")
        .dreamFont(14.5, relativeTo: .footnote)
        .foregroundStyle(Palette.muted)
    }
    .onChange(of: banks.map(\.id), initial: true) { _, identifiers in
      if workspace != nil, let selectedBank, !identifiers.contains(selectedBank) {
        self.selectedBank = nil
      }
    }
  }

  /// Dos metas a la vista; las demás se deslizan de lado.
  private func goalPages<Card: View>(
    _ items: [SavingsGoal], label: LocalizedStringKey,
    @ViewBuilder card: @escaping (SavingsGoal) -> Card
  ) -> some View {
    let spacing: CGFloat = layout.isTablet ? 18 : 12
    return DreamPager(items: items, pageSize: 2, spacing: spacing, label: label) { page in
      DreamGrid(
        items: page, columns: layout.isTablet ? 2 : 1, spacing: spacing, stretchesLastRow: false
      ) { card($0) }
    }
    .id(selectedBank)
  }

  private var filters: some View {
    ScrollView(.horizontal, showsIndicators: false) {
      HStack(spacing: 8) {
        DreamChip(title: Text("Todas"), selected: selectedBank == nil) { selectedBank = nil }
        ForEach(filterBanks) { bank in
          DreamChip(title: Text(verbatim: bank.name), selected: selectedBank == bank.id) {
            selectedBank = bank.id
          }
          .accessibilityValue(bank.shared ? Text("Compartida") : Text(verbatim: ""))
        }
      }
      .padding(.horizontal, 18)
    }
    .padding(.horizontal, -18)
    .accessibilityElement(children: .contain)
    .accessibilityLabel("Alcancía")
  }

  private var createLink: some View {
    NavigationLink {
      let exampleName = administrator ? selectedBank : nil
      CreateGoalExampleView(
        piggyBankName: workspace == nil ? exampleName : destination?.name,
        bankID: destination?.id, allowsBankSelection: administrator && selectedBank == nil)
    } label: {
      DreamButtonLabel(
        administrator ? "Crear una meta" : "Crear mi meta", systemImage: "plus.circle.fill")
    }
    .buttonStyle(DreamPressStyle())
    .disabled(cannotCreate)
  }

  private func emptyMessage(_ text: LocalizedStringKey) -> some View {
    Text(text).dreamFont(15.5).foregroundStyle(Palette.muted)
      .frame(maxWidth: .infinity, alignment: .leading)
      .dreamCard()
  }

  private func avatar(for goal: SavingsGoal) -> BankAvatar {
    if let workspace { return workspace.avatar(for: goal) }
    return ExamplePiggyBank.allCases.first { $0.name == goal.bankName }?.bankAvatar ?? .unknown
  }

  private func editable(_ goal: SavingsGoal) -> Bool { administrator || !goal.shared }

  private func featuredCard(_ goal: SavingsGoal) -> some View {
    VStack(spacing: 12) {
      HStack(alignment: .firstTextBaseline) {
        Text(verbatim: goal.name).dreamFont(layout.isTablet ? 26 : 22, .heavy, relativeTo: .title2)
          .lineLimit(2)
          .accessibilityAddTraits(.isHeader)
        Spacer(minLength: 8)
        if goal.canComplete {
          DreamTag.affordable
        } else {
          Text(verbatim: "\(goal.percent)%").dreamFont(20, .bold, relativeTo: .headline)
            .foregroundStyle(Palette.green)
        }
      }
      .padding(.horizontal, 4)
      GoalTrail(goal: goal, avatar: avatar(for: goal), height: layout.isTablet ? 320 : 196)
      GoalLinks(
        goal: goal, editable: editable(goal), primaryTone: goal.canComplete ? .success : .blue,
        secondaryTone: .soft, height: 52)
    }
    .dreamCard(padding: layout.isTablet ? 18 : 12, radius: layout.isTablet ? 30 : 24)
  }

  private func goalCard(_ goal: SavingsGoal) -> some View {
    let tablet = layout.isTablet
    let content = tablet
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 14))
      : AnyLayout(HStackLayout(alignment: .center, spacing: 12))
    return VStack(spacing: 12) {
      content {
        DreamPicture(symbol: goal.displaySymbol, size: tablet ? 104 : 76)
          .frame(maxWidth: tablet ? .infinity : 104, minHeight: tablet ? 160 : 104)
          .background(
            DreamArtwork.goalBackground(goal.displaySymbol),
            in: RoundedRectangle(cornerRadius: 22, style: .continuous))
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 6) {
          HStack(spacing: 7) {
            DreamAvatar(avatar: avatar(for: goal), size: 30, border: 2)
            Text(verbatim: goal.bankName).dreamFont(14.5, .bold, relativeTo: .subheadline)
              .foregroundStyle(Palette.muted).lineLimit(1)
          }
          Text(verbatim: goal.name).dreamFont(19, .heavy, relativeTo: .title3).lineLimit(2)
          if goal.canComplete { DreamTag.affordable }
          HStack(spacing: 0) {
            GoalAmountText(goal: goal)
            Text(verbatim: " · \(goal.percent)%")
          }
          .dreamFont(14.5, .medium, relativeTo: .subheadline)
          .foregroundStyle(Palette.muted)
          .lineLimit(1).minimumScaleFactor(0.7)
          DreamProgressBar(value: goal.progress, height: 12)
            .accessibilityLabel(Text("Progreso de \(goal.name)"))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      if tablet { Spacer(minLength: 0) }
      GoalLinks(
        goal: goal, editable: editable(goal), primaryTone: goal.canComplete ? .success : .soft,
        secondaryTone: .lilac)
    }
    .frame(maxHeight: tablet ? .infinity : nil, alignment: .top)
    .dreamCard(padding: tablet ? 16 : 14, radius: tablet ? 28 : 24)
  }

  private func completedRow(_ goal: SavingsGoal) -> some View {
    NavigationLink {
      GoalDetailExampleView(goal: goal, editable: editable(goal))
    } label: {
      HStack(spacing: 12) {
        DreamPictureTile(symbol: goal.displaySymbol, size: 52)
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: goal.name).dreamFont(17, .bold, relativeTo: .headline).lineLimit(2)
          HStack(spacing: 0) {
            Text("Meta completada · \(MovementWorkspace.amount(goal.target, currency: goal.currency))")
          }
          .dreamFont(14.5, .medium, relativeTo: .subheadline)
          .foregroundStyle(Palette.muted)
          if administrator || goal.shared {
            Text(verbatim: goal.bankName).dreamFont(13, .medium, relativeTo: .caption)
              .foregroundStyle(Palette.muted)
          }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        DreamTile(systemImage: "checkmark", color: .green, size: 38)
      }
      .foregroundStyle(Palette.ink)
      .dreamCard(padding: 13)
      .accessibilityElement(children: .combine)
    }
    .buttonStyle(DreamPressStyle())
  }
}

#Preview {
  NavigationStack { SavingsGoalsView() }
}
