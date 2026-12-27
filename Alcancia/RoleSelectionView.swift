import SwiftUI

struct RoleSelectionView: View {
  var onClose: (() -> Void)?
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

          Text("Vista de demostración con datos de ejemplo.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(maxWidth: 600, alignment: .leading)
      }
      .navigationDestination(isPresented: $showingAdministrator) {
        HomeView(role: .administrator, onExit: { showingAdministrator = false })
      }
      .navigationDestination(isPresented: $showingMember) {
        HomeView(role: .member, onExit: { showingMember = false })
      }
      .navigationDestination(isPresented: $showingWelcome) {
        WelcomePreviewView(onRecoveryFinished: { showingWelcome = false })
      }
      .navigationTitle(onClose == nil ? "Bienvenida" : "Demostración")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        if let onClose {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cerrar", action: onClose)
          }
        }
      }
    }
    .tint(.indigo)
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
        Text(verbatim: AppLanguage.text(title)).font(.headline)
        Text(verbatim: AppLanguage.text(subtitle)).font(.subheadline).foregroundStyle(.secondary)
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
