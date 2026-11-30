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
        ContentUnavailableView(
          role == .administrator ? "Alcancías" : "Mis metas",
          systemImage: "star",
          description: Text("Esta sección estará disponible próximamente.")
        )
        .navigationTitle(role == .administrator ? "Alcancías" : "Metas")
      }
      .tabItem { Label(role == .administrator ? "Alcancías" : "Metas", systemImage: "star") }
    }
    .tint(Palette.ink)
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
      PiggyBankCard(name: "Xavier", imageName: "Xavier", balance: "RD$ 420")
      PiggyBankCard(name: "Josefina", imageName: "Josefina", balance: "RD$ 650")
      actionButton("Agregar dinero", symbol: "plus", color: Palette.ink)
      actionButton("Registrar gasto", symbol: "pencil", color: Palette.coral)
      SectionTitle(title: "Actividad reciente")
      VStack(spacing: 0) {
        MovementRow(
          symbol: "calendar",
          title: "Mesada semanal",
          detail: "Xavier · Hoy",
          amount: "+ RD$ 150",
          credit: true
        )
        Divider()
        MovementRow(
          symbol: "cart",
          title: "Gasto registrado",
          detail: "Josefina · Ayer",
          amount: "− RD$ 80",
          credit: false
        )
      }.cardStyle()
      Button {
        showingPlaceholder = true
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
          Text("RD$ 420").font(.largeTitle.bold()).minimumScaleFactor(0.7)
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
          Text("RD$ 420 de RD$ 1,200").font(.subheadline).foregroundStyle(.secondary)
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
          amount: "+ RD$ 150",
          credit: true
        )
        Divider()
        MovementRow(
          symbol: "bag",
          title: "Gasto manual",
          detail: "Ayer",
          amount: "− RD$ 80",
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

private struct PiggyBankCard: View {
  let name: String
  let imageName: String
  let balance: String

  var body: some View {
    HStack(spacing: 16) {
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
