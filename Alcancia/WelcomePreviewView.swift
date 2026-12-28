import SwiftUI

struct WelcomePreviewView: View {
  var onRecoveryFinished: () -> Void = {}
  #if DEBUG || FAMILY_ICLOUD
    var sharing: FamilySharingStore?
    var onFamilySelected: (FamilySharingStore.Membership) -> Void = { _ in }
  #endif
  @Environment(\.horizontalSizeClass) private var horizontalSizeClass
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
      let size = geometry.size
      let wide = isWideTablet && size.width > size.height
      ScrollView {
        if wide {
          HStack(spacing: 0) {
            scene(width: size.width * 0.6, height: size.height, title: 74)
            panel(corners: 32).frame(width: 380).frame(maxWidth: .infinity)
          }
          .frame(minHeight: size.height)
        } else if isWideTablet {
          VStack(spacing: 0) {
            scene(width: size.width, height: size.height * 0.6, title: 88)
            panel(corners: 32).frame(maxWidth: 520).padding(.bottom, 30)
          }
          .frame(minHeight: size.height)
        } else {
          VStack(spacing: -30) {
            scene(
              width: size.width, height: max(330, size.height * 0.62),
              title: min(size.width * 0.16, 64))
            VStack(spacing: 0) {
              panel(corners: 38)
              Color.white.frame(minHeight: 0, maxHeight: .infinity)
            }
          }
          .frame(minHeight: size.height)
        }
      }
      .scrollBounceBehavior(.basedOnSize)
    }
    .background {
      ZStack(alignment: .bottom) {
        DreamLandscape(
          horizon: isWideTablet ? 0.56 : 0.47, showsFlowers: isWideTablet)
        if !isWideTablet { Color.white.frame(height: 60) }
      }
      .ignoresSafeArea()
    }
    .foregroundStyle(Palette.ink)
    .toolbar(.hidden, for: .navigationBar)
  }

  /// Título, cofre y personajes. Todas las medidas dependen del espacio libre.
  private func scene(width: CGFloat, height: CGFloat, title: CGFloat) -> some View {
    let unit = min(width / 400, height / 480)
    return ZStack(alignment: .top) {
      ZStack(alignment: .bottom) {
        HStack(alignment: .bottom, spacing: 0) {
          character("AnimalAdminHombre1", size: 132 * unit, bush: 150 * unit)
          Spacer(minLength: 0)
          character("AnimalMiembroChica3", size: 124 * unit, bush: 150 * unit)
        }
        .frame(width: 400 * unit)
        .padding(.bottom, 34 * unit)
        DreamChest(width: 220 * unit).padding(.bottom, 96 * unit)
        character("AnimalMiembroChico1", size: 126 * unit, bush: 160 * unit)
          .padding(.bottom, isWideTablet ? 0 : 6 * unit)
      }
      .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
      .accessibilityHidden(true)
      OutlinedTitle(
        lines: [
          .init(text: "Cofre de", color: .white),
          .init(text: "Sueños", color: Color(hex: 0xFFD54A)),
        ],
        outline: Color(hex: 0x1D5FC9), size: title)
        .padding(.horizontal, 20)
        .padding(.top, isWideTablet ? height * 0.05 : 0)
    }
    .frame(width: width, height: height)
  }

  private func character(_ name: String, size: CGFloat, bush: CGFloat) -> some View {
    ZStack(alignment: .bottom) {
      DreamCharacter(avatar: .asset(name), size: size).padding(.bottom, bush * 0.16)
      DreamBush().frame(width: bush)
    }
  }

  private func panel(corners: CGFloat) -> some View {
    VStack(spacing: 14) {
      Text("¡Bienvenidos!")
        .dreamFont(32, .heavy, relativeTo: .largeTitle)
        .accessibilityAddTraits(.isHeader)
      Text("Un lugar para aprender a ahorrar en familia.")
        .dreamFont(16, .medium)
        .foregroundStyle(Palette.muted)
        .multilineTextAlignment(.center)
      welcomeActions
    }
    .padding(.horizontal, 22)
    .padding(.top, 26)
    .padding(.bottom, 18)
    .frame(maxWidth: .infinity)
    .background {
      // En el teléfono el panel llega al borde inferior: solo redondea arriba.
      UnevenRoundedRectangle(
        topLeadingRadius: corners, bottomLeadingRadius: isWideTablet ? corners : 0,
        bottomTrailingRadius: isWideTablet ? corners : 0, topTrailingRadius: corners,
        style: .continuous
      )
      .fill(.white)
        .shadow(color: Palette.ink.opacity(isWideTablet ? 0.14 : 0), radius: 14, y: 8)
    }
  }

  private var welcomeActions: some View {
    VStack(spacing: 14) {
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
          DreamButtonLabel(
            "Comenzar como administrador", systemImage: "person.badge.key.fill", height: 60)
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
          DreamButtonLabel(
            "Tengo una invitación", systemImage: "envelope.fill", tone: .soft, height: 60)
        }
      }
      .buttonStyle(DreamPressStyle())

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
        Label("¿Ya usaste la app? Recuperar acceso", systemImage: "icloud.fill")
          .dreamFont(15.5, .bold, relativeTo: .subheadline)
          .foregroundStyle(Color(hex: 0x154A96))
          .multilineTextAlignment(.center)
          .padding(.vertical, 8)
      }

      Text(verbatim: AppLanguage.text(footer))
        .dreamFont(13.5, relativeTo: .footnote)
        .foregroundStyle(Palette.muted)
        .multilineTextAlignment(.center)
    }
  }
}

struct WelcomePreviewView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { WelcomePreviewView() }
  }
}
