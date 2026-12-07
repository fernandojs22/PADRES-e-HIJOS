import SwiftUI

enum AppRole { case administrator, member }

private enum Palette {
  static let ink = Color(red: 0.13, green: 0.10, blue: 0.31)
  static let mint = Color(red: 0.77, green: 0.96, blue: 0.87)
  static let coral = Color(red: 1.0, green: 0.40, blue: 0.37)
  static let background = Color(red: 0.99, green: 0.97, blue: 0.95)
  static let green = Color(red: 0.04, green: 0.55, blue: 0.30)
}

struct HomeView: View {
  private enum Destination: Hashable {
    case home
    case piggyBanks
    case goals
  }

  let role: AppRole
  var onExit: () -> Void = {}
  var profile: (() -> AnyView)?
  @State private var selectedTab: Destination = .home

  var body: some View {
    TabView(selection: $selectedTab) {
      NavigationStack {
        DashboardView(
          role: role, onExit: onExit, profile: profile, onShowGoals: { selectedTab = .goals })
      }
      .tabItem { Label("Inicio", systemImage: "house") }
      .tag(Destination.home)
      if role == .administrator {
        NavigationStack { PiggyBankListView(showsInvitationExamples: profile == nil) }
          .tabItem { Label("Alcancías", systemImage: "star") }
          .tag(Destination.piggyBanks)
      }
      NavigationStack { SavingsGoalsView(administrator: role == .administrator) }
        .tabItem { Label("Metas", systemImage: role == .administrator ? "target" : "star") }
        .tag(Destination.goals)
    }
    .tint(Palette.ink)
  }
}

private struct PiggyBankListView: View {
  @Environment(\.movementWorkspace) private var workspace
  let showsInvitationExamples: Bool
  @State private var showingOptions = false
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
        PiggyBankLink(member: .xavier)
        PiggyBankLink(member: .josefina)
        SharedPiggyBankExampleLink(administrator: true)
        if workspace != nil { PiggyBankLink(member: .fernando) }
        Button {
          if showsInvitationExamples {
            showingOptions = true
          } else {
            showingCreate = true
          }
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
              showingCreate = true
            } label: {
              Label("Crear una alcancía", systemImage: "plus.circle")
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
            }
            Divider()
            Button {
              showingOptions = false
              showingInvite = true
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
        if showsInvitationExamples {
          NavigationLink {
            InvitationStatusView()
          } label: {
            Label("Ver invitaciones", systemImage: "envelope.badge")
              .font(.headline)
              .frame(maxWidth: .infinity)
              .padding(18)
              .background(Color.blue.opacity(0.10), in: RoundedRectangle(cornerRadius: 18))
          }
        }
        Text("Datos de ejemplo: todavía no se crean ni comparten alcancías.")
          .font(.footnote)
          .foregroundStyle(.secondary)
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
}

private struct DashboardView: View {
  @Environment(\.savingsGoalWorkspace) private var goalWorkspace
  @Environment(\.movementWorkspace) private var workspace
  let role: AppRole
  let onExit: () -> Void
  let profile: (() -> AnyView)?
  let onShowGoals: () -> Void

  private var featuredGoal: SavingsGoal? {
    if let goalWorkspace {
      return goalWorkspace.goals(for: "Xavier").first { !$0.completed }
    }
    return .skates
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        #if DEBUG
          if let workspace {
            FamilyNotificationPermissionButton(onAllowed: workspace.retryNotifications)
          }
        #endif
        if workspace == nil {
          NavigationLink {
            SyncStatusExampleView()
          } label: {
            Label("Ver ejemplos de sincronización", systemImage: "icloud")
              .font(.subheadline.weight(.semibold))
          }
        }
        if role == .administrator { administratorContent } else { memberContent }
      }
      .frame(maxWidth: 600, alignment: .leading)
      .padding(20)
    }
    .background(Palette.background.ignoresSafeArea())
    .foregroundStyle(Palette.ink)
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .principal) {
        Text(workspace == nil ? "Datos de ejemplo" : "Inicio")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.secondary)
      }
    }
  }

  private var administratorContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      HStack(alignment: .top, spacing: 12) {
        Text("Buenas tardes, Fernando")
          .font(.largeTitle.bold())
          .frame(maxWidth: .infinity, alignment: .leading)
        NavigationLink {
          profileDestination
        } label: {
          AdministratorAvatarView()
            .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Abrir perfil de Fernando")
      }
      SectionTitle(title: "Tus alcancías")
      ScrollView(.horizontal) {
        HStack(spacing: 12) {
          PiggyBankLink(member: .xavier)
            .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
          PiggyBankLink(member: .josefina)
            .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
          SharedPiggyBankExampleLink(administrator: true)
            .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
          if workspace != nil {
            PiggyBankLink(member: .fernando)
              .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
          }
        }
        .scrollTargetLayout()
      }
      .scrollTargetBehavior(.viewAligned)
      .accessibilityLabel("Alcancías de la familia")
      Text("Desliza para ver más alcancías")
        .font(.footnote)
        .foregroundStyle(.secondary)
      NavigationLink {
        AddMoneyView().environment(\.movementWorkspace, workspace)
      } label: {
        Label("Poner dinero", systemImage: "plus")
          .font(.headline)
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity)
          .padding(18)
          .background(Palette.ink, in: RoundedRectangle(cornerRadius: 18))
      }
      NavigationLink {
        RegisterExpenseView().environment(\.movementWorkspace, workspace)
      } label: {
        Label("Anotar un gasto", systemImage: "pencil")
          .font(.headline)
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity)
          .padding(18)
          .background(Palette.coral, in: RoundedRectangle(cornerRadius: 18))
      }
      if goalWorkspace != nil { goalsShortcut("Ver metas de ahorro") }
      SectionTitle(title: "Actividad reciente")
      if let workspace {
        recentMovements(workspace.entries, showBank: true)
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

  private var memberContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      HStack(alignment: .top, spacing: 12) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Hola, Xavier").font(.largeTitle.bold())
          Text("Tu alcancía").font(.title3).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        NavigationLink {
          profileDestination
        } label: {
          Image("Xavier")
            .resizable()
            .scaledToFit()
            .frame(width: 56, height: 56)
            .background(Color.purple.opacity(0.13), in: Circle())
            .clipShape(Circle())
            .accessibilityHidden(true)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Abrir perfil de Xavier")
      }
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
      NavigationLink {
        RegisterExpenseView(member: .xavier).environment(\.movementWorkspace, workspace)
      } label: {
        Label("Anotar un gasto", systemImage: "pencil")
          .font(.headline).foregroundStyle(.white)
          .frame(maxWidth: .infinity).padding(18)
          .background(Palette.coral, in: RoundedRectangle(cornerRadius: 18))
      }
      SectionTitle(title: "Mi meta")
      if let goal = featuredGoal {
        NavigationLink {
          GoalDetailExampleView(goal: goal)
        } label: {
          SavingsGoalSummary(goal: goal).cardStyle()
        }
        .buttonStyle(.plain)
        .accessibilityHint("Abre el detalle de esta meta")
      } else {
        NavigationLink {
          CreateGoalExampleView()
        } label: {
          Label("Crear mi meta", systemImage: "plus.circle").cardStyle()
        }
        .buttonStyle(.plain)
      }
      if goalWorkspace != nil { goalsShortcut("Ver mis metas") }
      Text("Las metas no reservan dinero.").font(.footnote).foregroundStyle(.secondary)
      SectionTitle(title: "Otras alcancías")
      SharedPiggyBankExampleLink(administrator: false)
      SectionTitle(title: "Movimientos recientes")
      if let workspace {
        recentMovements(workspace.entries(for: .xavier), showBank: false)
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
        PersonalHistoryView().environment(\.movementWorkspace, workspace)
      } label: {
        Label("Ver mis movimientos", systemImage: "clock.arrow.circlepath")
          .font(.headline)
          .frame(maxWidth: .infinity)
          .padding(16)
          .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
      }
    }
  }

  private func goalsShortcut(_ title: String) -> some View {
    Button(action: onShowGoals) {
      HStack {
        Label(title, systemImage: "target")
          .font(.headline)
        Spacer()
        Image(systemName: "chevron.right").accessibilityHidden(true)
      }
      .cardStyle()
    }
    .buttonStyle(.plain)
  }

  private func recentMovements(_ entries: [MovementWorkspace.Entry], showBank: Bool) -> some View {
    VStack(spacing: 0) {
      if entries.isEmpty {
        Text("Todavía no hay movimientos.").foregroundStyle(.secondary)
      }
      ForEach(Array(entries.prefix(2))) { entry in
        MovementRow(
          symbol: entry.kind == .deposit ? "banknote" : "cart",
          title: entry.concept,
          detail: showBank ? entry.bank.name : entry.date.formatted(date: .abbreviated, time: .omitted),
          amount: entry.amount, credit: entry.minorUnits > 0)
        if entry.id != entries.prefix(2).last?.id {
          Divider()
        }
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
  var body: some View { Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader) }
}

private struct PiggyBankLink: View {
  @Environment(\.movementWorkspace) private var workspace
  let member: ExamplePiggyBank

  var body: some View {
    NavigationLink {
      PiggyBankDetailView(member: member).environment(\.movementWorkspace, workspace)
    } label: {
      PiggyBankCard(
        name: member.name, imageName: member.avatar,
        balance: workspace.map { MovementWorkspace.amount($0.balance(for: member)) } ?? member.balance,
        symbol: member.symbol
      )
    }
    .buttonStyle(.plain)
    .accessibilityHint("Abre el detalle de la alcancía")
  }
}

private struct PiggyBankCard: View {
  let name: String
  let imageName: String
  let balance: String
  let symbol: String

  var body: some View {
    HStack(alignment: .top, spacing: 12) {
      Image(imageName)
        .resizable()
        .scaledToFit()
        .frame(width: 90, height: 90)
        .background(Color.purple.opacity(0.13), in: Circle())
        .clipShape(Circle())
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 5) {
        Text(name).font(.title2.bold())
        Text("Disponible").font(.subheadline).foregroundStyle(Palette.green)
        Text(balance).font(.title.bold()).foregroundStyle(Palette.green)
      }
      Spacer(minLength: 0)
      Image(systemName: symbol)
        .font(.headline)
        .foregroundStyle(Palette.ink)
        .padding(8)
        .background(Color.blue.opacity(0.10), in: Circle())
        .scaleEffect(0.6, anchor: .topTrailing)
        .accessibilityHidden(true)
    }
    .cardStyle()
  }
}

private struct MovementRow: View {
  let symbol: String
  let title: String
  let detail: String
  let amount: String
  let credit: Bool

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
      Text(amount).font(.headline).foregroundStyle(credit ? Palette.green : Palette.coral)
        .multilineTextAlignment(.trailing)
    }
    .padding(.vertical, 10).accessibilityElement(children: .combine)
  }
}

extension View {
  fileprivate func cardStyle() -> some View {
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
