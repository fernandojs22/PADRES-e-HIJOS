import SwiftUI
import UIKit
import XCTest
@testable import Alcancia

final class DarkAppearanceTests: XCTestCase {
  private func luminance(_ color: Color, _ style: UIUserInterfaceStyle) -> Double {
    var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
    UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
      .getRed(&red, green: &green, blue: &blue, alpha: &alpha)
    func linear(_ value: CGFloat) -> Double {
      value <= 0.03928 ? Double(value) / 12.92 : pow((Double(value) + 0.055) / 1.055, 2.4)
    }
    return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
  }

  private func contrast(_ first: Color, _ second: Color, _ style: UIUserInterfaceStyle) -> Double {
    let values = [luminance(first, style), luminance(second, style)].sorted()
    return (values[1] + 0.05) / (values[0] + 0.05)
  }

  func testDarkTextIsReadableOnEveryChildSurface() {
    let surfaces = [
      Palette.surface, Palette.background, Palette.field, Palette.sky, Palette.mint, Palette.rose,
      Palette.sun, Palette.butter, Palette.lilac, BankTint.pink.card, BankTint.sun.card,
    ]
    let texts = [Palette.ink, Palette.muted, Palette.cardMuted, Palette.green]
    for (row, surface) in surfaces.enumerated() {
      for (column, text) in texts.enumerated() {
        XCTAssertGreaterThanOrEqual(
          contrast(text, surface, .dark), 4.5, "fondo \(row), texto \(column)")
      }
    }
    for surface in [Palette.surface, Palette.background, Palette.field] {
      XCTAssertGreaterThanOrEqual(contrast(Palette.blue, surface, .dark), 4.5)
      XCTAssertGreaterThanOrEqual(contrast(Palette.red, surface, .dark), 4.5)
    }
  }

  func testWhiteLabelsAreReadableOnDarkFills() {
    let fills = [
      Palette.inkFill, Palette.blueFill, Palette.success, ClassicPalette.inkFill,
      ClassicPalette.coralFill,
    ]
    for (index, fill) in fills.enumerated() {
      XCTAssertGreaterThanOrEqual(contrast(.white, fill, .dark), 4.5, "relleno \(index)")
    }
  }

  func testDarkTextIsReadableInSimpleMode() {
    for surface in [ClassicPalette.surface, ClassicPalette.background, ClassicPalette.mint] {
      for text in [ClassicPalette.ink, ClassicPalette.green] {
        XCTAssertGreaterThanOrEqual(contrast(text, surface, .dark), 4.5)
      }
    }
    XCTAssertGreaterThanOrEqual(
      contrast(ClassicPalette.coral, ClassicPalette.surface, .dark), 4.5)
  }

  func testLightAppearanceKeepsItsOriginalColors() {
    XCTAssertEqual(luminance(Palette.surface, .light), 1, accuracy: 0.001)
    XCTAssertEqual(
      luminance(Palette.ink, .light), luminance(Color(hex: 0x21194F), .light), accuracy: 0.001)
    XCTAssertEqual(luminance(ClassicPalette.surface, .light), 1, accuracy: 0.001)
  }
}
