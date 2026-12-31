import SwiftUI

/// Camino hacia la meta: el personaje se detiene en el progreso real.
struct GoalTrail<Overlay: View>: View {
  let goal: SavingsGoal
  let avatar: BankAvatar
  let height: CGFloat
  var horizon = 0.38
  var showsTrees = false
  @ViewBuilder let overlay: () -> Overlay

  var body: some View {
    GeometryReader { geometry in
      // En iPhone los importes van en una franja propia, debajo del camino.
      let label = min(max(height * 0.075, 14), 19)
      let narrow = geometry.size.width < 500
      let strip = narrow ? label * 2.6 : 0
      let size = CGSize(width: geometry.size.width, height: height - strip)
      let points = TrailPath.points(in: size)
      let artwork = height * 0.33
      let position = TrailPath.characterPosition(
        at: goal.progress, points: points, clearance: artwork * 0.92)
      ZStack(alignment: .topLeading) {
        DreamLandscape(horizon: horizon, showsSun: false, showsTrees: showsTrees)
        Canvas { context, _ in drawTrail(in: &context, points: points) }
        DreamPicture(symbol: goal.displaySymbol, size: artwork * 1.05)
          .position(x: points[4].x, y: points[4].y - artwork * 0.52)
        DreamCharacter(avatar: avatar, size: artwork * 1.05)
          .position(x: position.x, y: position.y - artwork * 0.48)
        if narrow {
          HStack {
            amountLabel(goal.available, size: label, color: Palette.green)
            Spacer(minLength: 8)
            amountLabel(goal.target, size: label, color: Palette.ink)
          }
          .padding(.horizontal, 10)
          .frame(width: size.width, height: strip)
          .offset(y: size.height - 4)
        } else {
          amountLabel(goal.available, size: label, color: Palette.green)
            .position(labelPosition(position, size: size))
            .opacity(labelsOverlap(position.x, points[4].x) ? 0 : 1)
          amountLabel(goal.target, size: label, color: Palette.ink)
            .position(labelPosition(points[4], size: size))
        }
        overlay()
      }
      .frame(width: size.width, height: height, alignment: .topLeading)
    }
    .frame(height: height)
    .clipShape(RoundedRectangle(cornerRadius: height > 300 ? 32 : 22, style: .continuous))
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text("Progreso de \(goal.name)"))
    .accessibilityValue(
      Text("\(MovementWorkspace.amount(goal.available, currency: goal.currency)) de \(MovementWorkspace.amount(goal.target, currency: goal.currency))"))
  }

  private func labelsOverlap(_ first: CGFloat, _ second: CGFloat) -> Bool {
    abs(first - second) < 70
  }

  private func labelPosition(_ point: CGPoint, size: CGSize) -> CGPoint {
    CGPoint(
      x: min(max(point.x, 46), size.width - 46), y: min(point.y + height * 0.135, height - 18))
  }

  private func amountLabel(_ value: Int, size: CGFloat, color: Color) -> some View {
    Text(verbatim: MovementWorkspace.amount(value, currency: goal.currency))
      .font(.system(size: size, weight: .bold, design: .rounded))
      .foregroundStyle(color)
      .padding(.horizontal, size * 0.7)
      .padding(.vertical, size * 0.4)
      .background(Palette.surface, in: Capsule())
      .fixedSize()
  }

  private func drawTrail(in context: inout GraphicsContext, points: [CGPoint]) {
    let path = TrailPath.path(through: points)
    func stroke(_ path: Path, _ color: UInt32, _ width: CGFloat) {
      context.stroke(
        path, with: .color(Color(hex: color)),
        style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }
    stroke(path.offsetBy(dx: 0, dy: height * 0.02), 0xD9A866, height * 0.088)
    stroke(path, 0xFFE7BD, height * 0.08)
    let progress = goal.progress
    if progress > 0 {
      stroke(TrailPath.path(through: points, until: progress), 0x22B06B, height * 0.034)
    }
    for (index, point) in points.enumerated() {
      if Double(index) * 0.25 <= progress {
        DreamCoin.draw(in: &context, center: point, radius: height * 0.035)
      } else {
        let radius = height * 0.03
        let circle = Path(ellipseIn: CGRect(
          x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2))
        context.fill(circle, with: .color(.white))
        context.stroke(circle, with: .color(Color(hex: 0xD9A866)), lineWidth: 3)
      }
    }
  }
}

extension GoalTrail where Overlay == EmptyView {
  init(goal: SavingsGoal, avatar: BankAvatar, height: CGFloat) {
    self.init(goal: goal, avatar: avatar, height: height) { EmptyView() }
  }
}

/// Geometría del camino, separada para poder comprobarla en las pruebas.
enum TrailPath {
  static func points(in size: CGSize) -> [CGPoint] {
    let y = size.height * 0.7
    return [
      CGPoint(x: size.width * 0.09, y: y),
      CGPoint(x: size.width * 0.3, y: y - size.height * 0.13),
      CGPoint(x: size.width * 0.5, y: y + size.height * 0.06),
      CGPoint(x: size.width * 0.7, y: y - size.height * 0.1),
      CGPoint(x: size.width * 0.87, y: y - size.height * 0.02),
    ]
  }

  static func position(at progress: Double, points: [CGPoint]) -> CGPoint {
    let value = min(max(progress, 0), 1) * Double(points.count - 1)
    let index = min(Int(value), points.count - 2)
    return curve(points[index], points[index + 1], value - Double(index))
  }

  /// Detiene al personaje justo antes del dibujo para que ambos se vean al llegar.
  static func characterPosition(
    at progress: Double, points: [CGPoint], clearance: CGFloat
  ) -> CGPoint {
    let limit = points[points.count - 1].x - clearance
    let current = position(at: progress, points: points)
    guard current.x > limit else { return current }
    let steps = 96
    for step in stride(from: steps, through: 0, by: -1) {
      let candidate = position(at: Double(step) / Double(steps), points: points)
      if candidate.x <= limit { return candidate }
    }
    return points[0]
  }

  static func path(through points: [CGPoint], until progress: Double = 1) -> Path {
    var path = Path()
    path.move(to: points[0])
    let steps = 96
    let last = Int((min(max(progress, 0), 1) * Double(steps)).rounded())
    guard last > 0 else { return path }
    for step in 1...last {
      path.addLine(to: position(at: Double(step) / Double(steps), points: points))
    }
    return path
  }

  private static func curve(_ start: CGPoint, _ end: CGPoint, _ t: Double) -> CGPoint {
    let middle = (start.x + end.x) / 2
    let u = 1 - t
    let a = u * u * u
    let b = 3 * u * u * t
    let c = 3 * u * t * t
    let d = t * t * t
    return CGPoint(
      x: a * start.x + b * middle + c * middle + d * end.x,
      y: a * start.y + b * start.y + c * end.y + d * end.y)
  }
}
