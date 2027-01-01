// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import ImageIO
import PhotosUI
import SwiftUI
import UIKit

struct ClassicProfileAvatar: View {
  @AppStorage private var photo: Data?
  let defaultAsset: String

  init(storageKey: String, defaultAsset: String) {
    _photo = AppStorage(storageKey)
    self.defaultAsset = defaultAsset
  }

  var body: some View {
    if let photo, let avatar = UIImage(data: photo) {
      Image(uiImage: avatar)
        .resizable()
        .scaledToFill()
    } else {
      Image(systemName: "person.crop.circle.fill")
        .resizable().scaledToFit().foregroundStyle(.secondary)
    }
  }
}

struct ClassicProfilePhotoPicker: View {
  @AppStorage private var photo: Data?
  @AppStorage private var selectedAt: Double
  let defaultAsset: String
  private let photoKey: String
  private let isOwner: Bool
  private let onSaved: () -> Void
  @State private var showingOptions = false
  @State private var showingLibrary = false
  @State private var showingAnimals = false
  @State private var photoItem: PhotosPickerItem?
  @State private var failure: String?

  init(
    storageKey: String, defaultAsset: String, isOwner: Bool,
    onSaved: @escaping () -> Void = {}
  ) {
    photoKey = storageKey
    self.isOwner = isOwner
    self.onSaved = onSaved
    self.defaultAsset = defaultAsset
    _photo = AppStorage(storageKey)
    _selectedAt = AppStorage(wrappedValue: 0, storageKey + ".updatedAt")
  }

  var body: some View {
    Button { showingOptions = true } label: {
      ClassicProfileAvatar(storageKey: photoKey, defaultAsset: defaultAsset)
        .frame(width: 100, height: 100)
        .background(Color.purple.opacity(0.13), in: Circle())
        .clipShape(Circle())
        .overlay(alignment: .bottomTrailing) { ClassicAvatarCameraBadge() }
    }
    .buttonStyle(.plain)
    .accessibilityLabel("Cambiar foto de perfil")
    .confirmationDialog("Cambiar foto de perfil", isPresented: $showingOptions) {
      Button("Elegir de la fototeca") { showingLibrary = true }
      Button("Elegir un avatar de animales") { showingAnimals = true }
      Button("Cancelar", role: .cancel) {}
    }
    .photosPicker(isPresented: $showingLibrary, selection: $photoItem, matching: .images)
    .task(id: photoItem) {
      guard let photoItem else { return }
      defer { self.photoItem = nil }
      do {
        guard let data = try await photoItem.loadTransferable(type: Data.self),
          let thumbnail = ProfileImageThumbnail.make(from: data) else {
          failure = "Puedes elegir otra imagen."
          return
        }
        save(thumbnail)
      } catch { failure = error.localizedDescription }
    }
    .sheet(isPresented: $showingAnimals) {
      ClassicAnimalProfilePicker(
        isOwner: isOwner,
        initialGender: FamilyOnboardingProfile.load(at: photoKey)?.gender ?? .unspecified
      ) { data in
        showingAnimals = false
        save(data)
      }
    }
    .alert("No se pudo guardar la foto", isPresented: Binding(
      get: { failure != nil }, set: { if !$0 { failure = nil } }
    )) {
      Button("Entendido", role: .cancel) { failure = nil }
    } message: { Text(failure ?? "") }
  }

  private func save(_ data: Data) {
    if isOwner {
      do { try FamilyPreferenceSync.shared.savePortrait(data, animal: "", at: photoKey) }
      catch { failure = "No se pudo guardar la foto."; return }
    }
    selectedAt = Date.now.timeIntervalSince1970
    photo = data
    onSaved()
  }
}

private struct ClassicAnimalProfilePicker: View {
  @Environment(\.dismiss) private var dismiss
  let isOwner: Bool
  let save: (Data) -> Void
  @State private var gender: FamilyOnboardingProfile.Gender

  init(
    isOwner: Bool, initialGender: FamilyOnboardingProfile.Gender,
    save: @escaping (Data) -> Void
  ) {
    self.isOwner = isOwner
    self.save = save
    _gender = State(initialValue: initialGender == .unspecified ? .masculine : initialGender)
  }

  var body: some View {
    NavigationStack {
      Form {
        Picker("Avatares", selection: $gender) {
          Text(isOwner ? "Hombre" : "Chico").tag(FamilyOnboardingProfile.Gender.masculine)
          Text(isOwner ? "Mujer" : "Chica").tag(FamilyOnboardingProfile.Gender.feminine)
        }
        .pickerStyle(.segmented)
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
          ForEach(
            Array(gender.avatars(isOwner: isOwner).enumerated()), id: \.offset
          ) { index, name in
            Button {
              guard let data = UIImage(named: name)?.jpegData(compressionQuality: 0.85)
              else { return }
              save(data)
            } label: {
              Image(name).resizable().scaledToFit()
                .frame(width: 96, height: 96).clipShape(Circle())
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Avatar \(index + 1)"))
          }
        }
      }
      .navigationTitle("Elige un avatar")
      .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } } }
    }
  }
}

struct ClassicAvatarPhotoPicker<Avatar: View>: View {
  let accessibilityTitle: String
  let size: CGFloat
  @ViewBuilder let avatar: () -> Avatar
  let save: (Data) async throws -> Void

  @State private var selection: PhotosPickerItem?
  @State private var saving = false
  @State private var failure: String?

  var body: some View {
    PhotosPicker(selection: $selection, matching: .images) {
      avatar()
        .frame(width: size, height: size)
        .background(Color.purple.opacity(0.13), in: Circle())
        .clipShape(Circle())
        .overlay(alignment: .bottomTrailing) {
          ClassicAvatarCameraBadge()
        }
    }
    .accessibilityLabel(accessibilityTitle)
    .buttonStyle(.plain)
    .disabled(saving)
    .task(id: selection) {
      guard let item = selection else { return }
      saving = true
      defer {
        saving = false
        if selection == item { selection = nil }
      }
      do {
        guard let data = try await item.loadTransferable(type: Data.self),
          let thumbnail = ProfileImageThumbnail.make(from: data)
        else {
          if !Task.isCancelled { failure = "Puedes elegir otra imagen." }
          return
        }
        try Task.checkCancellation()
        try await save(thumbnail)
      } catch {
        if !Task.isCancelled { failure = error.localizedDescription }
      }
    }
    .alert("No se pudo guardar la foto", isPresented: Binding(
      get: { failure != nil }, set: { if !$0 { failure = nil } }
    )) {
      Button("Entendido", role: .cancel) { failure = nil }
    } message: {
      Text(failure ?? "")
    }
  }
}

struct ClassicAvatarCameraBadge: View {
  var body: some View {
    Image(systemName: "camera.fill")
      .font(.footnote)
      .padding(7)
      .foregroundStyle(.white)
      .background(ClassicPalette.inkFill, in: Circle())
      .accessibilityHidden(true)
  }
}
