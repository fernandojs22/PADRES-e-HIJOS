import SwiftUI

struct WelcomePreviewView: View {
  var onRecoveryFinished: () -> Void = {}
  #if DEBUG || FAMILY_ICLOUD
    var sharing: FamilySharingStore?
    var onFamilySelected: (FamilySharingStore.Membership) -> Void = { _ in }
  #endif
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  private var isWideTablet: Bool {
    UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
      && !dynamicTypeSize.isAccessibilitySize
  }

  private var footer: String {
    #if DEBUG || FAMILY_ICLOUD
      if sharing != nil {
        return "Vincula tu cuenta con iCloud."
      }
    #endif
    return "Vista de demostración: todavía no se crean cuentas ni se aceptan invitaciones."
  }

  var body: some View {
    GeometryReader { geometry in
      ScrollView {
        if isWideTablet {
          HStack(spacing: 0) {
            welcomeIntroduction
              .frame(maxWidth: .infinity, minHeight: max(600, geometry.size.height))
              .background {
                ZStack {
                  Color(red: 0.86, green: 0.93, blue: 1.0)
                  Circle()
                    .fill(Color.blue.opacity(0.07))
                    .frame(width: 650, height: 650)
                    .offset(x: -90, y: 190)
                }
                .clipped()
              }
            VStack(spacing: 24) {
              Text("¡Bienvenidos!")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
              welcomeActions
            }
            .padding(32)
            .frame(maxWidth: .infinity)
            .background(.white, in: RoundedRectangle(cornerRadius: 24))
            .padding(30)
            .frame(maxWidth: .infinity)
          }
          .frame(maxWidth: .infinity)
        } else {
          VStack(spacing: 24) {
            welcomeIntroduction
            welcomeActions
          }
          .frame(maxWidth: 600)
          .frame(maxWidth: .infinity, minHeight: max(0, geometry.size.height - 48))
          .padding(24)
        }
      }
    }
    .background(Palette.background.ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle("Bienvenida")
    .navigationBarTitleDisplayMode(.inline)
  }

  private var welcomeIntroduction: some View {
    VStack(spacing: 24) {
      Image("WelcomeChestTransparent")
        .resizable()
        .scaledToFit()
        .frame(width: isWideTablet ? 280 : 200, height: isWideTablet ? 280 : 200)
        .accessibilityHidden(true)

      VStack(spacing: 10) {
        if isWideTablet {
          Text(verbatim: "Cofre de Sueños")
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
        } else {
          Text("¡Bienvenidos!")
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
        }
        Text("Un lugar para aprender a ahorrar en familia.")
          .font(.title3)
          .foregroundStyle(.secondary)
          .multilineTextAlignment(.center)
      }
    }
  }

  private var welcomeActions: some View {
    VStack(spacing: 24) {
      VStack(spacing: 14) {
        NavigationLink {
          #if DEBUG || FAMILY_ICLOUD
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
          #if DEBUG || FAMILY_ICLOUD
            if let sharing {
              FamilyInvitationLookupView(store: sharing)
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
        #if DEBUG || FAMILY_ICLOUD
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

      Text(verbatim: AppLanguage.text(footer))
        .font(.footnote)
        .foregroundStyle(.secondary)
        .multilineTextAlignment(.center)
    }
  }
}

struct WelcomePreviewView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { WelcomePreviewView() }
  }
}
