import SwiftUI

enum AppRole { case administrator, member }

private struct ReturnToRoleHomeKey: EnvironmentKey {
  static let defaultValue: (() -> Void)? = nil
}

extension EnvironmentValues {
  var returnToRoleHome: (() -> Void)? {
    get { self[ReturnToRoleHomeKey.self] }
    set { self[ReturnToRoleHomeKey.self] = newValue }
  }
}

struct HomeView: View {
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.savingsGoalWorkspace) private var goalWorkspace
  let role: AppRole
  var onExit: () -> Void = {}
  var profile: (() -> AnyView)?
  var bankCatalog: (() -> AnyView)?
  var bankCards: (() -> AnyView)?
  var bankActions: (() -> AnyView)?
  var bankDetail: ((String) -> AnyView)?
  var administratorName: String?
  var refresh: (() async -> Void)?
  @State private var selectedTab = HomeDestination.home
  @State private var navigationID = UUID()
  @State private var size = CGSize.zero
  @State private var keyboardVisible = false

  private func openTab(_ destination: HomeDestination) {
    navigationID = UUID()
    selectedTab = destination
  }

  private var layout: DreamLayout {
    guard UIDevice.current.userInterfaceIdiom == .pad, horizontalSizeClass == .regular,
      !dynamicTypeSize.isAccessibilitySize
    else { return .phone }
    return size.width >= 1_000 && size.width > size.height ? .tabletLandscape : .tabletPortrait
  }

  private var avatar: BankAvatar {
    .profile(defaultAsset: role == .administrator ? "Avatar" : "Xavier")
  }

  private var destinations: [HomeDestination] {
    let main: [HomeDestination] = role == .administrator
      ? [.home, .piggyBanks, .goals] : [.home, .goals]
    return layout == .phone ? main : main + [.profile]
  }

  private var profileDetail: String {
    if role == .administrator { return AppLanguage.text("Administrador") }
    return goalWorkspace?.personalName ?? AppLanguage.text("Miembro")
  }

  var body: some View {
    HStack(spacing: 0) {
      if layout == .tabletLandscape {
        HomeSidebar(
          role: role, destinations: destinations, selection: selectedTab, avatar: avatar,
          profileDetail: profileDetail, open: openTab)
      }
      NavigationStack {
        root.background { NavigationBottomInset(height: showsTabBar ? HomeTabBar.height : 0) }
      }
        .id(navigationID)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .overlay(alignment: .bottom) {
      if showsTabBar {
        HomeTabBar(
          destinations: destinations, selection: selectedTab, avatar: avatar,
          tablet: layout.isTablet, open: openTab)
          .padding(.bottom, 4)
      }
    }
    .background(Palette.background.ignoresSafeArea())
    .background {
      GeometryReader { geometry in
        Color.clear.onChange(of: geometry.size, initial: true) { _, value in size = value }
      }
      .ignoresSafeArea()
    }
    .environment(\.dreamLayout, layout)
    .environment(\.returnToRoleHome, { openTab(.home) })
    .onChange(of: layout) { _, updated in
      if updated == .phone && selectedTab == .profile { openTab(.home) }
    }
    .onReceive(NotificationCenter.default.publisher(
      for: UIResponder.keyboardWillShowNotification)) { _ in keyboardVisible = true }
    .onReceive(NotificationCenter.default.publisher(
      for: UIResponder.keyboardWillHideNotification)) { _ in keyboardVisible = false }
    .tint(Palette.ink)
  }

  private var showsTabBar: Bool { layout != .tabletLandscape && !keyboardVisible }

  @ViewBuilder
  private var root: some View {
    switch selectedTab {
    case .home:
      HomeDashboardView(
        role: role, onExit: onExit, profile: profile, bankCards: bankCards,
        bankActions: bankActions, bankDetail: bankDetail, administratorName: administratorName,
        openGoals: { openTab(.goals) }, refresh: refresh)
    case .piggyBanks:
      if let bankCatalog { bankCatalog() }
      else { PiggyBankListView(showsInvitationExamples: profile == nil) }
    case .goals:
      SavingsGoalsView(administrator: role == .administrator, refresh: refresh)
    case .profile:
      if let profile { profile() }
      else { ProfileExampleView(role: role, onExit: onExit) }
    }
  }
}

/// Lista de la demostración, sin datos de una familia real.
private struct PiggyBankListView: View {
  @Environment(\.movementWorkspace) private var workspace
  let showsInvitationExamples: Bool
  @State private var showingCreate = false
  @State private var showingInvite = false

  var body: some View {
    DreamScreen(
      title: Text("Tus alcancías"), subtitle: Text("Toca una para ver su dinero y sus metas.")
    ) {
      if let workspace {
        if workspace.personalBankAvailable {
          PiggyBankLink(member: .xavier)
        } else {
          DreamNote(text: "Aún no hay alcancías vinculadas.")
        }
      } else {
        ForEach(ExamplePiggyBank.allCases, id: \.self) { PiggyBankLink(member: $0) }
      }
      if showsInvitationExamples {
        AddPiggyBankMenu(
          create: { showingCreate = true }, invite: { showingInvite = true })
        InvitationStatusLink { InvitationStatusView() }
        Text("Datos de ejemplo: todavía no se crean ni comparten alcancías.")
          .dreamFont(14, relativeTo: .footnote)
          .foregroundStyle(Palette.muted)
      } else {
        Text("Invita a un miembro desde Mi perfil > Administrar familia.")
          .dreamFont(14, relativeTo: .footnote)
          .foregroundStyle(Palette.muted)
      }
    }
    .sheet(isPresented: $showingCreate) {
      NavigationStack {
        CreatePiggyBankView { showingCreate = false }
          .toolbar {
            ToolbarItem(placement: .cancellationAction) {
              Button("Cerrar") { showingCreate = false }
            }
          }
      }
    }
    .sheet(isPresented: $showingInvite) {
      NavigationStack {
        InviteMemberView { showingInvite = false }
          .toolbar {
            ToolbarItem(placement: .cancellationAction) {
              Button("Cerrar") { showingInvite = false }
            }
          }
      }
    }
  }
}

struct AddPiggyBankMenu: View {
  var createTitle: LocalizedStringKey = "Crear una alcancía"
  var canCreate = true
  /// En la cuadrícula de iPad aparece como una tarjeta punteada.
  var asCard = false
  let create: () -> Void
  let invite: () -> Void
  @State private var showingOptions = false

  var body: some View {
    Button { showingOptions = true } label: {
      if asCard {
        DreamAddCard(title: "Agregar alcancía", detail: "Para una persona o para compartir")
      } else {
        DreamButtonLabel("Agregar alcancía", systemImage: "plus.circle.fill")
      }
    }
    .buttonStyle(DreamPressStyle())
    .popover(isPresented: $showingOptions) {
      VStack(alignment: .leading, spacing: 0) {
        Text("Agregar alcancía").dreamFont(19, .heavy, relativeTo: .headline)
          .padding(.bottom, 6)
        Button {
          showingOptions = false
          create()
        } label: {
          option(createTitle, systemImage: "plus", color: .blue)
        }
        .disabled(!canCreate)
        .opacity(canCreate ? 1 : 0.45)
        DreamDivider()
        Button {
          showingOptions = false
          invite()
        } label: {
          option("Invitar a otra persona", systemImage: "person.badge.plus", color: .lilac)
        }
      }
      .buttonStyle(DreamPressStyle())
      .padding(20)
      .frame(width: 310)
      .fixedSize(horizontal: false, vertical: true)
      .foregroundStyle(Palette.ink)
      .presentationCompactAdaptation(.popover)
    }
  }

  private func option(
    _ title: LocalizedStringKey, systemImage: String, color: DreamTileColor
  ) -> some View {
    HStack(spacing: 12) {
      DreamTile(systemImage: systemImage, color: color, size: 38)
      Text(title).dreamFont(16, .bold)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .padding(.vertical, 10)
    .contentShape(Rectangle())
  }
}

/// Tarjeta punteada para agregar algo nuevo a una cuadrícula.
struct DreamAddCard: View {
  let title: LocalizedStringKey
  let detail: LocalizedStringKey

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
    VStack(spacing: 10) {
      DreamTile(systemImage: "plus", color: .blue, size: 68)
      Text(title).dreamFont(22, .heavy, relativeTo: .title3)
      Text(detail).dreamFont(15.5, .medium, relativeTo: .subheadline)
        .foregroundStyle(Palette.muted)
    }
    .multilineTextAlignment(.center)
    .foregroundStyle(Palette.ink)
    .padding(20)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(Color(hex: 0xF4F9FF), in: shape)
    .overlay {
      shape.strokeBorder(
        Color(hex: 0xA9C9F5), style: StrokeStyle(lineWidth: 4, dash: [9, 7]))
    }
    .contentShape(shape)
  }
}

/// Alcancía de ejemplo o vinculada antes de usar el catálogo familiar.
struct PiggyBankLink: View {
  @Environment(\.movementWorkspace) private var workspace
  let member: ExamplePiggyBank
  var compact = false

  var body: some View {
    NavigationLink {
      Group {
        if member == .vacaciones {
          SharedPiggyBankExampleView(administrator: true)
        } else {
          PiggyBankDetailView(member: member)
        }
      }
      .environment(\.movementWorkspace, workspace)
    } label: {
      if compact { DreamBankCard(bank: presentation) } else { DreamBankRow(bank: presentation) }
    }
    .buttonStyle(DreamPressStyle())
    .accessibilityHint("Abre el detalle de la alcancía")
  }

  private var presentation: BankPresentation {
    let shared = member == .vacaciones
    return BankPresentation(
      id: member.name,
      name: workspace == nil ? member.name : AppLanguage.text("Alcancía vinculada"),
      balance: workspace.map { MovementWorkspace.amount($0.balance(for: member)) }
        ?? member.balance,
      shared: shared, avatar: member.bankAvatar,
      tint: shared ? .sun : (member == .fernando ? .sky : (member == .xavier ? .mint : .pink)))
  }
}

struct HomeView_Previews: PreviewProvider {
  static var previews: some View {
    Group {
      HomeView(role: .administrator)
      HomeView(role: .member)
    }
  }
}
