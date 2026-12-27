import ImageIO
import PhotosUI
import SwiftUI
import UIKit

private struct ProfilePhotoStorageKey: EnvironmentKey {
  static let defaultValue: String? = nil
}

extension EnvironmentValues {
  var profilePhotoStorageKey: String? {
    get { self[ProfilePhotoStorageKey.self] }
    set { self[ProfilePhotoStorageKey.self] = newValue }
  }
}

struct ProfileAvatar: View {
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
      Image(defaultAsset)
        .resizable()
        .scaledToFit()
    }
  }
}

struct ProfilePhotoPicker: View {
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
      ProfileAvatar(storageKey: photoKey, defaultAsset: defaultAsset)
        .frame(width: 100, height: 100)
        .background(Color.purple.opacity(0.13), in: Circle())
        .clipShape(Circle())
        .overlay(alignment: .bottomTrailing) { AvatarCameraBadge() }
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
      AnimalProfilePicker(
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
    selectedAt = Date.now.timeIntervalSince1970
    photo = data
    onSaved()
  }
}

private struct AnimalProfilePicker: View {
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
              VStack {
                Image(name).resizable().scaledToFit()
                  .frame(width: 96, height: 96).clipShape(Circle())
                Text("Avatar \(index + 1)")
              }
              .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
          }
        }
      }
      .navigationTitle("Elige un avatar")
      .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } } }
    }
  }
}

struct ProfileImageThumbnail {
  static func make(from data: Data) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 512,
      ] as CFDictionary)
    else { return nil }
    return UIImage(cgImage: image).jpegData(compressionQuality: 0.85)
  }
}

struct AvatarPhotoPicker<Avatar: View>: View {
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
          AvatarCameraBadge()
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


struct AvatarCameraBadge: View {
  var body: some View {
    Image(systemName: "camera.fill")
      .font(.footnote)
      .padding(7)
      .foregroundStyle(.white)
      .background(Palette.ink, in: Circle())
      .accessibilityHidden(true)
  }
}
