import SwiftUI

struct RoleSelectionView: View {
  @State private var showingAdministrator = false
  @State private var showingMember = false
  @State private var showingWelcome = false

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 24) {
          Image(systemName: "banknote")
            .font(.largeTitle)
            .foregroundStyle(.indigo)
            .accessibilityHidden(true)

          Text("Tu alcancía familiar")
            .font(.largeTitle.bold())
          Text("Explora las vistas de tu familia y sus metas de ahorro.")
            .foregroundStyle(.secondary)

          Button {
            showingAdministrator = true
          } label: {
            RoleCard(
              title: "Administrar",
              subtitle: "Ver las alcancías de tu familia",
              symbol: "person.2"
            )
          }

          Button {
            showingMember = true
          } label: {
            RoleCard(
              title: "Mi alcancía",
              subtitle: "Consultar mis ahorros y metas",
              symbol: "sparkles"
            )
          }

          Button {
            showingWelcome = true
          } label: {
            RoleCard(
              title: "Ver bienvenida",
              subtitle: "Explorar la pantalla de inicio propuesta",
              symbol: "door.left.hand.open"
            )
          }

          Text("Vista de demostración: todavía no hay cuentas ni datos compartidos.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(maxWidth: 600, alignment: .leading)
      }
      .navigationDestination(isPresented: $showingAdministrator) {
        home(role: .administrator) { showingAdministrator = false }
      }
      .navigationDestination(isPresented: $showingMember) {
        home(role: .member) { showingMember = false }
      }
      .navigationDestination(isPresented: $showingWelcome) {
        WelcomePreviewView(onRecoveryFinished: { showingWelcome = false })
      }
      .navigationTitle("Bienvenida")
      .navigationBarTitleDisplayMode(.inline)
    }
    .tint(.indigo)
  }

  private func home(role: AppRole, onExit: @escaping () -> Void) -> some View {
    #if DEBUG
      LocalMovementWorkspaceView(role: role, onExit: onExit)
    #else
      HomeView(role: role, onExit: onExit)
    #endif
  }
}

private struct RoleCard: View {
  let title: String
  let subtitle: String
  let symbol: String

  var body: some View {
    HStack(spacing: 16) {
      Image(systemName: symbol)
        .font(.title2)
        .frame(width: 44, height: 44)
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
      }
      Spacer()
      Image(systemName: "chevron.right").accessibilityHidden(true)
    }
    .padding(20)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(.indigo.opacity(0.08), in: RoundedRectangle(cornerRadius: 20))
    .contentShape(Rectangle())
  }
}

struct RoleSelectionView_Previews: PreviewProvider {
  static var previews: some View {
    RoleSelectionView()
  }
}
