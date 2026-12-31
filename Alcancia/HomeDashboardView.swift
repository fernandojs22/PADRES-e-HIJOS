import SwiftUI

/// Inicio de ambos roles.
struct HomeDashboardView: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.dreamLayout) private var layout
  @Environment(\.savingsGoalWorkspace) private var goalWorkspace
  @Environment(\.movementWorkspace) private var workspace
  @Environment(\.movementReceiptBanner) private var movementReceiptBanner
  let role: AppRole
  let onExit: () -> Void
  let profile: (() -> AnyView)?
  let bankCards: (() -> AnyView)?
  let bankActions: (() -> AnyView)?
  let bankDetail: ((String) -> AnyView)?
  let administratorName: String?
  let openGoals: () -> Void
  let refresh: (() async -> Void)?

  private var spacing: CGFloat { layout.isTablet ? 20 : 14 }

  var body: some View {
    if let refresh {
      dashboard.refreshable { await refresh() }
    } else {
      dashboard
    }
  }

  private var dashboard: some View {
    DreamScreen(title: nil) {
      if let movementReceiptBanner { movementReceiptBanner(nil) }
      if role == .administrator { administratorContent } else { memberContent }
      #if DEBUG
        Text(verbatim: buildVersion)
          .dreamFont(12, .medium, relativeTo: .caption)
          .foregroundStyle(Palette.muted)
          .frame(maxWidth: .infinity)
      #endif
    }
  }

  private var buildVersion: String {
    #if DEBUG
      let configuration = "Debug"
    #else
      let configuration = "Release"
    #endif
    guard let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
    else { return configuration }
    return "\(configuration) \(version)"
  }

  // MARK: - Administrador

  private var administratorGreeting: String {
    let hour = Calendar.current.component(.hour, from: .now)
    let greeting: String
    switch hour {
    case 5..<12: greeting = AppLanguage.text("Buenos días")
    case 12..<19: greeting = AppLanguage.text("Buenas tardes")
    default: greeting = AppLanguage.text("Buenas noches")
    }
    let name = workspace == nil ? "Fernando" : administratorName
    return name.map { "\(greeting), \($0)" } ?? greeting
  }

  @ViewBuilder
  private var administratorContent: some View {
    administratorHero
    if !layout.isTablet { DreamSectionTitle("Tus alcancías") }
    if let bankCards { bankCards() }
    if let workspace {
      if workspace.personalBankAvailable { PiggyBankLink(member: .xavier) }
    } else {
      DreamGrid(
        items: ExamplePiggyBank.allCases.map(ExampleBankItem.init),
        columns: layout == .tabletLandscape ? 4 : 2
      ) { PiggyBankLink(member: $0.bank, compact: true) }
    }
    if let bankActions {
      bankActions()
    } else if workspace?.personalBankAvailable != false {
      DreamPair(spacing: layout.isTablet ? 16 : 12) {
        NavigationLink {
          AddMoneyView().environment(\.movementWorkspace, workspace)
        } label: {
          layout.isTablet ? MovementActionLabel.depositLarge : .deposit
        }
        NavigationLink {
          RegisterExpenseView().environment(\.movementWorkspace, workspace)
        } label: {
          layout.isTablet ? MovementActionLabel.expenseLarge : .expense
        }
      }
      .buttonStyle(DreamPressStyle())
    }
    if layout == .tabletLandscape {
      HStack(alignment: .top, spacing: 16) {
        activityCard
        goalsInProgressCard.frame(width: 360)
      }
      .fixedSize(horizontal: false, vertical: true)
    } else if layout.isTablet {
      activityCard
    } else {
      activityTitle
      activityRows(limit: 3).dreamCard(padding: 0)
    }
  }

  private var administratorHero: some View {
    let tablet = layout.isTablet
    return ZStack(alignment: .leading) {
      DreamLandscape(horizon: 0.68, showsSun: false, showsTrees: false)
      HStack(alignment: .center, spacing: tablet ? 6 : 4) {
        VStack(alignment: .leading, spacing: 6) {
          Text(verbatim: administratorGreeting)
            .dreamFont(tablet ? 38 : 26, .heavy, relativeTo: .largeTitle)
            .lineLimit(3).minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
          if tablet {
            Text("Así van las alcancías de tu familia.")
              .dreamFont(18, .semibold, relativeTo: .subheadline)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        DreamChest(width: tablet ? 190 : 92)
        if tablet {
          DreamCharacter(avatar: avatar, size: 180)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .offset(y: 14)
        } else {
          profileLink(size: 72)
        }
      }
      .padding(.leading, tablet ? 30 : 18)
      .padding(.trailing, 14)
      .padding(.vertical, tablet ? 0 : 14)
    }
    .frame(minHeight: tablet ? 200 : 128, maxHeight: tablet ? 200 : nil)
    .fixedSize(horizontal: false, vertical: true)
    .clipShape(RoundedRectangle(cornerRadius: tablet ? 32 : 26, style: .continuous))
  }

  private var activityTitle: some View {
    DreamSectionTitle("Actividad reciente") {
      NavigationLink("Ver todos") {
        FamilyHistoryView().environment(\.movementWorkspace, workspace)
      }
      .accessibilityLabel("Ver todos los movimientos")
    }
  }

  private var activityCard: some View {
    VStack(alignment: .leading, spacing: 4) {
      activityTitle
      activityRows(limit: 3).padding(.horizontal, -15)
    }
    .frame(maxHeight: .infinity, alignment: .top)
    .dreamCard(padding: 20, radius: 28)
  }

  private var goalsInProgress: [SavingsGoal] {
    guard let goalWorkspace else { return [.skates, .trip, .familyTrip] }
    return goalWorkspace.availableBanks().flatMap { goalWorkspace.goals(for: $0.id) }
      .filter { !$0.completed }
  }

  private var goalsInProgressCard: some View {
    let goals = Array(goalsInProgress.prefix(3))
    return VStack(alignment: .leading, spacing: 18) {
      DreamSectionTitle("Metas en camino") {
        Button("Ver metas", action: openGoals)
      }
      if goals.isEmpty {
        Text("Todavía no hay metas en camino.").dreamFont(15.5).foregroundStyle(Palette.muted)
      }
      ForEach(goals) { goal in
        NavigationLink { GoalDetailExampleView(goal: goal) } label: {
          GoalProgressRow(goal: goal, bankName: goal.bankName)
        }
        .buttonStyle(DreamPressStyle())
      }
    }
    .frame(maxHeight: .infinity, alignment: .top)
    .dreamCard(padding: 20, radius: 28)
  }

  // MARK: - Miembro

  private var avatar: BankAvatar {
    .profile(defaultAsset: role == .administrator ? "Avatar" : "Xavier")
  }

  private var memberName: String? {
    guard workspace != nil else { return "Xavier" }
    let linkedName = workspace?.personalBankAvailable == true ? "Xavier" : nil
    return goalWorkspace?.personalName ?? linkedName
  }

  private var linkedBankID: String { ExamplePiggyBank.xavier.name }

  private var personalBank: MovementWorkspace.BankOption? {
    guard let id = goalWorkspace?.personalBankID else { return nil }
    return goalWorkspace?.bank(id)
  }

  private var memberBalance: String? {
    guard workspace != nil else { return ExamplePiggyBank.xavier.balance }
    return personalBank.flatMap { bank in
      bank.balance.map { MovementWorkspace.amount($0, currency: bank.currency) }
    }
  }

  private var featuredGoal: SavingsGoal? {
    if let goalWorkspace {
      let bank = goalWorkspace.personalBankID ?? linkedBankID
      return goalWorkspace.goals(for: bank).first { !$0.completed }
    }
    return .skates
  }

  @ViewBuilder
  private var memberContent: some View {
    memberHero
    if layout == .tabletLandscape {
      HStack(alignment: .top, spacing: 16) {
        memberActions
        memberSharedBanks
      }
      HStack(alignment: .top, spacing: 16) {
        if let goal = featuredGoal { featuredGoalCard(goal) }
        memberActivityCard
      }
      .fixedSize(horizontal: false, vertical: true)
    } else {
      memberActions
      memberSharedBanks
      if let goal = featuredGoal { featuredGoalCard(goal) }
      if layout.isTablet {
        memberActivityCard
      } else {
        DreamSectionTitle("Movimientos recientes")
        activityRows(limit: 2).dreamCard(padding: 0)
        memberHistoryLink
      }
    }
  }

  @ViewBuilder
  private var memberHero: some View {
    if layout.isTablet {
      memberTabletHero
    } else {
      memberPhoneHero
    }
  }

  /// En iPhone cada pieza va en su propia franja para que nada quede encima de otra.
  private var memberPhoneHero: some View {
    VStack(alignment: .leading, spacing: 10) {
      memberGreeting(tablet: false)
      if let memberBalance { balanceLink(memberBalance) }
      HStack(alignment: .bottom, spacing: 0) {
        // La foto ya se ve arriba. Aquí solo entra un personaje recortado.
        if !dynamicTypeSize.isAccessibilitySize {
          DreamCharacter(avatar: avatar, size: 124, showsPhotos: false)
        }
        Spacer(minLength: 0)
        DreamMascot(width: 184).offset(x: 12, y: 8)
      }
      .padding(.bottom, -16)
    }
    .padding(16)
    .background { DreamLandscape(horizon: 0.56, showsSun: false, showsFlowers: false) }
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
  }

  private var memberTabletHero: some View {
    ZStack(alignment: .topLeading) {
      DreamLandscape(horizon: 0.58, showsSun: true, showsFlowers: true)
      HStack(alignment: .bottom, spacing: -20) {
        Spacer(minLength: 0)
        // Con texto muy grande el saldo ocupa el lugar del personaje.
        if !dynamicTypeSize.isAccessibilitySize {
          DreamCharacter(avatar: avatar, size: 270).offset(y: 22)
        }
        DreamMascot(width: 400).offset(x: 20, y: 14)
      }
      .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
      VStack(alignment: .leading, spacing: 18) {
        memberGreeting(tablet: true)
        if let memberBalance { balanceLink(memberBalance) }
      }
      .padding(30)
    }
    .frame(height: layout == .tabletPortrait ? 400 : 350)
    .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
  }

  private func memberGreeting(tablet: Bool) -> some View {
    HStack(alignment: .top, spacing: 12) {
      Group {
        if let memberName { Text("¡Hola, \(memberName)!") } else { Text("¡Hola!") }
      }
      .dreamFont(tablet ? 44 : 30, .heavy, relativeTo: .largeTitle)
      .lineLimit(2).minimumScaleFactor(0.6)
      .accessibilityAddTraits(.isHeader)
      .frame(maxWidth: .infinity, alignment: .leading)
      if !tablet { profileLink(size: 52) }
    }
  }

  @ViewBuilder
  private func balanceLink(_ balance: String) -> some View {
    let bubble = DreamBubble(padding: layout.isTablet ? 22 : 13, radius: layout.isTablet ? 30 : 22) {
      VStack(alignment: .leading, spacing: 2) {
        Text("Dinero que tienes").dreamFont(layout.isTablet ? 19 : 16, .bold)
        Text(verbatim: balance)
          .dreamFont(layout.isTablet ? 66 : 48, .heavy, relativeTo: .largeTitle)
          .foregroundStyle(Palette.green)
          .lineLimit(1).minimumScaleFactor(0.4)
      }
    }
    .accessibilityElement(children: .combine)
    let personalID = personalBank?.id
    if let bankDetail, let personalID, personalID != linkedBankID {
      NavigationLink { bankDetail(personalID) } label: { bubble }
        .buttonStyle(DreamPressStyle())
        .accessibilityHint("Abre el detalle de la alcancía")
    } else {
      NavigationLink {
        PiggyBankDetailView(member: .xavier).environment(\.movementWorkspace, workspace)
      } label: { bubble }
        .buttonStyle(DreamPressStyle())
        .accessibilityHint("Abre el detalle de la alcancía")
    }
  }

  @ViewBuilder
  private var memberActions: some View {
    if let bankActions {
      bankActions()
    } else {
      NavigationLink {
        RegisterExpenseView(member: .xavier).environment(\.movementWorkspace, workspace)
      } label: {
        MemberExpenseLabel()
      }
      .buttonStyle(DreamPressStyle())
    }
  }

  @ViewBuilder
  private var memberSharedBanks: some View {
    let showsLinkedBank = workspace?.personalBankAvailable == true
      && personalBank != nil && personalBank?.id != linkedBankID
    if bankCards != nil || showsLinkedBank || workspace == nil {
      VStack(spacing: 14) {
        if let bankCards { bankCards() }
        if showsLinkedBank { PiggyBankLink(member: .xavier) }
        if workspace == nil {
          NavigationLink { SharedPiggyBankExampleView(administrator: false) } label: {
            SharedBankRow(
              name: "Vacaciones", balance: ExamplePiggyBank.vacaciones.balance,
              avatar: ExamplePiggyBank.vacaciones.bankAvatar)
          }
          .buttonStyle(DreamPressStyle())
        }
      }
    }
  }

  private func featuredGoalCard(_ goal: SavingsGoal) -> some View {
    VStack(spacing: 10) {
      HStack(alignment: .firstTextBaseline) {
        Text("Mi meta: \(goal.name)").dreamFont(20, .heavy, relativeTo: .title3).lineLimit(2)
          .accessibilityAddTraits(.isHeader)
        Spacer(minLength: 8)
        Text(verbatim: "\(goal.percent)%").dreamFont(18, .bold, relativeTo: .headline)
          .foregroundStyle(Palette.green)
      }
      .padding(.horizontal, 4)
      GoalTrail(goal: goal, avatar: avatar, height: layout.isTablet ? 220 : 196)
      GoalLinks(goal: goal, primaryTone: .soft, secondaryTone: .lilac)
    }
    .frame(maxHeight: .infinity, alignment: .top)
    .dreamCard(padding: layout.isTablet ? 16 : 12, radius: layout.isTablet ? 28 : 24)
  }

  private var memberActivityCard: some View {
    VStack(alignment: .leading, spacing: 4) {
      DreamSectionTitle("Movimientos recientes")
      activityRows(limit: 3).padding(.horizontal, -15)
      Spacer(minLength: 4)
      memberHistoryLink
    }
    .dreamCard(padding: 20, radius: 28)
  }

  private var memberHistoryLink: some View {
    NavigationLink {
      if let workspace {
        FamilyHistoryView(readOnly: true).environment(\.movementWorkspace, workspace)
      } else {
        PersonalHistoryView()
      }
    } label: {
      DreamButtonLabel("Ver mis movimientos", systemImage: "clock.arrow.circlepath", tone: .soft)
    }
    .buttonStyle(DreamPressStyle())
  }

  // MARK: - Piezas compartidas

  @ViewBuilder
  private func activityRows(limit: Int) -> some View {
    Group {
      if let workspace {
        MovementListCard(entries: Array(workspace.historyEntries.prefix(limit)))
      } else {
        VStack(spacing: 0) {
          MovementRow(
            symbol: "💵", title: AppLanguage.text("Mesada semanal"),
            detail: role == .administrator ? "Xavier" : AppLanguage.text("Hoy"),
            amount: "+ $ 150", credit: true, showsChevron: false)
          DreamDivider()
          MovementRow(
            symbol: "🛒", title: AppLanguage.text("Gasto manual"),
            detail: role == .administrator ? "Josefina" : AppLanguage.text("Ayer"),
            amount: "− $ 80", credit: false, showsChevron: false)
        }
      }
    }
    .padding(.horizontal, 15)
    .padding(.vertical, 4)
  }

  private func profileLink(size: CGFloat) -> some View {
    NavigationLink {
      if let profile { profile() } else { ProfileExampleView(role: role, onExit: onExit) }
    } label: {
      DreamAvatar(avatar: avatar, size: size)
    }
    .buttonStyle(DreamPressStyle())
    .accessibilityLabel("Abrir Mi perfil")
  }
}

private struct ExampleBankItem: Identifiable {
  let bank: ExamplePiggyBank
  var id: String { bank.name }
}

/// Botón grande del miembro para anotar un gasto.
struct MemberExpenseLabel: View {
  @Environment(\.dreamLayout) private var layout

  var body: some View {
    DreamButtonLabel(
      "Anotar un gasto", systemImage: "pencil", tone: .coral, height: layout.isTablet ? 92 : 68,
      size: layout.isTablet ? 27 : 21)
  }
}

/// Alcancía compartida en Inicio del miembro.
struct SharedBankRow: View {
  @Environment(\.dreamLayout) private var layout
  let name: String
  let balance: String
  let avatar: BankAvatar

  var body: some View {
    HStack(spacing: 12) {
      DreamAvatar(avatar: avatar, size: layout.isTablet ? 64 : 56)
      VStack(alignment: .leading, spacing: 1) {
        Text(verbatim: name).dreamFont(17.5, .bold, relativeTo: .headline).lineLimit(2)
        Text(verbatim: balance).dreamFont(layout.isTablet ? 26 : 22, .heavy, relativeTo: .title2)
          .lineLimit(1).minimumScaleFactor(0.5)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      DreamTag.shared
    }
    .foregroundStyle(Palette.ink)
    .dreamCard(Palette.butter, padding: 14)
    .accessibilityElement(children: .combine)
  }
}

/// Los dos accesos que acompañan a una meta en camino.
struct GoalLinks: View {
  let goal: SavingsGoal
  var editable = true
  let primaryTone: DreamButtonTone
  let secondaryTone: DreamButtonTone
  var height: CGFloat = 48

  var body: some View {
    DreamPair(spacing: 8) {
      NavigationLink { GoalDetailExampleView(goal: goal, editable: editable) } label: {
        DreamButtonLabel(
          editable && !goal.shared ? "Ver mi meta" : "Ver la meta", tone: primaryTone,
          height: height, size: 15.5)
      }
      NavigationLink { WeeklySavingsExampleView(goal: goal) } label: {
        DreamButtonLabel("Cuánto ahorrar", tone: secondaryTone, height: height, size: 15.5)
      }
    }
    .buttonStyle(DreamPressStyle())
  }
}
