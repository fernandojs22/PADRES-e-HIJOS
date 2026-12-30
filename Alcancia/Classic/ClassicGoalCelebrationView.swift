// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import AVKit
import SwiftUI

/// Celebración nativa con el audio separado del video proporcionado.
struct ClassicGoalCelebrationView: View {
  @Environment(\.dismiss) private var dismiss
  @State private var startedAt = Date.now
  @State private var player: AVPlayer?

  var body: some View {
    TimelineView(.periodic(from: .now, by: 1.0 / 24.0)) { timeline in
      let elapsed = max(0, timeline.date.timeIntervalSince(startedAt))
      GeometryReader { geometry in
        ZStack {
          Color(red: 1, green: 0.97, blue: 0.89).ignoresSafeArea()
          ClassicCelebrationConfetti(elapsed: elapsed)
            .ignoresSafeArea()
            .accessibilityHidden(true)
          VStack {
            ClassicCelebrationBunting().frame(height: 68)
            Spacer()
          }
          .ignoresSafeArea()
          .accessibilityHidden(true)

          VStack(spacing: 12) {
            Spacer(minLength: 20)
            Text("¡META\nCOMPLETADA!")
              .font(.system(size: min(geometry.size.width * 0.105, 43), weight: .heavy, design: .rounded))
              .multilineTextAlignment(.center)
              .foregroundStyle(Color(red: 1, green: 0.79, blue: 0.19))
              .shadow(color: .brown.opacity(0.9), radius: 1, y: 3)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 13)
              .background(
                LinearGradient(colors: [.orange, .purple], startPoint: .leading, endPoint: .trailing),
                in: RoundedRectangle(cornerRadius: 20))
              .padding(.horizontal, 25)

            Text("¡Sigue ahorrando!")
              .font(.system(size: min(geometry.size.width * 0.06, 25), weight: .heavy, design: .rounded))
              .foregroundStyle(Color(red: 0.48, green: 0.25, blue: 0.09))

            ZStack {
              Circle()
                .fill(Color.yellow.opacity(0.22))
                .blur(radius: 20)
                .scaleEffect(0.9 + 0.08 * sin(elapsed * 2))
              Image("WelcomeChestTransparent")
                .resizable()
                .scaledToFit()
                .accessibilityHidden(true)
              Image(systemName: "star.circle.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.yellow, .orange)
                .frame(width: min(geometry.size.width * 0.18, 76))
                .shadow(color: .yellow.opacity(0.8), radius: 12)
                .offset(y: -min(geometry.size.width * 0.13, 55) + 10 * sin(elapsed * 2))
                .rotation3DEffect(.degrees(elapsed * 90), axis: (x: 0, y: 1, z: 0))
                .accessibilityHidden(true)
            }
            .frame(width: min(geometry.size.width * 0.82, 400),
                   height: min(geometry.size.width * 0.82, 400))

            HStack {
              Text("🎉")
              Spacer()
              Text("🎉").scaleEffect(x: -1, y: 1)
            }
            .font(.system(size: min(geometry.size.width * 0.17, 70)))
            .padding(.horizontal, 20)
            .accessibilityHidden(true)
            Spacer(minLength: 20)
          }
        }
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Celebración de meta completada")
    .accessibilityAction(.escape) { dismiss() }
    .task {
      startedAt = .now
      if let url = Bundle.main.url(forResource: "celebracion-meta", withExtension: "m4a") {
        let audioPlayer = AVPlayer(url: url)
        player = audioPlayer
        audioPlayer.play()
      }
      try? await Task.sleep(for: .seconds(12))
      if !Task.isCancelled { dismiss() }
    }
    .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { notification in
      guard let item = notification.object as? AVPlayerItem,
        item === player?.currentItem else { return }
      dismiss()
    }
    .onDisappear { player?.pause() }
  }
}

private struct ClassicCelebrationBunting: View {
  private let colors: [Color] = [.teal, .orange, .pink, .blue, .yellow]

  var body: some View {
    Canvas { context, size in
      guard size.width > 0 else { return }
      var cord = Path()
      cord.move(to: .init(x: 0, y: 10))
      cord.addQuadCurve(to: .init(x: size.width / 2, y: 10),
                        control: .init(x: size.width / 4, y: 55))
      cord.addQuadCurve(to: .init(x: size.width, y: 10),
                        control: .init(x: size.width * 0.75, y: 55))
      context.stroke(cord, with: .color(.brown.opacity(0.45)), lineWidth: 2)
      for index in 0..<12 {
        let x = (CGFloat(index) + 0.5) * size.width / 12
        let arc = sin((x / size.width * 2 * .pi))
        let y = 10 + abs(arc) * 22
        var flag = Path()
        flag.move(to: .init(x: x - 10, y: y))
        flag.addLine(to: .init(x: x + 10, y: y))
        flag.addLine(to: .init(x: x, y: y + 23))
        flag.closeSubpath()
        context.fill(flag, with: .color(colors[index % colors.count]))
      }
    }
  }
}

private struct ClassicCelebrationConfetti: View {
  let elapsed: TimeInterval
  private let colors: [Color] = [.yellow, .orange, .pink, .teal, .blue, .purple]

  var body: some View {
    Canvas { context, size in
      for index in 0..<42 {
        let seed = Double((index * 37) % 101) / 101
        let horizontal = (Double(index * 53 % 101) / 101) * size.width
        let vertical = (seed * (size.height + 40) + elapsed * (30 + 35 * seed))
          .truncatingRemainder(dividingBy: size.height + 40) - 20
        let sway = 12 * sin(elapsed * 1.5 + Double(index))
        let rect = CGRect(x: horizontal + sway, y: vertical, width: 6 + seed * 5, height: 9)
        context.fill(Path(roundedRect: rect, cornerRadius: 2), with: .color(colors[index % colors.count]))
      }
    }
  }
}
