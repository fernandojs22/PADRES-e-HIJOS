import CoreText
import SwiftUI
import UIKit

/// Título grande con contorno. Se dibuja con letras de la app, sin imágenes.
struct OutlinedTitle: View {
  struct Line {
    let text: String
    let color: Color
  }

  let lines: [Line]
  let outline: Color
  let size: CGFloat

  private var lineHeight: CGFloat { size * 1.03 }

  var body: some View {
    Canvas { context, canvas in
      let paths = lines.map { Self.path(for: $0.text, size: size) }
      let stroke = size * 0.24
      let widest = paths.map(\.boundingRect.width).max() ?? 0
      let scale = min(1, canvas.width / max(widest + stroke, 1))
      context.translateBy(x: canvas.width / 2, y: 0)
      context.scaleBy(x: scale, y: scale)
      let placed = paths.enumerated().map { index, path in
        path.applying(CGAffineTransform(
          translationX: -path.boundingRect.midX,
          y: size * 0.95 + CGFloat(index) * lineHeight))
      }
      let style = StrokeStyle(lineWidth: stroke, lineCap: .round, lineJoin: .round)
      for path in placed {
        context.stroke(
          path.offsetBy(dx: 0, dy: size * 0.1), with: .color(outline.opacity(0.28)), style: style)
      }
      for path in placed { context.stroke(path, with: .color(outline), style: style) }
      for (index, path) in placed.enumerated() {
        context.fill(path, with: .color(lines[index].color))
      }
    }
    .frame(height: lineHeight * CGFloat(lines.count) + size * 0.38)
    .accessibilityElement()
    .accessibilityLabel(Text(verbatim: lines.map(\.text).joined(separator: " ")))
    .accessibilityAddTraits(.isHeader)
  }

  /// Convierte el texto en un contorno con la línea base en cero.
  private static func path(for text: String, size: CGFloat) -> Path {
    let base = UIFont.systemFont(ofSize: size, weight: .heavy)
    let font = base.fontDescriptor.withDesign(.rounded).map { UIFont(descriptor: $0, size: size) }
      ?? base
    let line = CTLineCreateWithAttributedString(
      NSAttributedString(string: text, attributes: [.font: font]))
    let result = CGMutablePath()
    for run in CTLineGetGlyphRuns(line) as? [CTRun] ?? [] {
      let attributes = CTRunGetAttributes(run) as NSDictionary
      guard let runFont = attributes[kCTFontAttributeName as String] else { continue }
      let count = CTRunGetGlyphCount(run)
      var glyphs = [CGGlyph](repeating: 0, count: count)
      var positions = [CGPoint](repeating: .zero, count: count)
      CTRunGetGlyphs(run, CFRange(location: 0, length: count), &glyphs)
      CTRunGetPositions(run, CFRange(location: 0, length: count), &positions)
      for index in 0..<count {
        guard let glyph = CTFontCreatePathForGlyph(runFont as! CTFont, glyphs[index], nil)
        else { continue }
        result.addPath(
          glyph,
          transform: CGAffineTransform(
            a: 1, b: 0, c: 0, d: -1, tx: positions[index].x, ty: -positions[index].y))
      }
    }
    return Path(result)
  }
}
