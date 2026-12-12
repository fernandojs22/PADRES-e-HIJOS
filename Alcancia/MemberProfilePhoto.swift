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
  private let onSaved: () -> Void

  init(storageKey: String, defaultAsset: String, onSaved: @escaping () -> Void = {}) {
    photoKey = storageKey
    self.onSaved = onSaved
    self.defaultAsset = defaultAsset
    _photo = AppStorage(storageKey)
    _selectedAt = AppStorage(wrappedValue: 0, storageKey + ".updatedAt")
  }

  var body: some View {
    AvatarPhotoPicker(accessibilityTitle: "Cambiar foto de perfil", size: 100) {
      ProfileAvatar(storageKey: photoKey, defaultAsset: defaultAsset)
    } save: { thumbnail in
      selectedAt = Date.now.timeIntervalSince1970
      photo = thumbnail
      onSaved()
    }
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
          let source = CGImageSourceCreateWithData(data as CFData, nil),
          let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512,
          ] as CFDictionary),
          let thumbnail = UIImage(cgImage: image).jpegData(compressionQuality: 0.85)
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
