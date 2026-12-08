#if DEBUG
  import ImageIO
  import SwiftUI
  import UIKit
  import UniformTypeIdentifiers

  enum FamilyBankPortrait {
    static let maximumBytes = 32_000
    static let maximumPixels = 176

    static func shouldPublish(selectedAt: Date?, over previousDate: Date?) -> Bool {
      guard let selectedAt else { return false }
      return selectedAt > (previousDate ?? .distantPast)
    }

    static func thumbnail(from photo: Data) -> Data? {
      guard let source = CGImageSourceCreateWithData(photo as CFData, nil),
        let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
          kCGImageSourceCreateThumbnailFromImageAlways: true,
          kCGImageSourceCreateThumbnailWithTransform: true,
          kCGImageSourceThumbnailMaxPixelSize: maximumPixels,
        ] as CFDictionary),
        let thumbnail = UIImage(cgImage: image).jpegData(compressionQuality: 0.68),
        accepts(thumbnail)
      else { return nil }
      return thumbnail
    }

    static func accepts(_ thumbnail: Data) -> Bool {
      guard !thumbnail.isEmpty, thumbnail.count <= maximumBytes,
        let source = CGImageSourceCreateWithData(thumbnail as CFData, nil),
        CGImageSourceGetType(source) as String? == UTType.jpeg.identifier,
        let info = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
        let width = info[kCGImagePropertyPixelWidth] as? Int,
        let height = info[kCGImagePropertyPixelHeight] as? Int
      else { return false }
      return (1...maximumPixels).contains(width) && (1...maximumPixels).contains(height)
    }
  }

  struct ObservedProfilePhoto: View {
    @AppStorage private var photo: Data?
    let onChange: () -> Void

    init(storageKey: String, onChange: @escaping () -> Void) {
      _photo = AppStorage(storageKey)
      self.onChange = onChange
    }

    var body: some View {
      Color.clear
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onChange(of: photo) { _, _ in onChange() }
    }
  }
#endif
