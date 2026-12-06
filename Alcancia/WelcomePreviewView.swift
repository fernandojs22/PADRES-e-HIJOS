import SwiftUI

struct WelcomePreviewView: View {
  var onRecoveryFinished: () -> Void = {}
  #if DEBUG
    var sharing: FamilySharingStore?
    var onFamilySelected: (FamilySharingStore.Membership) -> Void = { _ in }
  #endif
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  private var footer: String {
    #if DEBUG
      if sharing != nil {
        return "Prueba de vinculación con iCloud. Usa solo datos de ejemplo."
      }
    #endif
    return "Vista de demostración: todavía no se crean cuentas ni se aceptan invitaciones."
  }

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
          NavigationLink {
            #if DEBUG
              if let sharing {
                FamilyAccessView(
                  store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
              } else {
                AdministratorWelcomeExampleView()
              }
            #else
              AdministratorWelcomeExampleView()
            #endif
          } label: {
            Label("Comenzar como administrador", systemImage: "person.badge.key.fill")
              .font(.headline)
              .frame(maxWidth: .infinity)
              .padding(18)
              .foregroundStyle(.white)
              .background(ink, in: RoundedRectangle(cornerRadius: 18))
          }

          NavigationLink {
            #if DEBUG
              if let sharing {
                FamilyAccessView(
                  store: sharing, mode: .invitation, onFamilySelected: onFamilySelected)
              } else {
                InvitationWelcomeExampleView()
              }
            #else
              InvitationWelcomeExampleView()
            #endif
          } label: {
            Label("Tengo una invitación", systemImage: "envelope.open.fill")
              .font(.headline)
              .frame(maxWidth: .infinity)
              .padding(18)
              .foregroundStyle(ink)
              .background(Color.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 18))
          }
        }

        NavigationLink {
          #if DEBUG
            if let sharing {
              FamilyAccessView(
                store: sharing, mode: .recovery, onFamilySelected: onFamilySelected)
            } else {
              RestoreAccessExampleView(onFinish: onRecoveryFinished)
            }
          #else
            RestoreAccessExampleView(onFinish: onRecoveryFinished)
          #endif
        } label: {
          Label("¿Ya usaste la app? Recuperar acceso", systemImage: "arrow.clockwise.icloud")
            .font(.subheadline.weight(.semibold))
            .multilineTextAlignment(.center)
            .padding(.vertical, 8)
        }

        Text(footer)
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
  }
}

struct WelcomePreviewView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { WelcomePreviewView() }
  }
}
