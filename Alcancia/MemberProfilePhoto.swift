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
  @State private var selection: PhotosPickerItem?
  @State private var failed = false

  init(storageKey: String) {
    _photo = AppStorage(storageKey)
    _selectedAt = AppStorage(wrappedValue: 0, storageKey + ".updatedAt")
  }

  var body: some View {
    PhotosPicker(selection: $selection, matching: .images) {
      Label("Elegir de la fototeca", systemImage: "photo")
    }
    .task(id: selection) {
      guard let item = selection else { return }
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
          if !Task.isCancelled, selection == item { failed = true }
          return
        }
        guard !Task.isCancelled, selection == item else { return }
        selectedAt = Date.now.timeIntervalSince1970
        photo = thumbnail
      } catch {
        if !Task.isCancelled, selection == item { failed = true }
      }
    }
    .alert("No se pudo cargar la foto", isPresented: $failed) {
      Button("Entendido", role: .cancel) {}
    } message: {
      Text("Tu foto actual se conservó. Puedes elegir otra imagen.")
    }
  }
}
