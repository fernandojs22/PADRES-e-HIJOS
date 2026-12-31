import SwiftUI
import UIKit

/// Origen de la imagen que representa una alcancía o un perfil.
enum BankAvatar: Equatable {
  case profile(defaultAsset: String)
  case photo(Data)
  case asset(String)
  case shared(symbol: String?, photo: Data?)
  case unknown
}

/// Colores de una alcancía. El orden se conserva para que cada una se reconozca.
enum BankTint: CaseIterable, Equatable {
  case sky
  case mint
  case pink
  case lilac
  case sun

  var card: Color {
    switch self {
    case .sky: Palette.sky
    case .mint: Color(light: 0xCFF6E1, dark: 0x1B4A3A)
    case .pink: Color(light: 0xFFE2EA, dark: 0x50304A)
    case .lilac: Palette.lilac
    case .sun: Color(light: 0xFFEDB8, dark: 0x4D3E1B)
    }
  }

  var circle: Color {
    switch self {
    case .sky: Color(light: 0xCFE6FF, dark: 0x2B4C7E)
    case .mint: Palette.mint
    case .pink: Color(light: 0xFFD8E3, dark: 0x643A55)
    case .lilac: Color(light: 0xDDD2FF, dark: 0x51448A)
    case .sun: Color(light: 0xBFEFF3, dark: 0x1F5560)
    }
  }

  static func member(at index: Int) -> BankTint {
    [.mint, .pink, .lilac][((index % 3) + 3) % 3]
  }
}

/// Quita el fondo blanco de los avatares ilustrados al mostrarlos.
///
/// Así un solo archivo sirve para los círculos y para los paisajes. Una foto
/// corriente no tiene los bordes blancos y se muestra completa en un círculo.
enum AvatarCutout {
  private final class Entry {
    let image: UIImage?
    init(_ image: UIImage?) { self.image = image }
  }

  private static let cache: NSCache<NSString, Entry> = {
    let cache = NSCache<NSString, Entry>()
    cache.countLimit = 40
    return cache
  }()
  private static let maximumPixels = 384

  static func image(named name: String) -> UIImage? {
    cached("asset:" + name) { UIImage(named: name) }
  }

  static func image(from data: Data) -> UIImage? {
    // `Data.hashValue` solo usa los primeros bytes; aquí se combinan todos.
    var hasher = Hasher()
    data.withUnsafeBytes { hasher.combine(bytes: $0) }
    return cached("data:\(data.count):\(hasher.finalize())") { UIImage(data: data) }
  }

  private static func cached(_ key: String, _ source: () -> UIImage?) -> UIImage? {
    if let entry = cache.object(forKey: key as NSString) { return entry.image }
    let result = source().flatMap(removeWhiteBackground)
    cache.setObject(Entry(result), forKey: key as NSString)
    return result
  }

  static func removeWhiteBackground(from image: UIImage) -> UIImage? {
    guard let source = image.cgImage else { return nil }
    let ratio = min(1, CGFloat(maximumPixels) / CGFloat(max(source.width, source.height)))
    let width = Int(CGFloat(source.width) * ratio)
    let height = Int(CGFloat(source.height) * ratio)
    guard width > 16, height > 16 else { return nil }
    var pixels = [UInt8](repeating: 255, count: width * height * 4)
    let space = CGColorSpaceCreateDeviceRGB()
    let info = CGImageAlphaInfo.premultipliedLast.rawValue
    let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
      guard let context = CGContext(
        data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
        bytesPerRow: width * 4, space: space, bitmapInfo: info)
      else { return false }
      let bounds = CGRect(x: 0, y: 0, width: width, height: height)
      context.setFillColor(red: 1, green: 1, blue: 1, alpha: 1)
      context.fill(bounds)
      context.interpolationQuality = .high
      context.draw(source, in: bounds)
      return true
    }
    guard drawn, clearBackground(&pixels, width: width, height: height) else { return nil }
    guard let provider = CGDataProvider(data: Data(pixels) as CFData),
      let result = CGImage(
        width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: width * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: info),
        provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    else { return nil }
    return UIImage(cgImage: result)
  }

  private static func clearBackground(
    _ pixels: inout [UInt8], width: Int, height: Int
  ) -> Bool {
    pixels.withUnsafeMutableBufferPointer { pixels in
      func lowest(_ index: Int) -> UInt8 {
        min(pixels[index * 4], min(pixels[index * 4 + 1], pixels[index * 4 + 2]))
      }

      var border: [Int] = []
      for x in 0..<width { border.append(x) }
      for y in 0..<(height / 2) { border += [y * width, y * width + width - 1] }
      let white = border.reduce(0) { $0 + (lowest($1) >= 248 ? 1 : 0) }
      guard white * 100 >= border.count * 97 else { return false }

      var background = [Bool](repeating: false, count: width * height)
      var pending = border
      for x in 0..<width { pending.append((height - 1) * width + x) }
      for y in (height / 2)..<height { pending += [y * width, y * width + width - 1] }
      while let index = pending.popLast() {
        guard !background[index], lowest(index) >= 236 else { continue }
        background[index] = true
        let x = index % width
        if x > 0 { pending.append(index - 1) }
        if x < width - 1 { pending.append(index + 1) }
        if index >= width { pending.append(index - width) }
        if index < width * (height - 1) { pending.append(index + width) }
      }

      for index in 0..<(width * height) {
        if background[index] {
          for channel in 0..<4 { pixels[index * 4 + channel] = 0 }
          continue
        }
        let x = index % width
        let y = index / width
        var touchesBackground = false
        for dy in -1...1 where !touchesBackground {
          for dx in -1...1 {
            let column = x + dx
            let row = y + dy
            if column >= 0, row >= 0, column < width, row < height,
              background[row * width + column]
            {
              touchesBackground = true
              break
            }
          }
        }
        guard touchesBackground else { continue }
        // Convierte el blanco mezclado del borde en transparencia.
        let alpha = min(1, max(0, Double(255 - lowest(index)) / 110))
        for channel in 0..<3 {
          let value = Double(pixels[index * 4 + channel]) - 255 * (1 - alpha)
          pixels[index * 4 + channel] = UInt8(max(0, min(255 * alpha, value)))
        }
        pixels[index * 4 + 3] = UInt8(alpha * 255)
      }
      return true
    }
  }
}

/// Entrega la foto del perfil guardada en el dispositivo o el avatar inicial.
private struct ProfileImage<Content: View>: View {
  @AppStorage private var photo: Data?
  private let defaultAsset: String
  private let content: (UIImage?, UIImage?) -> Content

  init(
    storageKey: String, defaultAsset: String,
    @ViewBuilder content: @escaping (UIImage?, UIImage?) -> Content
  ) {
    _photo = AppStorage(storageKey)
    self.defaultAsset = defaultAsset
    self.content = content
  }

  var body: some View {
    if let photo, let image = UIImage(data: photo) {
      content(AvatarCutout.image(from: photo), image)
    } else {
      content(AvatarCutout.image(named: defaultAsset), UIImage(named: defaultAsset))
    }
  }
}

private struct AvatarSource<Content: View>: View {
  @Environment(\.profilePhotoStorageKey) private var storageKey
  let avatar: BankAvatar
  @ViewBuilder let content: (UIImage?, UIImage?) -> Content

  var body: some View {
    switch avatar {
    case .profile(let asset):
      if let storageKey {
        ProfileImage(storageKey: storageKey, defaultAsset: asset, content: content)
      } else {
        content(AvatarCutout.image(named: asset), UIImage(named: asset))
      }
    case .asset(let name):
      content(AvatarCutout.image(named: name), UIImage(named: name))
    case .photo(let data), .shared(_, .some(let data)):
      content(AvatarCutout.image(from: data), UIImage(data: data))
    case .shared, .unknown:
      content(nil, nil)
    }
  }
}

/// Avatar redondo con fondo de color y borde blanco.
struct DreamAvatar: View {
  let avatar: BankAvatar
  var size: CGFloat = 58
  var background = Palette.surface
  var border: CGFloat = 4

  var body: some View {
    AvatarSource(avatar: avatar) { cutout, full in
      ZStack {
        Circle().fill(isSharedSymbol(full) ? BankTint.sun.circle : background)
        if let cutout {
          Image(uiImage: cutout).resizable().scaledToFit().offset(y: size * 0.05)
        } else if let full {
          Image(uiImage: full).resizable().scaledToFill()
        } else if case .shared(let symbol, _) = avatar {
          DreamPicture(symbol: DreamArtwork.bankSymbol(symbol), size: size * 0.64)
        } else {
          Image(systemName: "person.fill")
            .font(.system(size: size * 0.42, weight: .bold))
            .foregroundStyle(Palette.muted)
        }
      }
      .frame(width: size, height: size)
      .clipShape(Circle())
      .overlay { Circle().strokeBorder(Palette.surface, lineWidth: border) }
      .background { Circle().fill(Palette.surface).shadow(color: Palette.shadow.opacity(0.14), radius: 5, y: 4) }
    }
    .accessibilityHidden(true)
  }

  private func isSharedSymbol(_ image: UIImage?) -> Bool {
    if case .shared = avatar { return image == nil }
    return false
  }
}

/// Personaje dentro de un paisaje. Una foto corriente aparece en un círculo.
struct DreamCharacter: View {
  let avatar: BankAvatar
  let size: CGFloat
  /// Sin fotos, una imagen sin recorte deja libre el espacio.
  var showsPhotos = true

  var body: some View {
    AvatarSource(avatar: avatar) { cutout, _ in
      if let cutout {
        Image(uiImage: cutout).resizable().scaledToFit().frame(width: size, height: size)
      } else if showsPhotos {
        DreamAvatar(avatar: avatar, size: size * 0.78)
          .frame(width: size, height: size, alignment: .center)
      }
    }
    .accessibilityHidden(true)
  }
}

struct DreamMascot: View {
  let width: CGFloat

  var body: some View {
    Image("Mascot").resizable().scaledToFit().frame(width: width).accessibilityHidden(true)
  }
}

struct DreamChest: View {
  let width: CGFloat

  var body: some View {
    Image("WelcomeChestTransparent").resizable().scaledToFit().frame(width: width)
      .accessibilityHidden(true)
  }
}

/// Globo blanco que se apoya sobre un paisaje.
struct DreamBubble<Content: View>: View {
  var padding: CGFloat = 14
  var radius: CGFloat = 22
  @ViewBuilder let content: () -> Content

  var body: some View {
    content()
      .padding(.horizontal, padding + 3)
      .padding(.vertical, padding)
      .background {
        RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Palette.surface)
          .shadow(color: Palette.shadow.opacity(0.13), radius: 10, y: 7)
      }
  }
}
