import SwiftUI

enum AppRole { case administrator, member }

enum Palette {
  static let ink = Color(red: 0.13, green: 0.10, blue: 0.31)
  static let mint = Color(red: 0.77, green: 0.96, blue: 0.87)
  static let coral = Color(red: 1.0, green: 0.40, blue: 0.37)
  static let background = Color(red: 0.99, green: 0.97, blue: 0.95)
  static let green = Color(red: 0.04, green: 0.55, blue: 0.30)
}

enum MovementActionLabel: View {
  case deposit
  case expense

  var body: some View {
    let isDeposit = self == .deposit
    Label(isDeposit ? "Poner dinero" : "Anotar un gasto",
          systemImage: isDeposit ? "plus" : "pencil")
      .primaryActionAppearance(isDeposit ? Palette.ink : Palette.coral)
  }
}

struct PrimaryActionButtonStyle: ButtonStyle {
  @Environment(\.isEnabled) private var isEnabled

  var color = Palette.ink
  var labelColor = Color.white

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .primaryActionAppearance(color, labelColor: labelColor)
      .opacity(isEnabled ? (configuration.isPressed ? 0.75 : 1) : 0.45)
  }
}

private extension View {
  func primaryActionAppearance(_ color: Color, labelColor: Color = .white) -> some View {
    font(.headline)
      .foregroundStyle(labelColor)
      .frame(maxWidth: .infinity)
      .padding(18)
      .background(color, in: RoundedRectangle(cornerRadius: 18))
  }
}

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
  private enum Destination: Hashable {
    case home
    case piggyBanks
    case goals
    case profile
  }

  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
  let role: AppRole
  var onExit: () -> Void = {}
  var profile: (() -> AnyView)?
  var bankCatalog: (() -> AnyView)?
  var bankCards: (() -> AnyView)?
  var bankActions: (() -> AnyView)?
  var administratorName: String?
  var refresh: (() async -> Void)?
  @State private var selectedTab: Destination = .home
  @State private var navigationID = UUID()

  private func openTab(_ destination: Destination) {
    navigationID = UUID()
    selectedTab = destination
  }

  var body: some View {
    Group {
      if UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular {
        tabletLayout
      } else {
        phoneTabs
      }
    }
    .environment(\.returnToRoleHome, { openTab(.home) })
    .onChange(of: horizontalSizeClass) { _, size in
      if size != .regular && selectedTab == .profile { openTab(.home) }
    }
    .tint(Palette.ink)
  }

  private var phoneTabs: some View {
    TabView(selection: Binding(get: { selectedTab }, set: openTab)) {
      tabRoot { dashboard }
        .tabItem { Label("Inicio", systemImage: "house") }
        .tag(Destination.home)
      if role == .administrator {
        tabRoot { banks }
          .tabItem { Label("Alcancías", systemImage: "star") }
          .tag(Destination.piggyBanks)
      }
      tabRoot { goals }
        .tabItem { Label("Metas", systemImage: "target") }
        .tag(Destination.goals)
    }
  }

  private var tabletLayout: some View {
    HStack(spacing: 0) {
      VStack(alignment: .leading, spacing: 12) {
        HStack(spacing: 10) {
          Image("WelcomeChestTransparent")
            .resizable().scaledToFit().frame(width: 40, height: 40)
            .accessibilityHidden(true)
          Text(verbatim: "Cofre de Sueños").font(.headline)
        }
        .padding(.bottom, 20)
        sidebarButton("Inicio", systemImage: "house", destination: .home)
        if role == .administrator {
          sidebarButton("Alcancías", systemImage: "star", destination: .piggyBanks)
        }
        sidebarButton("Metas", systemImage: "target", destination: .goals)
        Spacer(minLength: 20)
        Button { openTab(.profile) } label: {
          HStack(spacing: 12) {
            Group {
              if let profilePhotoStorageKey {
                ProfileAvatar(storageKey: profilePhotoStorageKey,
                  defaultAsset: role == .administrator ? "Avatar" : "Xavier")
              } else {
                Image(role == .administrator ? "Avatar" : "Xavier")
                  .resizable().scaledToFit()
              }
            }
            .frame(width: 48, height: 48).clipShape(Circle()).accessibilityHidden(true)
            VStack(alignment: .leading) {
              Text("Mi perfil").font(.headline)
              Text(role == .administrator ? "Administrador" : "Miembro")
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
          }
          .padding(8)
          .background(selectedTab == .profile ? Color.white : Color.clear,
            in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
      }
      .padding(20)
      .frame(width: 230)
      .frame(maxHeight: .infinity, alignment: .topLeading)
      .background(Color.purple.opacity(0.08))
      tabRoot {
        switch selectedTab {
        case .home: dashboard
        case .piggyBanks: banks
        case .goals: goals
        case .profile:
          if let profile { profile() }
          else { ProfileExampleView(role: role, onExit: onExit) }
        }
      }
      .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    .foregroundStyle(Palette.ink)
    .background(Palette.background.ignoresSafeArea())
  }

  private func sidebarButton(
    _ title: LocalizedStringKey, systemImage: String, destination: Destination
  ) -> some View {
    Button { openTab(destination) } label: {
      Label(title, systemImage: systemImage)
        .font(.headline)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(selectedTab == destination ? Color.white : Color.clear,
          in: RoundedRectangle(cornerRadius: 14))
    }
    .buttonStyle(.plain)
    .accessibilityAddTraits(selectedTab == destination ? .isSelected : [])
  }

  private var dashboard: some View {
    DashboardView(
      role: role, onExit: onExit, profile: profile, bankCards: bankCards,
      bankActions: bankActions, administratorName: administratorName, refresh: refresh)
  }

  @ViewBuilder private var banks: some View {
    if let bankCatalog { bankCatalog() }
    else { PiggyBankListView(showsInvitationExamples: profile == nil) }
  }

  private var goals: some View {
    SavingsGoalsView(administrator: role == .administrator, refresh: refresh)
  }

  private func tabRoot<Content: View>(@ViewBuilder content: () -> Content) -> some View {
    ZStack {
      NavigationStack(root: content)
        .id(navigationID)
    }
  }
}

private struct PiggyBankListView: View {
  @Environment(\.movementWorkspace) private var workspace
  let showsInvitationExamples: Bool
  @State private var showingCreate = false
  @State private var showingInvite = false

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Text("Tus alcancías")
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        Text("Aquí puedes ver las alcancías de tu familia y cuánto tienen disponible.")
          .font(.subheadline)
          .foregroundStyle(.secondary)
        if let workspace {
          if workspace.personalBankAvailable {
            PiggyBankLink(member: .xavier)
          } else {
            Label("Aún no hay alcancías vinculadas.", systemImage: "tray")
          }
        } else {
          PiggyBankLink(member: .fernando)
          PiggyBankLink(member: .xavier)
          PiggyBankLink(member: .josefina)
          SharedPiggyBankExampleLink(administrator: true)
        }
        if showsInvitationExamples {
          exampleActions
        } else {
          Text("Invita a un miembro desde Mi perfil > Administrar familia.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
      .frame(maxWidth: 600, alignment: .leading)
      .padding(20)
    }
    .background(Palette.background.ignoresSafeArea())
    .foregroundStyle(Palette.ink)
    .navigationTitle("Alcancías")
    .navigationBarTitleDisplayMode(.inline)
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

  private var exampleActions: some View {
    VStack(alignment: .leading, spacing: 20) {
      AddPiggyBankMenu(
        create: { showingCreate = true }, invite: { showingInvite = true })
      InvitationStatusLink { InvitationStatusView() }
      Text("Datos de ejemplo: todavía no se crean ni comparten alcancías.")
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
  }
}

struct AddPiggyBankMenu: View {
  var createTitle = "Crear una alcancía"
  var canCreate = true
  let create: () -> Void
  let invite: () -> Void
  @State private var showingOptions = false

  var body: some View {
    Button {
      showingOptions = true
    } label: {
      Label("Agregar alcancía", systemImage: "plus.circle.fill")
        .font(.headline)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(Palette.ink, in: RoundedRectangle(cornerRadius: 18))
    }
    .popover(isPresented: $showingOptions, arrowEdge: .bottom) {
      VStack(alignment: .leading, spacing: 0) {
        Text("Agregar alcancía")
          .font(.headline)
          .padding(.bottom, 12)
        Button {
          showingOptions = false
          create()
        } label: {
          Label(createTitle, systemImage: "plus.circle")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
        }
        .disabled(!canCreate)
        Divider()
        Button {
          showingOptions = false
          invite()
        } label: {
          Label("Invitar a otra persona", systemImage: "person.badge.plus")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 12)
        }
      }
      .padding(20)
      .frame(width: 290)
      .foregroundStyle(Palette.ink)
      .presentationCompactAdaptation(.popover)
    }
  }
}

private struct DashboardView: View {
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
  @Environment(\.savingsGoalWorkspace) private var goalWorkspace
  @Environment(\.movementWorkspace) private var workspace
  @Environment(\.movementReceiptBanner) private var movementReceiptBanner
  let role: AppRole
  let onExit: () -> Void
  let profile: (() -> AnyView)?
  let bankCards: (() -> AnyView)?
  let bankActions: (() -> AnyView)?
  let administratorName: String?
  let refresh: (() async -> Void)?

  private var usesTabletSidebar: Bool {
    UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
  }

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

  private var featuredGoal: SavingsGoal? {
    if let goalWorkspace {
      let bank = goalWorkspace.personalBankID ?? "Xavier"
      return goalWorkspace.goals(for: bank).first { !$0.completed }
    }
    return .skates
  }

  var body: some View {
    if let refresh {
      dashboard.refreshable { await refresh() }
    } else {
      dashboard
    }
  }

  private var dashboard: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        if workspace == nil {
          NavigationLink {
            SyncStatusExampleView()
          } label: {
            Label("Ver ejemplos de sincronización", systemImage: "icloud")
              .font(.subheadline.weight(.semibold))
          }
        }
        if let movementReceiptBanner { movementReceiptBanner(nil) }
        if role == .administrator {
          administratorContent
        } else {
          memberContent
        }
      }
      .frame(maxWidth: UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular ? 1000 : 600, alignment: .leading)
      .padding(20)
    }
    .background(Palette.background.ignoresSafeArea())
    .foregroundStyle(Palette.ink)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .principal) {
        Text(workspace == nil ? "Datos de ejemplo" : buildVersion)
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
      }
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

  private var administratorContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      HStack(alignment: .top, spacing: 12) {
        Text(administratorGreeting)
          .font(.largeTitle.bold())
          .frame(maxWidth: .infinity, alignment: .leading)
        if !usesTabletSidebar {
          NavigationLink {
            profileDestination
          } label: {
            Image(systemName: "line.3.horizontal")
              .font(.title2.weight(.semibold))
              .frame(width: 56, height: 56)
              .background(Color.purple.opacity(0.13), in: Circle())
          }
          .buttonStyle(.plain)
          .accessibilityLabel("Abrir Mi perfil")
        }
      }
      SectionTitle(title: "Tus alcancías")
      if let bankCards { bankCards() }
      if let workspace {
        if workspace.personalBankAvailable {
          PiggyBankLink(member: .xavier)
        }
      } else {
        ScrollView(.horizontal) {
          HStack(spacing: 12) {
            PiggyBankLink(member: .xavier)
              .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
            PiggyBankLink(member: .josefina)
              .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
            SharedPiggyBankExampleLink(administrator: true)
              .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
          }
          .scrollTargetLayout()
        }
        .scrollTargetBehavior(.viewAligned)
        .accessibilityLabel("Alcancías de la familia")
        Text("Desliza para ver más alcancías")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      if let bankActions {
        bankActions()
      } else if workspace?.personalBankAvailable != false {
        NavigationLink {
          AddMoneyView().environment(\.movementWorkspace, workspace)
        } label: {
          MovementActionLabel.deposit
        }
        .navigationLinkIndicatorVisibility(.hidden)
        NavigationLink {
          RegisterExpenseView().environment(\.movementWorkspace, workspace)
        } label: {
          MovementActionLabel.expense
        }
        .navigationLinkIndicatorVisibility(.hidden)
      }
      SectionTitle(title: "Actividad reciente")
      if let workspace {
        recentMovements(workspace.historyEntries, showBank: true)
      } else {
        VStack(spacing: 0) {
          MovementRow(
            symbol: "calendar",
            title: "Mesada semanal",
            detail: "Xavier · Hoy",
            amount: "+ $ 150",
            credit: true
          )
          Divider()
          MovementRow(
            symbol: "cart",
            title: "Gasto registrado",
            detail: "Josefina · Ayer",
            amount: "− $ 80",
            credit: false
          )
        }.cardStyle()
      }
      NavigationLink {
        FamilyHistoryView().environment(\.movementWorkspace, workspace)
      } label: {
        Label("Ver todos los movimientos", systemImage: "doc.text")
          .font(.headline).frame(maxWidth: .infinity, alignment: .leading).padding(18)
          .background(Color.purple.opacity(0.10), in: RoundedRectangle(cornerRadius: 18))
      }
    }
  }

  private var memberName: String? {
    guard workspace != nil else { return "Xavier" }
    let linkedName = workspace?.personalBankAvailable == true ? "Xavier" : nil
    return goalWorkspace?.personalName ?? linkedName
  }

  private var memberContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      HStack(alignment: .top, spacing: 12) {
        VStack(alignment: .leading, spacing: 4) {
          Group {
            if let memberName {
              Text("Hola, \(memberName)")
            } else {
              Text("Hola")
            }
          }
          .font(.largeTitle.bold())
          Text("Tu alcancía").font(.title3).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        if !usesTabletSidebar {
          NavigationLink {
            profileDestination
          } label: {
            Group {
              if let profilePhotoStorageKey {
                ProfileAvatar(storageKey: profilePhotoStorageKey, defaultAsset: "Xavier")
              } else {
                Image("Xavier")
                  .resizable()
                  .scaledToFit()
              }
            }
              .frame(width: 56, height: 56)
              .background(Color.purple.opacity(0.13), in: Circle())
              .clipShape(Circle())
              .accessibilityHidden(true)
          }
          .buttonStyle(.plain)
          .accessibilityLabel(memberName.map {
            AppLanguage.format("Abrir perfil de %@", $0)
          } ?? AppLanguage.text("Abrir mi perfil"))
        }
      }
      if workspace?.personalBankAvailable != false {
        HStack {
          VStack(alignment: .leading, spacing: 8) {
            Text("Dinero que tienes").font(.headline)
            Text(workspace.map { MovementWorkspace.amount($0.balance(for: .xavier)) } ?? "$ 420")
              .font(.largeTitle.bold()).minimumScaleFactor(0.7)
          }
          Spacer(minLength: 0)
          Image("Mascot").resizable().scaledToFit().frame(width: 120, height: 120)
            .accessibilityHidden(true)
        }
        .padding(20).frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.mint, in: RoundedRectangle(cornerRadius: 24))
        if bankActions == nil {
          NavigationLink {
            RegisterExpenseView(member: .xavier).environment(\.movementWorkspace, workspace)
          } label: {
            MovementActionLabel.expense
          }
          .navigationLinkIndicatorVisibility(.hidden)
        }
        if let goal = featuredGoal {
          SectionTitle(title: "Mi meta")
          NavigationLink {
            GoalDetailExampleView(goal: goal)
          } label: {
            SavingsGoalSummary(goal: goal).cardStyle()
          }
          .buttonStyle(.plain)
          .accessibilityHint("Abre el detalle de esta meta")
          Text("Las metas no reservan dinero.").font(.footnote).foregroundStyle(.secondary)
        }
        if workspace == nil {
          SectionTitle(title: "Otras alcancías")
          SharedPiggyBankExampleLink(administrator: false)
        }
      }
      if let bankCards { bankCards() }
      if let bankActions { bankActions() }
      if workspace?.personalBankAvailable == false, let goal = featuredGoal {
        SectionTitle(title: "Mi meta")
        NavigationLink {
          GoalDetailExampleView(goal: goal)
        } label: {
          SavingsGoalSummary(goal: goal).cardStyle()
        }
        .buttonStyle(.plain)
      }
      SectionTitle(title: "Movimientos recientes")
      if let workspace {
        recentMovements(workspace.historyEntries, showBank: true)
      } else {
        VStack(spacing: 0) {
          MovementRow(
            symbol: "dollarsign.circle",
            title: "Aporte familiar",
            detail: "Hoy",
            amount: "+ $ 150",
            credit: true
          )
          Divider()
          MovementRow(
            symbol: "bag",
            title: "Gasto manual",
            detail: "Ayer",
            amount: "− $ 80",
            credit: false
          )
        }.cardStyle()
      }
      NavigationLink {
        if let workspace {
          FamilyHistoryView(readOnly: true).environment(\.movementWorkspace, workspace)
        } else {
          PersonalHistoryView()
        }
      } label: {
        Label("Ver mis movimientos", systemImage: "clock.arrow.circlepath")
          .font(.headline)
          .frame(maxWidth: .infinity)
          .padding(16)
          .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
      }
    }
  }

  private func recentMovements(_ entries: [MovementWorkspace.Entry], showBank: Bool) -> some View {
    VStack(spacing: 0) {
      if entries.isEmpty {
        Text("Todavía no hay movimientos.").foregroundStyle(.secondary)
      }
      let recent = Array(entries.prefix(2))
      ForEach(recent, id: \.historyID) { entry in
        NavigationLink {
          MovementDetailView(entry: entry)
            .environment(\.movementWorkspace, workspace)
        } label: {
          HStack(spacing: 8) {
            MovementRow(
              symbol: entry.kind == .deposit ? "banknote" : "cart",
              title: entry.concept,
              detail: showBank ? entry.bankName : entry.date.formatted(date: .abbreviated, time: .omitted),
              amount: entry.amount, credit: entry.minorUnits > 0, isPending: entry.isPending,
              date: entry.date)
            Image(systemName: "chevron.right")
              .font(.footnote.weight(.semibold))
              .foregroundStyle(.secondary)
              .accessibilityHidden(true)
          }
          .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        if entry.historyID != recent.last?.historyID { Divider() }
      }
    }
    .cardStyle()
  }

  @ViewBuilder
  private var profileDestination: some View {
    if let profile {
      profile()
    } else {
      ProfileExampleView(role: role, onExit: onExit)
    }
  }

}

private struct SectionTitle: View {
  let title: String
  var body: some View {
    Text(verbatim: AppLanguage.text(title)).font(.title2.bold()).accessibilityAddTraits(.isHeader)
  }
}

private struct PiggyBankLink: View {
  @Environment(\.movementWorkspace) private var workspace
  let member: ExamplePiggyBank

  var body: some View {
    NavigationLink {
      PiggyBankDetailView(member: member).environment(\.movementWorkspace, workspace)
    } label: {
      PiggyBankCard(
        name: workspace == nil ? member.name : "Alcancía del miembro", imageName: member.avatar,
        balance: workspace.map { MovementWorkspace.amount($0.balance(for: member)) } ?? member.balance,
        symbol: member.symbol
      )
    }
    .buttonStyle(.plain)
    .accessibilityHint("Abre el detalle de la alcancía")
  }
}

struct PiggyBankCard: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let name: String
  let imageName: String
  let balance: String
  let symbol: String
  var customAvatar: AnyView?

  var body: some View {
    let stacked = dynamicTypeSize.isAccessibilitySize
    let layout = stacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    layout {
      Group {
        if let customAvatar {
          customAvatar
        } else {
          Image(imageName).resizable().scaledToFit()
        }
      }
      .frame(width: 90, height: 90)
      .background(Color.purple.opacity(0.13), in: Circle())
      .clipShape(Circle())
      .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 5) {
        Text(name).font(.title2.bold())
          .lineLimit(stacked ? nil : 2).minimumScaleFactor(0.75)
        Text("Disponible").font(.subheadline).foregroundStyle(Palette.green)
        Text(balance).font(.title.bold()).foregroundStyle(Palette.green)
          .lineLimit(1).minimumScaleFactor(0.55)
      }
      if !stacked {
        Spacer(minLength: 0)
        symbolBadge
      }
    }
    .cardStyle()
    .overlay(alignment: .topTrailing) {
      if stacked { symbolBadge.padding(16) }
    }
  }

  private var symbolBadge: some View {
    Image(systemName: symbol)
      .font(.headline)
      .foregroundStyle(Palette.ink)
      .padding(8)
      .background(Color.blue.opacity(0.10), in: Circle())
      .scaleEffect(0.6, anchor: .topTrailing)
      .accessibilityHidden(true)
  }
}

struct MovementRow: View {
  let symbol: String
  let title: String
  let detail: String
  let amount: String
  let credit: Bool
  var isPending = false
  var date: Date? = nil
  private static var shortDate: DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = AppLanguage.currentLocale
    formatter.dateFormat = "dd-MMM-yy"
    return formatter
  }

  var body: some View {
    HStack(spacing: 12) {
      Image(systemName: symbol).font(.title3).frame(width: 44, height: 44)
        .background(
          credit ? Palette.mint : Palette.coral.opacity(0.18),
          in: RoundedRectangle(cornerRadius: 12)
        )
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 3) {
        Text(title).font(.headline)
        Text(detail).font(.subheadline).foregroundStyle(.secondary)
      }
      Spacer(minLength: 4)
      VStack(alignment: .trailing, spacing: 3) {
        HStack(spacing: 4) {
          if isPending { PendingMovementIcon() }
          Text(amount).font(.headline).foregroundStyle(credit ? Palette.green : Palette.coral)
            .multilineTextAlignment(.trailing)
        }
        if let date {
          Text(Self.shortDate.string(from: date).replacingOccurrences(of: ".", with: ""))
            .font(.caption).foregroundStyle(.secondary)
        }
      }
    }
    .padding(.vertical, 10).accessibilityElement(children: .combine)
  }
}

struct PendingMovementIcon: View {
  var body: some View {
    Image(systemName: "clock")
      .font(.caption)
      .foregroundStyle(.secondary)
      .accessibilityLabel("Pendiente de sincronizar")
  }
}

extension View {
  func cardStyle() -> some View {
    self.padding(16).frame(maxWidth: .infinity, alignment: .leading)
      .background(.white, in: RoundedRectangle(cornerRadius: 22))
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
