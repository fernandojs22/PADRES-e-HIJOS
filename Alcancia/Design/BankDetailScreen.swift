import SwiftUI

/// Composición del detalle de una alcancía, común a las reales y a las de ejemplo.
struct BankDetailScreen<
  Banner: View, Actions: View, Extras: View, Goals: View, History: View, Footer: View
>: View {
  @Environment(\.dreamLayout) private var layout
  let bank: BankPresentation
  var editPhoto: (() -> Void)?
  let entries: [MovementWorkspace.Entry]
  let readOnly: Bool
  @ViewBuilder let banner: () -> Banner
  @ViewBuilder let actions: () -> Actions
  @ViewBuilder let extras: () -> Extras
  @ViewBuilder let goals: () -> Goals
  @ViewBuilder let history: () -> History
  @ViewBuilder let footer: () -> Footer

  var body: some View {
    DreamScreen(title: Text(verbatim: bank.name), leading: .back) {
      banner()
      if layout == .tabletLandscape {
        HStack(alignment: .top, spacing: 20) {
          VStack(spacing: 16) {
            hero
            actions()
            extras()
            goals()
            footer()
          }
          VStack(alignment: .leading, spacing: 6) {
            DreamSectionTitle("Movimientos")
            MovementListCard(
              entries: Array(entries.prefix(7)), showsBank: false, readOnly: readOnly)
            historyLink.padding(.top, 8)
          }
          .dreamCard(padding: 20, radius: 28)
          .frame(width: 360)
        }
      } else {
        hero
        actions()
        extras()
        goals()
        DreamSectionTitle("Movimientos")
        MovementListCard(entries: Array(entries.prefix(3)), showsBank: false, readOnly: readOnly)
          .padding(.horizontal, 15)
          .padding(.vertical, 4)
          .dreamCard(padding: 0)
        historyLink
        footer()
      }
    }
  }

  private var historyLink: some View {
    NavigationLink(destination: history) {
      DreamButtonLabel(
        "Ver historial completo", systemImage: "clock.arrow.circlepath", tone: .lilac)
    }
    .buttonStyle(DreamPressStyle())
  }

  private var hero: some View {
    let tablet = layout.isTablet
    return ZStack(alignment: .topLeading) {
      DreamLandscape(horizon: 0.6)
      HStack(alignment: .bottom, spacing: tablet ? -16 : -12) {
        Spacer(minLength: 0)
        if !bank.shared {
          DreamCharacter(avatar: bank.avatar, size: tablet ? 170 : 120).offset(y: 10)
        }
        DreamMascot(width: tablet ? 270 : 196)
      }
      .offset(x: tablet ? 8 : 20, y: 4)
      .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
      DreamBubble(padding: tablet ? 18 : 13) {
        VStack(alignment: .leading, spacing: 4) {
          Text("Disponible").dreamFont(14.5, .bold, relativeTo: .subheadline)
            .foregroundStyle(Palette.muted)
          Text(verbatim: bank.balance).dreamFont(tablet ? 52 : 40, .heavy, relativeTo: .largeTitle)
            .foregroundStyle(Palette.green)
            .lineLimit(1).minimumScaleFactor(0.4)
          bank.shared ? DreamTag.shared : DreamTag.personal
        }
      }
      .accessibilityElement(children: .combine)
      .padding(tablet ? 22 : 14)
      if bank.shared { sharedAvatar.padding(14) }
    }
    .frame(height: tablet ? 300 : 210)
    .clipShape(RoundedRectangle(cornerRadius: tablet ? 32 : 26, style: .continuous))
  }

  private var sharedAvatar: some View {
    let avatar = DreamAvatar(avatar: bank.avatar, size: layout.isTablet ? 92 : 68)
    return Group {
      if let editPhoto {
        Button(action: editPhoto) {
          avatar.overlay(alignment: .bottomTrailing) { AvatarCameraBadge() }
        }
        .buttonStyle(DreamPressStyle())
        .accessibilityLabel("Cambiar foto de la alcancía")
      } else {
        avatar
      }
    }
    .frame(maxWidth: .infinity, alignment: .trailing)
  }
}
