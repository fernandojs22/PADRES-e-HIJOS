import AVKit
import SwiftUI

/// Celebración nativa con el audio separado del video proporcionado.
struct GoalCelebrationView: View {
  @Environment(\.dismiss) private var dismiss
  var goal: SavingsGoal?
  var avatar = BankAvatar.asset("Xavier")
  var balance: Int?
  @State private var startedAt = Date.now
  @State private var player: AVPlayer?

  var body: some View {
    GeometryReader { geometry in
      let wide = geometry.size.width > 600
      ZStack {
        // Solo el confeti se dibuja en cada cuadro; el paisaje queda fijo.
        DreamLandscape(
          horizon: 0.6, top: Color(light: 0x9ED2FF, dark: 0x1C2A63), low: Color(light: 0xFFF2CF, dark: 0x4A4482), showsFlowers: wide)
          .ignoresSafeArea()
        artwork(in: geometry.size, wide: wide)
        TimelineView(.periodic(from: .now, by: 1.0 / 24.0)) { timeline in
          CelebrationConfetti(elapsed: max(0, timeline.date.timeIntervalSince(startedAt)))
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        VStack(spacing: 0) {
          OutlinedTitle(
            lines: AppLanguage.text("¡Meta\ncompletada!").split(separator: "\n").map {
              .init(text: String($0), color: Color(hex: 0xFFD54A))
            },
            outline: Color(hex: 0x6D3FC4), size: wide ? 78 : min(geometry.size.width * 0.15, 62))
            .padding(.horizontal, 16)
            .padding(.top, geometry.size.height * (wide ? 0.05 : 0.03))
          Spacer(minLength: 0)
          summary.frame(maxWidth: wide ? 500 : .infinity)
            .padding(.horizontal, 18)
            .padding(.bottom, wide ? 30 : 12)
        }
      }
    }
    .foregroundStyle(Palette.ink)
    .accessibilityElement(children: .contain)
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

  private func artwork(in size: CGSize, wide: Bool) -> some View {
    let chest = wide ? min(size.height * 0.42, 380) : min(size.width * 0.72, size.height * 0.36)
    let character = wide ? 230 : min(size.width * 0.42, 178)
    let mascot = wide ? 330 : min(size.width * 0.56, 236)
    return ZStack {
      DreamChest(width: chest)
        .background {
          Circle()
            .fill(RadialGradient(
              colors: [Color(hex: 0xFFE98A).opacity(0.95), Color(hex: 0xFFE98A).opacity(0)],
              center: .center, startRadius: chest * 0.2, endRadius: chest * 0.8))
            .frame(width: chest * 1.6, height: chest * 1.6)
        }
        .position(x: size.width / 2, y: size.height * (wide ? 0.58 : 0.44))
      DreamCharacter(avatar: avatar, size: character)
        .position(x: size.width * (wide ? 0.2 : 0.24), y: size.height * (wide ? 0.66 : 0.665))
      if wide {
        DreamBush().frame(width: 250)
          .position(x: size.width * 0.18, y: size.height * 0.79)
      }
      DreamMascot(width: mascot)
        .position(x: size.width * (wide ? 0.8 : 0.74), y: size.height * (wide ? 0.68 : 0.665))
    }
    .accessibilityHidden(true)
  }

  private var summary: some View {
    VStack(spacing: 12) {
      if let goal {
        VStack(spacing: 4) {
          Text(verbatim: goal.name).dreamFont(21, .heavy, relativeTo: .title3)
            .lineLimit(2).multilineTextAlignment(.center)
          Group {
            let spent = MovementWorkspace.amount(goal.target, currency: goal.currency)
            if let balance {
              Text("Gastaste \(spent) · Te quedan \(MovementWorkspace.amount(balance, currency: goal.currency))")
            } else {
              Text("Gastaste \(spent)")
            }
          }
          .dreamFont(16, .bold, relativeTo: .subheadline).foregroundStyle(Palette.muted)
          .multilineTextAlignment(.center)
        }
        .accessibilityElement(children: .combine)
      }
      Button { dismiss() } label: {
        DreamButtonLabel("¡Sigue ahorrando!", tone: .blue)
      }
      .buttonStyle(DreamPressStyle())
    }
    .padding(20)
    .background {
      RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Palette.surface)
        .shadow(color: Palette.shadow.opacity(0.14), radius: 12, y: 8)
    }
  }
}

private struct CelebrationConfetti: View {
  let elapsed: TimeInterval
  private let colors: [Color] = [
    Color(hex: 0xFFC629), Color(hex: 0xFF8FA3), Color(hex: 0x4BD48D), Color(hex: 0x4FA0FF),
    Color(hex: 0xA78BFA),
  ]

  var body: some View {
    Canvas { context, size in
      for index in 0..<42 {
        let seed = Double((index * 37) % 101) / 101
        let horizontal = (Double(index * 53 % 101) / 101) * size.width
        let vertical = (seed * (size.height + 40) + elapsed * (30 + 35 * seed))
          .truncatingRemainder(dividingBy: size.height + 40) - 20
        let sway = 12 * sin(elapsed * 1.5 + Double(index))
        let rect = CGRect(x: horizontal + sway, y: vertical, width: 7 + seed * 5, height: 11)
        context.fill(Path(roundedRect: rect, cornerRadius: 2.5), with: .color(colors[index % colors.count]))
      }
    }
  }
}
