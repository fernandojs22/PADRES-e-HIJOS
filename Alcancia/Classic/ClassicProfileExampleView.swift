// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI

struct ClassicProfileExampleView: View {
  let role: AppRole
  let onExit: () -> Void
  let familyManagement: (() -> AnyView)?
  let sessionSettings: (() -> AnyView)?
  let profileDetails: (() -> AnyView)?
  @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
  @Environment(\.dismiss) private var dismiss
  @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.system
  @State private var name: String
  @State private var showingSaved = false
  @State private var showingExit = false
  @State private var showingPhotoOptions = false

  init(
    role: AppRole, familyManagement: (() -> AnyView)? = nil,
    sessionSettings: (() -> AnyView)? = nil, profileDetails: (() -> AnyView)? = nil,
    onExit: @escaping () -> Void
  ) {
    self.role = role
    self.onExit = onExit
    self.familyManagement = familyManagement
    self.sessionSettings = sessionSettings
    self.profileDetails = profileDetails
    _name = State(initialValue: role == .administrator ? "Fernando" : "Xavier")
  }

  private var defaultAsset: String { role == .administrator ? "Avatar" : "Xavier" }

  var body: some View {
    Form {
      Section {
        VStack(spacing: 10) {
          if let profilePhotoStorageKey {
            ClassicProfilePhotoPicker(
              storageKey: profilePhotoStorageKey, defaultAsset: defaultAsset,
              isOwner: role == .administrator
            ) {
              dismiss()
            }
          } else {
            Image(defaultAsset)
              .resizable()
              .scaledToFit()
              .frame(width: 100, height: 100)
              .background(Color.purple.opacity(0.13), in: Circle())
              .clipShape(Circle())
              .accessibilityHidden(true)
          }
          Text(role == .administrator ? "Administrador" : "Miembro")
            .font(.headline)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
      }
      if let profileDetails { profileDetails() }
      Section {
        Picker("Idioma", selection: $language) {
          Text("Por defecto").tag(AppLanguage.system)
          Text("Español").tag("es")
          Text("English").tag("en")
        }
      }
      if let familyManagement {
        Section {
          NavigationLink {
            familyManagement()
          } label: {
            Label("Administrar familia", systemImage: "person.2")
          }
        }
      }
      if let sessionSettings { sessionSettings() }
      #if DEBUG
        if role == .administrator, familyManagement != nil {
          Section {
            NavigationLink { AdministratorPurchaseTestView() } label: {
              Label("Prueba de StoreKit", systemImage: "checkmark.seal")
            }
          }
        }
      #endif
      if familyManagement != nil && role == .member {
        Section {
          Button(
            "Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive
          ) {
            showingExit = true
          }
        } footer: {
          Text("Vuelve a comprobar el acceso para elegir una familia.")
        }
      }
      if familyManagement == nil {
        exampleProfile
      }
    }
    .scrollContentBackground(.hidden)
    .background(ClassicPalette.background)
    .classicTint()
    .navigationTitle("Mi perfil")
    .navigationBarTitleDisplayMode(.inline)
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

  @ViewBuilder
  private var exampleProfile: some View {
    Section {
      TextField("Nombre visible", text: $name)
        .formKeyboard(capitalization: .words)
      Button {
        showingPhotoOptions = true
      } label: {
        Label("Cambiar foto", systemImage: "camera.fill")
      }
      .popover(isPresented: $showingPhotoOptions, arrowEdge: .bottom) {
        VStack(alignment: .leading, spacing: 0) {
          Text("Cambiar foto")
            .font(.headline)
          Text("Opciones de ejemplo, aún no disponibles.")
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.top, 6)
          Button {
            showingPhotoOptions = false
          } label: {
            Label("Elegir de la fototeca", systemImage: "photo")
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(.vertical, 12)
          }
          Divider()
          Button {
            showingPhotoOptions = false
          } label: {
            Label("Tomar foto", systemImage: "camera")
              .frame(maxWidth: .infinity, alignment: .leading)
              .padding(.vertical, 12)
          }
        }
        .padding(18)
        .frame(maxWidth: 290)
        .presentationCompactAdaptation(.popover)
      }
    } header: {
      Text("Tu perfil de ejemplo")
    } footer: {
      Text("La fototeca y la cámara estarán disponibles más adelante.")
    }
    Section {
      Button {
        showingSaved = true
      } label: {
        Label("Aplicar", systemImage: "checkmark.circle.fill")
          .frame(maxWidth: .infinity)
      }
      .disabled(name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
      Text("Los cambios no se guardan ni modifican otros datos de la app.")
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
    Section {
      Button("Salir", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
        showingExit = true
      }
      Text("Volverás a la selección de roles.")
        .font(.footnote)
        .foregroundStyle(.secondary)
    }
  }
}
