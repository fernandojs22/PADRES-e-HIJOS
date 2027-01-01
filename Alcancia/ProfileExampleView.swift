import SwiftUI

struct ProfileExampleView: View {
  typealias Gender = FamilyOnboardingProfile.Gender

  /// Resumen de la familia que ve el administrador en iPad.
  struct FamilySummary {
    let people: Int
    let banks: Int
    let avatars: [BankAvatar]
  }

  let role: AppRole
  let onExit: () -> Void
  let familyManagement: (() -> AnyView)?
  let settingsLinks: (() -> AnyView)?
  let sessionActions: (() -> AnyView)?
  let profileDetails: ((Gender?) -> AnyView)?
  let displayName: String?
  let familySummary: FamilySummary?
  @Environment(\.dreamLayout) private var layout
  @Environment(\.isPresented) private var isPresented
  @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
  @Environment(\.dismiss) private var dismiss
  @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.system
  @State private var name: String
  @State private var gender: Gender?
  @State private var showingSaved = false
  @State private var showingExit = false

  init(
    role: AppRole, displayName: String? = nil, familySummary: FamilySummary? = nil,
    familyManagement: (() -> AnyView)? = nil, settingsLinks: (() -> AnyView)? = nil,
    sessionActions: (() -> AnyView)? = nil, profileDetails: ((Gender?) -> AnyView)? = nil,
    onExit: @escaping () -> Void
  ) {
    self.role = role
    self.onExit = onExit
    self.displayName = displayName
    self.familySummary = familySummary
    self.familyManagement = familyManagement
    self.settingsLinks = settingsLinks
    self.sessionActions = sessionActions
    self.profileDetails = profileDetails
    _name = State(initialValue: role == .administrator ? "Fernando" : "Xavier")
  }

  private var currentGender: Gender {
    gender ?? profilePhotoStorageKey.flatMap { FamilyOnboardingProfile.load(at: $0)?.gender }
      ?? .unspecified
  }

  var body: some View {
    DreamScreen(title: Text("Mi perfil"), leading: isPresented ? .back : .none) {
      if layout == .tabletLandscape {
        HStack(alignment: .top, spacing: 20) {
          profileCard.frame(maxWidth: 440)
          VStack(spacing: 14) { options }
        }
      } else {
        profileCard
        options
      }
    }
    .alert("Cambios de ejemplo", isPresented: $showingSaved) {
      Button("Entendido") { dismiss() }
    } message: {
      Text("El nombre visible sigue siendo de ejemplo.")
    }
    .alert(familyManagement == nil ? "¿Salir de la demostración?" : "¿Cerrar sesión?",
      isPresented: $showingExit
    ) {
      Button("Cancelar", role: .cancel) {}
      Button(familyManagement == nil ? "Salir" : "Cerrar sesión", role: .destructive) { onExit() }
    } message: {
      Text(familyManagement == nil
        ? "Regresarás a la selección de roles. No hay una sesión real que cerrar."
        : "Se olvidará la familia seleccionada en este dispositivo. Tu cuenta de iCloud seguirá activa.")
    }
  }

  private var profileCard: some View {
    let tablet = layout.isTablet
    return VStack(spacing: 14) {
      ZStack(alignment: .bottom) {
        DreamLandscape(horizon: 0.62)
        DreamAvatar(
          avatar: .profile(defaultAsset: ""),
          size: tablet ? 160 : 112, border: 5)
          .padding(.bottom, tablet ? 18 : 8)
      }
      .frame(height: tablet ? 210 : 132)
      VStack(spacing: 14) {
        VStack(spacing: 6) {
          if familyManagement == nil || displayName != nil {
            Text(verbatim: familyManagement == nil ? name : displayName ?? "")
              .dreamFont(tablet ? 30 : 24, .heavy, relativeTo: .title)
              .lineLimit(2).multilineTextAlignment(.center)
          }
          DreamTag(
            title: role == .administrator ? "Administrador" : "Miembro", systemImage: "person.fill")
        }
        .accessibilityElement(children: .combine)
        if let profilePhotoStorageKey {
          ProfilePhotoPicker(
            storageKey: profilePhotoStorageKey, isOwner: role == .administrator,
            gender: Binding(get: { currentGender }, set: { gender = $0 }))
        }
        if let profileDetails { profileDetails(gender) }
        if familyManagement == nil { exampleFields }
      }
      .padding(.horizontal, tablet ? 20 : 14)
      .padding(.bottom, tablet ? 20 : 14)
    }
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
    .dreamCard(padding: 0, radius: 26)
  }

  @ViewBuilder
  private var options: some View {
    if let familySummary, layout.isTablet { familyCard(familySummary) }
    ProfileOptionGroup {
      if role == .administrator, let familyManagement {
        NavigationLink {
          familyManagement()
        } label: {
          ProfileOptionLabel(
            title: "Administrar familia",
            detail: Text(role == .administrator
              ? "Miembros, alcancías y permisos" : "Tu rol y tu acceso"),
            systemImage: "person.2.fill", color: .lilac)
        }
      }
      if let settingsLinks { settingsLinks() }
      if role == .administrator, familyManagement != nil, AdministratorPurchaseTestView.isAvailable {
        NavigationLink { AdministratorPurchaseTestView() } label: {
          ProfileOptionLabel(title: "Prueba de StoreKit", detail: Text("Compra y restauración de prueba"), systemImage: "checkmark.seal", color: .teal)
        }
      }
      languageMenu
    }
    if let sessionActions { sessionActions() }
    if role == .member || familyManagement == nil {
      Button { showingExit = true } label: {
        DreamButtonLabel(
          familyManagement == nil ? "Salir" : "Cerrar sesión",
          systemImage: "rectangle.portrait.and.arrow.right", tone: .lilac)
      }
      .buttonStyle(DreamPressStyle())
      Text(familyManagement == nil ? "Volverás a la selección de roles."
        : "Vuelve a comprobar el acceso para elegir una familia.")
        .dreamFont(14.5, relativeTo: .footnote)
        .foregroundStyle(Palette.muted)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    if layout == .tabletLandscape && role == .member {
      ZStack(alignment: .bottom) {
        DreamLandscape(horizon: 0.6)
        HStack(alignment: .bottom) {
          DreamChest(width: 140)
          Spacer(minLength: 0)
          DreamMascot(width: 220)
        }
        .padding(.horizontal, 28)
        .padding(.bottom, 6)
      }
      .frame(height: 200)
      .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
      .accessibilityHidden(true)
    }
  }

  private var languageMenu: some View {
    let name = language == "es" ? Text("Español")
      : (language == "en" ? Text("English") : Text("Por defecto"))
    return Menu {
      Picker("Idioma", selection: $language) {
        Text("Por defecto").tag(AppLanguage.system)
        Text("Español").tag("es")
        Text("English").tag("en")
      }
    } label: {
      ProfileOptionLabel(
        title: "Idioma", detail: name, systemImage: "globe", color: .teal, showsValue: true,
        isLast: true)
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Idioma")
    .accessibilityValue(name)
    .accessibilityAddTraits(.isButton)
  }

  private func familyCard(_ family: FamilySummary) -> some View {
    HStack(spacing: 14) {
      HStack(spacing: -16) {
        ForEach(Array(family.avatars.prefix(3).enumerated()), id: \.offset) { index, avatar in
          DreamAvatar(
            avatar: avatar, size: 58,
            background: index == 0 ? BankTint.sky.circle : BankTint.member(at: index - 1).circle)
        }
      }
      VStack(alignment: .leading, spacing: 2) {
        Text("Tu familia").dreamFont(19, .heavy, relativeTo: .title3)
        familyCount(family)
          .dreamFont(15, .medium, relativeTo: .subheadline).foregroundStyle(Palette.cardMuted)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .dreamCard(Palette.mint, padding: 16, radius: 26)
    .accessibilityElement(children: .combine)
  }

  private func familyCount(_ family: FamilySummary) -> Text {
    let people = family.people == 1 ? Text("1 persona") : Text("\(family.people) personas")
    let banks = family.banks == 1 ? Text("1 alcancía") : Text("\(family.banks) alcancías")
    return people + Text(verbatim: " · ") + banks
  }

  @ViewBuilder
  private var exampleFields: some View {
    TextField("Nombre visible", text: $name)
      .formKeyboard(capitalization: .words)
      .dreamField()
    Button { showingSaved = true } label: {
      DreamButtonLabel("Aplicar", systemImage: "checkmark.circle.fill")
    }
    .buttonStyle(DreamPressStyle())
    .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    Text("Los cambios no se guardan ni modifican otros datos de la app.")
      .dreamFont(14.5, relativeTo: .footnote)
      .foregroundStyle(Palette.muted)
  }
}

/// Opciones de Mi perfil: una tarjeta en iPhone y tarjetas separadas en iPad.
struct ProfileOptionGroup<Content: View>: View {
  @Environment(\.dreamLayout) private var layout
  @ViewBuilder let content: () -> Content

  var body: some View {
    Group {
      if layout.isTablet {
        VStack(spacing: 14, content: content)
      } else {
        VStack(spacing: 0, content: content)
          .padding(.horizontal, 14)
          .padding(.vertical, 2)
          .dreamCard(padding: 0)
      }
    }
    .buttonStyle(DreamPressStyle())
  }
}

struct ProfileOptionLabel: View {
  @Environment(\.dreamLayout) private var layout
  let title: LocalizedStringKey
  let detail: Text
  let systemImage: String
  let color: DreamTileColor
  /// En iPhone solo se muestra el detalle cuando es el valor elegido.
  var showsValue = false
  var isLast = false

  var body: some View {
    let tablet = layout.isTablet
    HStack(spacing: tablet ? 16 : 12) {
      DreamTile(systemImage: systemImage, color: color, size: tablet ? 54 : 42)
      VStack(alignment: .leading, spacing: 2) {
        Text(title).dreamFont(tablet ? 18.5 : 16, .bold)
        if tablet {
          detail.dreamFont(15, .medium, relativeTo: .subheadline).foregroundStyle(Palette.muted)
        }
      }
      .multilineTextAlignment(.leading)
      .frame(maxWidth: .infinity, alignment: .leading)
      if showsValue && !tablet {
        detail.dreamFont(15.5, .semibold, relativeTo: .subheadline).foregroundStyle(Palette.muted)
      }
      DreamChevron()
    }
    .foregroundStyle(Palette.ink)
    .padding(.vertical, tablet ? 0 : 11)
    .contentShape(Rectangle())
    .modifier(ProfileOptionFrame(isLast: isLast))
  }
}

private struct ProfileOptionFrame: ViewModifier {
  @Environment(\.dreamLayout) private var layout
  let isLast: Bool

  func body(content: Content) -> some View {
    if layout.isTablet {
      content.dreamCard(padding: 16, radius: 26)
    } else {
      content.overlay(alignment: .bottom) { if !isLast { DreamDivider() } }
    }
  }
}
