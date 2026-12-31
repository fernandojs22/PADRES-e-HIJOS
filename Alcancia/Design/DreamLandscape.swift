import SwiftUI

/// Paisaje dibujado con código. No añade imágenes al paquete de la app.
struct DreamLandscape: View {
  @Environment(\.colorScheme) private var colorScheme
  var horizon = 0.62
  var top = Color(light: 0x8CCBFF, dark: 0x1C2A63)
  var low = Color(light: 0xE3F5FF, dark: 0x46589C)
  var showsSun = true
  var showsTrees = true
  var showsClouds = true
  var showsFlowers = false

  static let sunsetTop = Color(light: 0xFFC9B8, dark: 0x4A2A5E)
  static let sunsetLow = Color(light: 0xFFF1DF, dark: 0x8A5570)
  static let dreamTop = Color(light: 0xA99BF5, dark: 0x2A2163)
  static let dreamLow = Color(light: 0xFFE9D6, dark: 0x6A5596)

  var body: some View {
    Canvas { context, size in draw(in: &context, size: size) }
      .accessibilityHidden(true)
      .allowsHitTesting(false)
  }

  private func draw(in context: inout GraphicsContext, size: CGSize) {
    let width = size.width
    let height = size.height
    guard width > 0, height > 0 else { return }
    let y = height * horizon

    context.fill(
      Path(CGRect(origin: .zero, size: size)),
      with: .linearGradient(
        Gradient(colors: [top, low]), startPoint: .zero, endPoint: .init(x: 0, y: height)))
    if showsSun {
      let center = CGPoint(x: width * 0.9, y: height * 0.16)
      let radius = min(height, width) * 0.1
      context.fill(circle(center, radius * 1.7), with: .color(Color(hex: 0xFFF3C4).opacity(night ? 0.18 : 0.55)))
      context.fill(circle(center, radius), with: .color(Color(hex: night ? 0xFFF3C4 : 0xFFDD6E)))
    }
    if showsClouds {
      cloud(&context, .init(x: width * 0.1, y: height * 0.2), scale(height, 420, 0.25), 0.95)
      cloud(&context, .init(x: width * 0.43, y: height * 0.13), scale(height, 520, 0.2), 0.8)
      cloud(&context, .init(x: width * 0.7, y: height * 0.27), scale(height, 480, 0.2), 0.85)
    }

    context.fill(
      hill(
        size, start: y + 15, control: .init(x: width * 0.16, y: y - height * 0.13),
        points: [
          .init(x: width * 0.36, y: y + 8), .init(x: width * 0.72, y: y - 4),
          .init(x: width, y: y - height * 0.05),
        ]),
      with: .color(tone(0xC3ECBE)))
    if showsTrees {
      let k = min(max(0.42, height / 720), 1.4)
      tree(&context, .init(x: width * 0.07, y: y + 12), k, 0x7BD08A, 0x57B56D)
      tree(&context, .init(x: width * 0.13, y: y + 4), k * 0.8, 0x49B5A0, 0x2F9684)
      tree(&context, .init(x: width * 0.8, y: y + 8), k * 0.85, 0x49B5A0, 0x2F9684)
      tree(&context, .init(x: width * 0.95, y: y + 12), k * 1.05, 0x7BD08A, 0x57B56D)
    }
    context.fill(
      hill(
        size, start: y + height * 0.1, control: .init(x: width * 0.25, y: y - height * 0.02),
        points: [
          .init(x: width * 0.52, y: y + height * 0.1), .init(x: width, y: y + height * 0.05),
        ]),
      with: .linearGradient(
        Gradient(colors: [tone(0xA6E3A0), tone(0x7CCF86)]),
        startPoint: .init(x: 0, y: y), endPoint: .init(x: 0, y: height)))
    context.fill(
      hill(
        size, start: y + height * 0.25, control: .init(x: width * 0.3, y: y + height * 0.13),
        points: [
          .init(x: width * 0.6, y: y + height * 0.24), .init(x: width, y: y + height * 0.2),
        ]),
      with: .linearGradient(
        Gradient(colors: [tone(0x8FDB8E), tone(0x5DBE78)]),
        startPoint: .init(x: 0, y: y + height * 0.13), endPoint: .init(x: 0, y: height)))
    if showsFlowers {
      let flowers: [(Double, Double, UInt32)] = [
        (0.06, 0.93, 0xFF8FA3), (0.14, 0.96, 0xFFFFFF), (0.31, 0.95, 0xFFB45E),
        (0.84, 0.96, 0xC4B0FF), (0.94, 0.93, 0xFF8FA3),
      ]
      for (x, position, color) in flowers {
        flower(&context, .init(x: width * x, y: height * position - 14), color)
      }
    }
  }

  private var night: Bool { colorScheme == .dark }

  /// De noche el paisaje conserva sus formas con colores más oscuros y azulados.
  private func tone(_ hex: UInt32) -> Color {
    guard night else { return Color(hex: hex) }
    return Color(
      red: Double((hex >> 16) & 0xFF) / 255 * 0.32, green: Double((hex >> 8) & 0xFF) / 255 * 0.42,
      blue: Double(hex & 0xFF) / 255 * 0.58)
  }

  private func scale(_ height: CGFloat, _ divisor: CGFloat, _ extra: CGFloat) -> CGFloat {
    min(height / divisor + extra, 1.6)
  }

  private func circle(_ center: CGPoint, _ radius: CGFloat) -> Path {
    Path(ellipseIn: CGRect(
      x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
  }

  private func hill(_ size: CGSize, start: CGFloat, control: CGPoint, points: [CGPoint]) -> Path {
    var path = Path()
    var current = CGPoint(x: 0, y: start)
    var control = control
    path.move(to: current)
    for point in points {
      path.addQuadCurve(to: point, control: control)
      current = point
      control = CGPoint(x: 2 * current.x - control.x, y: 2 * current.y - control.y)
    }
    path.addLine(to: .init(x: size.width, y: size.height))
    path.addLine(to: .init(x: 0, y: size.height))
    path.closeSubpath()
    return path
  }

  private func cloud(
    _ context: inout GraphicsContext, _ origin: CGPoint, _ scale: CGFloat, _ opacity: Double
  ) {
    var path = Path(ellipseIn: CGRect(x: -22, y: -22, width: 44, height: 44))
    path.addEllipse(in: CGRect(x: -1, y: -42, width: 58, height: 58))
    path.addEllipse(in: CGRect(x: 38, y: -27, width: 48, height: 48))
    path.addRoundedRect(
      in: CGRect(x: -20, y: -2, width: 104, height: 25), cornerSize: .init(width: 12, height: 12))
    let transform = CGAffineTransform(translationX: origin.x, y: origin.y)
      .scaledBy(x: scale, y: scale)
    context.fill(
      path.applying(transform), with: .color(.white.opacity(night ? opacity * 0.16 : opacity)),
      style: FillStyle(eoFill: false))
  }

  private func tree(
    _ context: inout GraphicsContext, _ origin: CGPoint, _ scale: CGFloat, _ light: UInt32,
    _ dark: UInt32
  ) {
    context.drawLayer { layer in
      layer.translateBy(x: origin.x, y: origin.y)
      layer.scaleBy(x: scale, y: scale)
      layer.fill(
        Path(ellipseIn: CGRect(x: -34, y: -4, width: 68, height: 14)),
        with: .color(.black.opacity(0.08)))
      layer.fill(
        Path(roundedRect: CGRect(x: -6, y: -42, width: 12, height: 44), cornerRadius: 5),
        with: .color(tone(0xB07A4B)))
      layer.fill(circle(.init(x: -19, y: -54), 24), with: .color(tone(dark)))
      layer.fill(circle(.init(x: 19, y: -54), 24), with: .color(tone(dark)))
      layer.fill(circle(.init(x: 0, y: -72), 31), with: .color(tone(light)))
      layer.fill(circle(.init(x: -9, y: -82), 10), with: .color(.white.opacity(night ? 0.08 : 0.22)))
    }
  }

  private func flower(_ context: inout GraphicsContext, _ origin: CGPoint, _ color: UInt32) {
    var stem = Path()
    stem.move(to: .init(x: origin.x, y: origin.y + 6))
    stem.addLine(to: .init(x: origin.x, y: origin.y + 22))
    context.stroke(stem, with: .color(tone(0x3FA866)), lineWidth: 3)
    for (dx, dy) in [(0, -6), (6, -1), (4, 6), (-4, 6), (-6, -1)] {
      let center = CGPoint(x: origin.x + CGFloat(dx), y: origin.y + CGFloat(dy))
      context.fill(circle(center, 5), with: .color(tone(color)))
    }
    context.fill(circle(origin, 4), with: .color(tone(0xFFD85A)))
  }
}

/// Moneda dorada con una estrella.
struct DreamCoin: View {
  var body: some View {
    Canvas { context, size in
      DreamCoin.draw(
        in: &context, center: .init(x: size.width / 2, y: size.height / 2),
        radius: min(size.width, size.height) / 2 * 0.9)
    }
    .accessibilityHidden(true)
  }

  static func draw(in context: inout GraphicsContext, center: CGPoint, radius: CGFloat) {
    func disc(_ radius: CGFloat, _ offset: CGFloat = 0) -> Path {
      Path(ellipseIn: CGRect(
        x: center.x - radius, y: center.y - radius + offset, width: radius * 2, height: radius * 2))
    }
    context.fill(disc(radius, radius * 0.15), with: .color(Color(hex: 0xD98A00)))
    context.fill(disc(radius), with: .color(Color(hex: 0xFFC72E)))
    context.fill(disc(radius * 0.75), with: .color(Color(hex: 0xFFDB6B)))
    var star = Path()
    for index in 0..<10 {
      let length = radius * (index.isMultiple(of: 2) ? 0.48 : 0.2)
      let angle = Double(index) * .pi / 5 - .pi / 2
      let point = CGPoint(
        x: center.x + length * cos(angle), y: center.y + length * sin(angle))
      if index == 0 { star.move(to: point) } else { star.addLine(to: point) }
    }
    star.closeSubpath()
    context.fill(star, with: .color(Color(hex: 0xE99A00)))
  }
}

/// Arbusto que apoya los bustos de los personajes en el paisaje.
struct DreamBush: View {
  @Environment(\.colorScheme) private var colorScheme

  var body: some View {
    Canvas { context, size in
      let scale = size.width / 300
      context.scaleBy(x: scale, y: scale)
      func fill(_ circles: [(CGFloat, CGFloat, CGFloat)], _ rect: CGRect, _ color: UInt32) {
        for (x, y, radius) in circles {
          let bounds = CGRect(
            x: x - radius, y: y - radius, width: radius * 2, height: radius * 2)
          context.fill(Path(ellipseIn: bounds), with: .color(Color(hex: color)))
        }
        context.fill(
          Path(roundedRect: rect, cornerRadius: rect.height / 2), with: .color(Color(hex: color)))
      }
      fill(
        [(45, 58, 32), (255, 58, 32), (100, 48, 38), (200, 48, 38), (150, 44, 42)],
        CGRect(x: 14, y: 54, width: 272, height: 36), 0x3FA866)
      fill(
        [(70, 66, 26), (125, 60, 30), (182, 62, 30), (235, 67, 25)],
        CGRect(x: 24, y: 64, width: 252, height: 26), 0x58C07A)
      for (x, y, color) in [(92.0, 58.0, 0xFFD0DA), (160, 50, 0xFFFFFF), (222, 64, 0xFFE08A)] {
        context.fill(
          Path(ellipseIn: CGRect(x: x - 6, y: y - 6, width: 12, height: 12)),
          with: .color(Color(hex: UInt32(color))))
      }
    }
    .colorMultiply(colorScheme == .dark ? Color(hex: 0x7F9AA8) : .white)
    .aspectRatio(300 / 92, contentMode: .fit)
    .accessibilityHidden(true)
  }
}
