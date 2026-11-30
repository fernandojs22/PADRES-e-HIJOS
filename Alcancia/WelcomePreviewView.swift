import SwiftUI

struct WelcomePreviewView: View {
  @State private var showingNotice = false
  @State private var notice = ""

  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        Image("WelcomeChestTransparent")
          .resizable()
          .scaledToFit()
          .frame(width: 200, height: 200)
          .accessibilityHidden(true)

        VStack(spacing: 10) {
          Text("¡Bienvenidos!")
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
          Text("Un lugar para aprender a ahorrar en familia.")
            .font(.title3)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
        }

        VStack(spacing: 14) {
          Button {
            notice = "La configuración de administrador estará disponible más adelante."
            showingNotice = true
          } label: {
            Label("Comenzar como administrador", systemImage: "person.badge.key.fill")
              .font(.headline)
              .frame(maxWidth: .infinity)
              .padding(18)
              .foregroundStyle(.white)
              .background(ink, in: RoundedRectangle(cornerRadius: 18))
          }

          Button {
            notice = "La aceptación de invitaciones estará disponible más adelante."
            showingNotice = true
          } label: {
            Label("Tengo una invitación", systemImage: "envelope.open.fill")
              .font(.headline)
              .frame(maxWidth: .infinity)
              .padding(18)
              .foregroundStyle(ink)
              .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
          }
        }

        Text("Vista de demostración: todavía no se crean cuentas ni se aceptan invitaciones.")
          .font(.footnote)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }
      .frame(maxWidth: 600)
      .padding(24)
    }
    .background(Color(red: 0.96, green: 0.98, blue: 1.00).ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle("Bienvenida")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Próximamente", isPresented: $showingNotice) {
      Button("Entendido", role: .cancel) {}
    } message: {
      Text(notice)
    }
  }
}

struct WelcomePreviewView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { WelcomePreviewView() }
  }
}
