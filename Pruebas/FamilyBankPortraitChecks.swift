import UIKit

#if XCODE_TESTS
  @testable import Alcancia
#else
  @main
  @MainActor
  struct FamilyBankPortraitChecksEntry {
    static func main() throws { try FamilyBankPortraitChecks.main() }
  }
#endif
struct FamilyBankPortraitChecks {
  @MainActor
  static func main() throws {
    let size = CGSize(width: 640, height: 480)
    let source = UIGraphicsImageRenderer(size: size).pngData { context in
      UIColor.blue.setFill()
      context.fill(CGRect(origin: .zero, size: size))
    }

    guard let reduced = FamilyBankPortrait.thumbnail(from: source),
      let image = UIImage(data: reduced), let pixels = image.cgImage
    else { throw CocoaError(.coderReadCorrupt) }
    precondition(!FamilyBankPortrait.accepts(source))
    precondition(FamilyBankPortrait.accepts(reduced))
    precondition(reduced.count <= FamilyBankPortrait.maximumBytes)
    precondition(pixels.width == FamilyBankPortrait.maximumPixels)
    precondition(pixels.height <= FamilyBankPortrait.maximumPixels)
    precondition(!FamilyBankPortrait.accepts(Data("sin imagen".utf8)))

    let older = Date(timeIntervalSince1970: 100)
    let newer = Date(timeIntervalSince1970: 101)
    precondition(!FamilyBankPortrait.shouldPublish(selectedAt: nil, over: older))
    precondition(!FamilyBankPortrait.shouldPublish(selectedAt: older, over: newer))
    precondition(!FamilyBankPortrait.shouldPublish(selectedAt: older, over: older))
    precondition(FamilyBankPortrait.shouldPublish(selectedAt: newer, over: older))
    print("Miniatura protegida y orden de selección de fotos verificados.")
  }
}
