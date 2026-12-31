import SwiftUI
import UIKit

enum HomeDestination: Hashable {
  case home
  case piggyBanks
  case goals
  case profile

  var title: LocalizedStringKey {
    switch self {
    case .home: "Inicio"
    case .piggyBanks: "Alcancías"
    case .goals: "Metas"
    case .profile: "Mi perfil"
    }
  }

  var systemImage: String {
    switch self {
    case .home: "house.fill"
    case .piggyBanks: "star.fill"
    case .goals: "target"
    case .profile: "person.fill"
    }
  }

  var color: DreamTileColor {
    switch self {
    case .home: .blue
    case .piggyBanks: .sun
    case .goals: .coral
    case .profile: .lilac
    }
  }
}

/// Barra flotante de iPhone y de iPad en vertical.
struct HomeTabBar: View {
  static let height: CGFloat = 84

  let destinations: [HomeDestination]
  let selection: HomeDestination
  let avatar: BankAvatar
  let tablet: Bool
  let open: (HomeDestination) -> Void

  var body: some View {
    HStack(spacing: tablet ? 8 : 4) {
      ForEach(destinations, id: \.self) { destination in
        Button { open(destination) } label: {
          if tablet {
            HStack(spacing: 11) {
              icon(destination, size: 42)
              title(destination, size: 17)
            }
            .padding(.leading, 10)
            .padding(.trailing, 20)
            .frame(height: 60)
            .background { selectionShape(destination, radius: 30) }
          } else {
            VStack(spacing: 4) {
              icon(destination, size: 34)
              title(destination, size: 13)
            }
            .frame(width: 96, height: 60)
            .background { selectionShape(destination, radius: 26) }
          }
        }
        .buttonStyle(DreamPressStyle())
        .accessibilityLabel(destination.title)
        .accessibilityAddTraits(selection == destination ? [.isSelected, .isTabBar] : .isTabBar)
      }
    }
    .padding(tablet ? 8 : 5)
    .background {
      Capsule().fill(Palette.surface).shadow(color: Palette.shadow.opacity(0.16), radius: 14, y: 7)
        .overlay { Capsule().strokeBorder(Palette.raisedEdge, lineWidth: 2) }
    }
    .accessibilityElement(children: .contain)
    // La barra conserva su tamaño; VoiceOver y el visor de iOS leen cada opción.
    .dynamicTypeSize(...DynamicTypeSize.xLarge)
    .accessibilityShowsLargeContentViewer()
  }

  @ViewBuilder
  private func icon(_ destination: HomeDestination, size: CGFloat) -> some View {
    if destination == .profile {
      DreamAvatar(avatar: avatar, size: size + 4, background: BankTint.sky.circle, border: 3)
    } else {
      DreamTile(systemImage: destination.systemImage, color: destination.color, size: size)
    }
  }

  private func title(_ destination: HomeDestination, size: CGFloat) -> some View {
    Text(destination.title).dreamFont(size, .bold, relativeTo: .caption)
      .foregroundStyle(Palette.ink).lineLimit(1)
  }

  @ViewBuilder
  private func selectionShape(_ destination: HomeDestination, radius: CGFloat) -> some View {
    if selection == destination {
      RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Palette.sky)
    }
  }
}

/// Panel lateral de iPad en horizontal.
struct HomeSidebar: View {
  static let width: CGFloat = 236

  let role: AppRole
  let destinations: [HomeDestination]
  let selection: HomeDestination
  let avatar: BankAvatar
  let profileDetail: String
  let open: (HomeDestination) -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack(spacing: 8) {
        DreamChest(width: 60)
        Text(verbatim: "Cofre de\nSueños").dreamFont(21, .heavy, relativeTo: .title3)
      }
      .padding(.bottom, 14)
      .accessibilityElement(children: .combine)
      ForEach(destinations.filter { $0 != .profile }, id: \.self) { destination in
        Button { open(destination) } label: {
          HStack(spacing: 12) {
            DreamTile(systemImage: destination.systemImage, color: destination.color, size: 40)
            Text(destination.title).dreamFont(18, .bold)
          }
          .padding(.horizontal, 12)
          .frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
          .background {
            if selection == destination {
              panel(radius: 22, color: Color(light: 0xFFFFFF, dark: 0x2B4C7E))
                .overlay {
                  RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .strokeBorder(Color(light: 0xFFFFFF, dark: 0x8FC1FF), lineWidth: 2)
                }
            }
          }
          .contentShape(Rectangle())
        }
        .buttonStyle(DreamPressStyle())
        .accessibilityAddTraits(selection == destination ? .isSelected : [])
      }
      Spacer(minLength: 20)
      Button { open(.profile) } label: {
        HStack(spacing: 10) {
          DreamAvatar(avatar: avatar, size: 54, background: BankTint.sky.circle)
          VStack(alignment: .leading, spacing: 1) {
            Text("Mi perfil").dreamFont(17, .bold)
            Text(verbatim: profileDetail).dreamFont(14, .medium, relativeTo: .caption)
              .foregroundStyle(Palette.muted).lineLimit(1)
          }
          Spacer(minLength: 0)
        }
        .padding(10)
        .background { panel(radius: 26) }
        .overlay {
          if selection == .profile {
            RoundedRectangle(cornerRadius: 26, style: .continuous)
              .stroke(Palette.blue, lineWidth: 4)
          }
        }
      }
      .buttonStyle(DreamPressStyle())
      .accessibilityAddTraits(selection == .profile ? .isSelected : [])
    }
    .foregroundStyle(Palette.ink)
    .padding(.horizontal, 16)
    .padding(.vertical, 20)
    .frame(width: Self.width)
    .frame(maxHeight: .infinity, alignment: .topLeading)
    .background {
      DreamLandscape(
        horizon: 0.8, top: role == .administrator ? Color(light: 0xE6E9FF, dark: 0x221C47) : Color(light: 0xA9D8FF, dark: 0x1C2A63),
        low: role == .administrator ? Color(light: 0xD3E6FF, dark: 0x2A2A5C) : Color(light: 0xE3F5FF, dark: 0x46589C),
        showsSun: false, showsTrees: false, showsClouds: false)
        .ignoresSafeArea()
    }
  }

  private func panel(radius: CGFloat, color: Color = Palette.surface) -> some View {
    RoundedRectangle(cornerRadius: radius, style: .continuous).fill(color)
      .shadow(color: Palette.shadow.opacity(0.11), radius: 8, y: 5)
  }
}

/// Reserva el espacio de la barra flotante en todas las pantallas de una pila.
///
/// Un margen de SwiftUI alrededor de `NavigationStack` no llega a las pantallas
/// que se abren después. El controlador de navegación sí se lo entrega a todas.
struct NavigationBottomInset: UIViewControllerRepresentable {
  let height: CGFloat

  func makeUIViewController(context: Context) -> Controller { Controller() }

  func updateUIViewController(_ controller: Controller, context: Context) {
    controller.height = height
    controller.apply()
  }

  final class Controller: UIViewController {
    var height: CGFloat = 0

    override func viewWillAppear(_ animated: Bool) {
      super.viewWillAppear(animated)
      apply()
    }

    override func didMove(toParent parent: UIViewController?) {
      super.didMove(toParent: parent)
      apply()
    }

    func apply() {
      guard let navigationController,
        navigationController.additionalSafeAreaInsets.bottom != height
      else { return }
      navigationController.additionalSafeAreaInsets.bottom = height
    }
  }
}
