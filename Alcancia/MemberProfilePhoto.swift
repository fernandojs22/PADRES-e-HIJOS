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

/// Avatares a la vista y acceso a la fototeca. Cada elección se guarda al tocarla.
struct ProfilePhotoPicker: View {
  @Environment(\.dreamLayout) private var layout
  @AppStorage private var photo: Data?
  @AppStorage private var selectedAt: Double
  @AppStorage private var animal: String
  @Binding var gender: FamilyOnboardingProfile.Gender
  private let isOwner: Bool
  private let storageKey: String
  @State private var photoItem: PhotosPickerItem?
  @State private var failure: String?

  init(storageKey: String, isOwner: Bool, gender: Binding<FamilyOnboardingProfile.Gender>) {
    self.isOwner = isOwner
    self.storageKey = storageKey
    _gender = gender
    _photo = AppStorage(storageKey)
    _selectedAt = AppStorage(wrappedValue: 0, storageKey + ".updatedAt")
    _animal = AppStorage(wrappedValue: "", FamilyOnboardingProfile.animalKey(for: storageKey))
  }

  var body: some View {
    let avatars = gender.avatars(isOwner: isOwner).enumerated().map {
      AnimalOption(id: $0.element, index: $0.offset)
    }
    VStack(alignment: .leading, spacing: 12) {
      HStack {
        Text("Elige tu avatar").dreamFont(16.5, .bold, relativeTo: .headline)
          .accessibilityAddTraits(.isHeader)
        Spacer(minLength: 8)
        Picker("Género", selection: Binding(
          get: { gender == .feminine ? .feminine : .masculine }, set: { gender = $0 }
        )) {
          Text(isOwner ? "Hombre" : "Chico").tag(FamilyOnboardingProfile.Gender.masculine)
          Text(isOwner ? "Mujer" : "Chica").tag(FamilyOnboardingProfile.Gender.feminine)
        }
        .pickerStyle(.segmented)
        .frame(maxWidth: 170)
      }
      DreamGrid(
        items: avatars, columns: layout == .phone ? 3 : 6, spacing: 9, stretchesLastRow: false
      ) { option in
        DreamPick(selected: animal == option.id, minHeight: 76, action: { choose(option.id) }) {
          DreamAvatar(
            avatar: .asset(option.id), size: layout == .phone ? 60 : 52,
            background: AnimalOption.colors[option.index % AnimalOption.colors.count], border: 3)
        }
        .accessibilityLabel(Text("Avatar \(option.index + 1)"))
      }
      PhotosPicker(selection: $photoItem, matching: .images) {
        DreamButtonLabel(
          "Usar una foto", systemImage: "camera.fill", tone: .soft, height: 50, size: 16.5)
      }
      .buttonStyle(DreamPressStyle())
    }
    .task { recognizeInitialAvatar() }
    .task(id: photoItem) {
      guard let photoItem else { return }
      defer { self.photoItem = nil }
      do {
        guard let data = try await photoItem.loadTransferable(type: Data.self),
          let thumbnail = ProfileImageThumbnail.make(from: data) else {
          failure = "Puedes elegir otra imagen."
          return
        }
        save(thumbnail, animal: "")
      } catch { failure = error.localizedDescription }
    }
    .alert("No se pudo guardar la foto", isPresented: Binding(
      get: { failure != nil }, set: { if !$0 { failure = nil } }
    )) {
      Button("Entendido", role: .cancel) { failure = nil }
    } message: { Text(failure ?? "") }
  }

  /// Marca el avatar de los perfiles creados antes de guardar su nombre.
  private func recognizeInitialAvatar() {
    guard animal.isEmpty, let photo,
      let initial = FamilyOnboardingProfile.load(at: storageKey)?.avatar,
      initial.hasPrefix("Animal"),
      UIImage(named: initial)?.jpegData(compressionQuality: 0.85) == photo
    else { return }
    animal = initial
  }

  private func choose(_ name: String) {
    guard name != animal, let data = UIImage(named: name)?.jpegData(compressionQuality: 0.85)
    else { return }
    save(data, animal: name)
  }

  private func save(_ data: Data, animal name: String) {
    if isOwner {
      do { try FamilyPreferenceSync.shared.savePortrait(data, animal: name, at: storageKey) }
      catch { failure = "No se pudo guardar la foto."; return }
    }
    selectedAt = Date.now.timeIntervalSince1970
    photo = data
    animal = name
  }
}

private struct AnimalOption: Identifiable {
  static let colors: [Color] = [
    Color(light: 0xCFE6FF, dark: 0x2B4C7E), Color(light: 0xC9F5DE, dark: 0x1D5540), Color(light: 0xFFD8E3, dark: 0x643A55), Color(light: 0xFFE7A8, dark: 0x5C4716),
    Color(light: 0xEBE5FF, dark: 0x3E346F), Color(light: 0xBFEFF3, dark: 0x1F5560),
  ]
  let id: String
  let index: Int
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
      .background(Palette.inkFill, in: Circle())
      .accessibilityHidden(true)
  }
}
