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
  let role: AppRole

  var body: some View {
    TabView {
      NavigationStack { DashboardView(role: role) }
        .tabItem { Label("Inicio", systemImage: "house") }
      NavigationStack {
        if role == .administrator {
          PiggyBankListView()
        } else {
          ContentUnavailableView(
            "Mis metas",
            systemImage: "star",
            description: Text("Esta sección estará disponible próximamente.")
          )
          .navigationTitle("Metas")
        }
      }
      .tabItem { Label(role == .administrator ? "Alcancías" : "Metas", systemImage: "star") }
    }
    .tint(Palette.ink)
  }
}

private struct PiggyBankListView: View {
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
              showingCreate = true
            } label: {
              Label("Crear una alcancía propia", systemImage: "plus.circle")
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
        NavigationLink {
          InvitationStatusView()
        } label: {
          Label("Ver invitaciones", systemImage: "envelope.badge")
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(18)
            .background(Color.blue.opacity(0.10), in: RoundedRectangle(cornerRadius: 18))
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
    .navigationDestination(isPresented: $showingCreate) {
      CreatePiggyBankView()
    }
    .navigationDestination(isPresented: $showingInvite) {
      InviteMemberView()
    }
  }
}

private struct DashboardView: View {
  let role: AppRole
  @State private var showingPlaceholder = false

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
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
        Text("Datos de ejemplo").font(.caption.weight(.semibold)).foregroundStyle(.secondary)
      }
    }
    .alert("Próximamente", isPresented: $showingPlaceholder) {
      Button("Entendido", role: .cancel) {}
    } message: {
      Text(
        "Esta función estará disponible en una próxima etapa. Los datos mostrados son ejemplos."
      )
    }
  }

  private var administratorContent: some View {
    VStack(alignment: .leading, spacing: 24) {
      HStack(alignment: .top, spacing: 12) {
        Text("Buenas tardes, Fernando")
          .font(.largeTitle.bold())
          .frame(maxWidth: .infinity, alignment: .leading)
        AdministratorAvatarView()
      }
      SectionTitle(title: "Tus alcancías")
      ScrollView(.horizontal) {
        HStack(spacing: 12) {
          PiggyBankLink(member: .xavier)
            .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
          PiggyBankLink(member: .josefina)
            .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
        }
        .scrollTargetLayout()
      }
      .scrollTargetBehavior(.viewAligned)
      .accessibilityLabel("Alcancías de la familia")
      Text("Desliza para ver más alcancías")
        .font(.footnote)
        .foregroundStyle(.secondary)
      NavigationLink {
        AddMoneyView()
      } label: {
        Label("Agregar dinero", systemImage: "plus")
          .font(.headline)
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity)
          .padding(18)
          .background(Palette.ink, in: RoundedRectangle(cornerRadius: 18))
      }
      NavigationLink {
        RegisterExpenseView()
      } label: {
        Label("Registrar gasto", systemImage: "pencil")
          .font(.headline)
          .foregroundStyle(.white)
          .frame(maxWidth: .infinity)
          .padding(18)
          .background(Palette.coral, in: RoundedRectangle(cornerRadius: 18))
      }
      SectionTitle(title: "Actividad reciente")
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
      NavigationLink {
        FamilyHistoryView()
      } label: {
        Label("Ver historial completo", systemImage: "doc.text")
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
        Image("Xavier")
          .resizable()
          .scaledToFit()
          .frame(width: 56, height: 56)
          .background(Color.purple.opacity(0.13), in: Circle())
          .clipShape(Circle())
          .accessibilityHidden(true)
      }
      HStack {
        VStack(alignment: .leading, spacing: 8) {
          Text("Disponible").font(.headline)
          Text("$ 420").font(.largeTitle.bold()).minimumScaleFactor(0.7)
        }
        Spacer(minLength: 0)
        Image("Mascot").resizable().scaledToFit().frame(width: 120, height: 120)
          .accessibilityHidden(true)
      }
      .padding(20).frame(maxWidth: .infinity, alignment: .leading)
      .background(Palette.mint, in: RoundedRectangle(cornerRadius: 24))
      actionButton("Registrar gasto", symbol: "pencil", color: Palette.coral)
      SectionTitle(title: "Mi meta")
      HStack(spacing: 14) {
        Image("Skate").resizable().scaledToFit().frame(width: 76, height: 76)
          .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 18))
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 6) {
          Text("Patines").font(.headline)
          Text("$ 420 de $ 1,200").font(.subheadline).foregroundStyle(.secondary)
          ProgressView(value: 0.35).tint(Palette.green)
            .accessibilityLabel("Progreso de la meta").accessibilityValue("35 por ciento")
        }
      }.cardStyle()
      Text("Las metas no reservan dinero.").font(.footnote).foregroundStyle(.secondary)
      SectionTitle(title: "Movimientos recientes")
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
  }

  private func actionButton(_ title: String, symbol: String, color: Color) -> some View {
    Button {
      showingPlaceholder = true
    } label: {
      Label(title, systemImage: symbol).font(.headline).foregroundStyle(.white)
        .frame(maxWidth: .infinity).padding(18)
        .background(color, in: RoundedRectangle(cornerRadius: 18))
    }
  }
}

private struct SectionTitle: View {
  let title: String
  var body: some View { Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader) }
}

private struct PiggyBankLink: View {
  let member: ExamplePiggyBank

  var body: some View {
    NavigationLink {
      PiggyBankDetailView(member: member)
    } label: {
      PiggyBankCard(
        name: member.name, imageName: member.name, balance: member.balance, symbol: member.symbol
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
