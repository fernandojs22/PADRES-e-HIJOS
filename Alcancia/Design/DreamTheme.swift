import SwiftUI
import UIKit

extension Color {
  /// Crea un color a partir de su valor hexadecimal, por ejemplo `0x1769E0`.
  init(hex: UInt32) {
    self.init(
      red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }

  /// Color que cambia con la apariencia del sistema.
  init(light: UInt32, dark: UInt32) {
    self.init(uiColor: UIColor { traits in
      UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
    })
  }
}

enum Palette {
  /// Fondo de tarjetas, hojas y botones claros.
  static let surface = Color(light: 0xFFFFFF, dark: 0x241E45)
  /// Rellenos que llevan texto blanco en las dos apariencias.
  static let inkFill = Color(light: 0x21194F, dark: 0x5A4BC2)
  static let blueFill = Color(hex: 0x1769E0)
  /// Borde de piezas flotantes: solo se distingue en la apariencia oscura.
  static let raisedEdge = Color(light: 0xFFFFFF, dark: 0x5A5188)
  static let shadow = Color(light: 0x21194F, dark: 0x000000)
  static let ink = Color(light: 0x21194F, dark: 0xF4F0FF)
  static let muted = Color(light: 0x635C85, dark: 0xBDB5DA)
  static let cardMuted = Color(light: 0x4C4570, dark: 0xCFC8E8)
  static let blue = Color(light: 0x1769E0, dark: 0x8FC1FF)
  static let sky = Color(light: 0xDDEFFF, dark: 0x1F3B69)
  static let mint = Color(light: 0xC9F5DE, dark: 0x1A4E3A)
  static let green = Color(light: 0x08703D, dark: 0x74E5A9)
  static let success = Color(hex: 0x12804D)
  static let coral = Color(hex: 0xD8403F)
  static let red = Color(light: 0xB82F31, dark: 0xFF9F9A)
  static let rose = Color(light: 0xFFE3E0, dark: 0x5B2E3A)
  static let sun = Color(light: 0xFFE9A8, dark: 0x5C4716)
  static let butter = Color(light: 0xFFF3CF, dark: 0x46391B)
  static let lilac = Color(light: 0xECE6FF, dark: 0x3A306A)
  static let background = Color(light: 0xFDF8F2, dark: 0x15112B)
  static let line = Color(light: 0xE9E4F2, dark: 0x5A5188)
  static let field = Color(light: 0xFBFAFF, dark: 0x1C1738)
}

/// Distribución de las pantallas según el espacio disponible.
enum DreamLayout {
  case phone
  case tabletPortrait
  case tabletLandscape

  var isTablet: Bool { self != .phone }
}

private struct DreamLayoutKey: EnvironmentKey {
  static let defaultValue = DreamLayout.phone
}

extension EnvironmentValues {
  var dreamLayout: DreamLayout {
    get { self[DreamLayoutKey.self] }
    set { self[DreamLayoutKey.self] = newValue }
  }
}

private struct DreamFont: ViewModifier {
  @ScaledMetric private var size: CGFloat
  private let weight: Font.Weight

  init(size: CGFloat, weight: Font.Weight, relativeTo style: Font.TextStyle) {
    _size = ScaledMetric(wrappedValue: size, relativeTo: style)
    self.weight = weight
  }

  func body(content: Content) -> some View {
    content.font(.system(size: size, weight: weight, design: .rounded))
  }
}

extension View {
  /// Letra redondeada que crece con el tamaño de texto elegido en el dispositivo.
  func dreamFont(
    _ size: CGFloat, _ weight: Font.Weight = .medium, relativeTo style: Font.TextStyle = .body
  ) -> some View {
    modifier(DreamFont(size: size, weight: weight, relativeTo: style))
  }

  /// Tarjeta blanca o de color con el borde inferior suave de las propuestas.
  func dreamCard(
    _ color: Color = Palette.surface, padding: CGFloat = 16, radius: CGFloat = 24
  ) -> some View {
    self.padding(padding)
      .frame(maxWidth: .infinity, alignment: .leading)
      .background {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
          .fill(color)
          .shadow(color: Palette.shadow.opacity(0.06), radius: 0, y: 5)
          .shadow(color: Palette.shadow.opacity(0.06), radius: 12, y: 9)
      }
  }

  func cardStyle() -> some View { dreamCard() }

  /// Fondo de botón con un borde inferior más oscuro, como una pieza de juguete.
  func dreamButtonBackground(_ color: Color, radius: CGFloat = 21, shade: Double = 0.17)
    -> some View
  {
    background {
      RoundedRectangle(cornerRadius: radius, style: .continuous)
        .fill(color)
        .overlay(alignment: .bottom) {
          Color.black.opacity(shade)
            .mask {
              RoundedRectangle(cornerRadius: radius, style: .continuous)
                .overlay {
                  RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .offset(y: -5)
                    .blendMode(.destinationOut)
                }
                .compositingGroup()
            }
        }
        .accessibilityHidden(true)
    }
  }
}

enum DreamButtonTone {
  case ink
  case blue
  case coral
  case success
  case soft
  case lilac
  case white
  case destructive

  var fill: Color {
    switch self {
    case .ink: Palette.inkFill
    case .blue: Palette.blueFill
    case .coral: Palette.coral
    case .success: Palette.success
    case .soft: Palette.sky
    case .lilac: Palette.lilac
    case .white, .destructive: Palette.surface
    }
  }

  var label: Color {
    switch self {
    case .ink, .blue, .coral, .success: .white
    case .soft, .lilac, .white: Palette.ink
    case .destructive: Palette.red
    }
  }

  var shade: Double {
    switch self {
    case .ink, .blue, .coral, .success: 0.17
    case .destructive: 0
    case .soft, .lilac, .white: 0.07
    }
  }
}

/// Aspecto de los botones; también sirve para la etiqueta de un `NavigationLink`.
struct DreamButtonLabel: View {
  @Environment(\.isEnabled) private var isEnabled
  let title: Text
  var systemImage: String?
  var tone: DreamButtonTone
  var height: CGFloat
  var size: CGFloat

  init(
    _ title: LocalizedStringKey, systemImage: String? = nil, tone: DreamButtonTone = .ink,
    height: CGFloat = 56, size: CGFloat = 18
  ) {
    self.title = Text(title)
    self.systemImage = systemImage
    self.tone = tone
    self.height = height
    self.size = size
  }

  var body: some View {
    HStack(spacing: size * 0.5) {
      if let systemImage {
        Image(systemName: systemImage)
          .dreamFont(size * 1.15, .bold)
          .accessibilityHidden(true)
      }
      title
        .dreamFont(size, .heavy)
        .lineLimit(2)
        .minimumScaleFactor(0.7)
        .multilineTextAlignment(.center)
    }
    .foregroundStyle(isEnabled ? tone.label : Color(light: 0x6E6888, dark: 0xB3ABCF))
    .padding(.horizontal, 10)
    .padding(.vertical, 8)
    .frame(maxWidth: .infinity, minHeight: height)
    .dreamButtonBackground(
      isEnabled ? tone.fill : Color(light: 0xE4E0EC, dark: 0x3A3360), radius: height * 0.375,
      shade: isEnabled ? tone.shade : 0)
    .overlay {
      if tone == .destructive {
        RoundedRectangle(cornerRadius: height * 0.375, style: .continuous)
          .strokeBorder(Color(light: 0xFFD0CC, dark: 0x8A4650), lineWidth: 3)
      }
    }
    .contentShape(RoundedRectangle(cornerRadius: height * 0.375, style: .continuous))
  }
}

/// Reduce el botón un poco al tocarlo, sin animación cuando se pide menos movimiento.
struct DreamPressStyle: ButtonStyle {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .opacity(configuration.isPressed ? 0.8 : 1)
      .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
  }
}

struct PrimaryActionButtonStyle: ButtonStyle {
  @Environment(\.isEnabled) private var isEnabled

  var color = Palette.inkFill
  var labelColor = Color.white

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .dreamFont(18, .heavy)
      .foregroundStyle(isEnabled ? labelColor : Color(light: 0x6E6888, dark: 0xB3ABCF))
      .frame(maxWidth: .infinity)
      .padding(17)
      .dreamButtonBackground(
        isEnabled ? color : Color(light: 0xE4E0EC, dark: 0x3A3360), shade: isEnabled ? 0.17 : 0)
      .opacity(configuration.isPressed ? 0.8 : 1)
  }
}

enum MovementActionLabel: View {
  case deposit
  case expense
  case depositLarge
  case expenseLarge

  var body: some View {
    let isDeposit = self == .deposit || self == .depositLarge
    let large = self == .depositLarge || self == .expenseLarge
    DreamButtonLabel(
      isDeposit ? "Poner dinero" : "Anotar un gasto",
      systemImage: isDeposit ? "plus.circle.fill" : "pencil", tone: isDeposit ? .blue : .coral,
      height: large ? 88 : 62, size: large ? 23 : 16.5)
  }
}

enum DreamTileColor {
  case blue
  case green
  case coral
  case sun
  case lilac
  case teal

  var gradient: LinearGradient {
    let colors: [Color]
    switch self {
    case .blue: colors = [Color(hex: 0x4FA0FF), Color(hex: 0x1769E0)]
    case .green: colors = [Color(hex: 0x4BD48D), Color(hex: 0x12965A)]
    case .coral: colors = [Color(hex: 0xFF8C80), Color(hex: 0xDD4644)]
    case .sun: colors = [Color(hex: 0xFFCF4A), Color(hex: 0xF29A0C)]
    case .lilac: colors = [Color(hex: 0xA78BFA), Color(hex: 0x6D4BD8)]
    case .teal: colors = [Color(hex: 0x4CCFD8), Color(hex: 0x1390A3)]
    }
    return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
  }
}

/// Cuadro de color con un símbolo blanco. Es decorativo: el texto va al lado.
struct DreamTile: View {
  let systemImage: String
  let color: DreamTileColor
  var size: CGFloat = 42

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: size * 0.33, style: .continuous)
    Image(systemName: systemImage)
      .font(.system(size: size * 0.42, weight: .bold))
      .foregroundStyle(.white)
      .frame(width: size, height: size)
      .background { shape.fill(color.gradient) }
      .overlay {
        shape.strokeBorder(
          LinearGradient(
            colors: [.white.opacity(0.45), .clear, .black.opacity(0.1)], startPoint: .top,
            endPoint: .bottom),
          lineWidth: 2)
      }
      .accessibilityHidden(true)
  }
}

struct DreamTag: View {
  let title: LocalizedStringKey
  var systemImage: String?
  var background = Palette.sky
  var color = Color(light: 0x154A96, dark: 0xA9CEFF)

  static let personal = DreamTag(title: "Personal", systemImage: "star.fill")
  static let shared = DreamTag(
    title: "Compartida", systemImage: "person.2.fill", background: Palette.lilac,
    color: Color(light: 0x50359F, dark: 0xCDBEFF))
  static let affordable = DreamTag(
    title: "¡Ya te alcanza!", systemImage: "sparkles", background: Palette.mint,
    color: Color(light: 0x0A5C35, dark: 0x86E8B4))

  var body: some View {
    HStack(spacing: 6) {
      if let systemImage {
        Image(systemName: systemImage).font(.caption2.weight(.bold)).accessibilityHidden(true)
      }
      Text(title).dreamFont(13, .bold, relativeTo: .caption).lineLimit(1)
    }
    .foregroundStyle(color)
    .padding(.horizontal, 10)
    .padding(.vertical, 5)
    .background(background, in: Capsule())
  }
}

struct DreamProgressBar: View {
  let value: Double
  var height: CGFloat = 13

  var body: some View {
    GeometryReader { geometry in
      Capsule().fill(Color(light: 0xE8E4F0, dark: 0x453D6E))
        .overlay(alignment: .leading) {
          Capsule()
            .fill(
              LinearGradient(
                colors: [Color(hex: 0x36C77B), Color(hex: 0x0F9A57)], startPoint: .top,
                endPoint: .bottom))
            .frame(width: value > 0 ? max(height, geometry.size.width * min(value, 1)) : 0)
        }
    }
    .frame(height: height)
    .accessibilityElement()
    .accessibilityLabel("Progreso de la meta")
    .accessibilityValue(Text(min(max(value, 0), 1), format: .percent.precision(.fractionLength(0))))
  }
}

/// Botón redondeado para filtrar o elegir un importe rápido.
struct DreamChip: View {
  let title: Text
  let selected: Bool
  var fills = false
  let action: () -> Void

  var body: some View {
    Button(action: action) {
      title
        .dreamFont(15.5, .bold, relativeTo: .subheadline)
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .foregroundStyle(selected ? .white : Palette.ink)
        .padding(.horizontal, fills ? 6 : 15)
        .frame(maxWidth: fills ? .infinity : nil, minHeight: 44)
        .background(selected ? Palette.blueFill : Palette.surface, in: Capsule())
        .overlay { Capsule().strokeBorder(selected ? Palette.blue : Palette.line, lineWidth: 2) }
        .contentShape(Capsule())
    }
    .buttonStyle(DreamPressStyle())
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

/// Marco de una opción que se puede elegir. La marca azul indica la selección.
struct DreamPick<Content: View>: View {
  let selected: Bool
  var minHeight: CGFloat = 64
  let action: () -> Void
  @ViewBuilder let content: () -> Content

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: 20, style: .continuous)
    Button(action: action) {
      content()
        .padding(.vertical, 9)
        .padding(.horizontal, 4)
        .frame(maxWidth: .infinity, minHeight: minHeight, maxHeight: .infinity)
        .background(selected ? Color(light: 0xEFF6FF, dark: 0x243C6B) : Palette.surface, in: shape)
        .overlay { shape.strokeBorder(selected ? Palette.blue : Palette.line, lineWidth: 2.5) }
        .overlay(alignment: .topTrailing) {
          if selected {
            Image(systemName: "checkmark")
              .font(.system(size: 11, weight: .heavy))
              .foregroundStyle(.white)
              .frame(width: 25, height: 25)
              .background(Palette.blueFill, in: Circle())
              .overlay { Circle().stroke(.white, lineWidth: 2.5) }
              .offset(x: 5, y: -7)
              .accessibilityHidden(true)
          }
        }
        .contentShape(shape)
    }
    .buttonStyle(DreamPressStyle())
    .accessibilityAddTraits(selected ? .isSelected : [])
  }
}

extension View {
  /// Fila de formulario con borde suave.
  func dreamField(height: CGFloat = 54) -> some View {
    self.dreamFont(16, .bold)
      .padding(.horizontal, 15)
      .padding(.vertical, 6)
      .frame(maxWidth: .infinity, minHeight: height)
      .background(Palette.field, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
          .strokeBorder(Palette.line, lineWidth: 2)
      }
  }
}

struct DreamFieldLabel: View {
  let title: LocalizedStringKey

  var body: some View {
    Text(title).dreamFont(16.5, .bold, relativeTo: .headline)
      .accessibilityAddTraits(.isHeader)
  }
}

struct DreamSectionTitle<Trailing: View>: View {
  let title: Text
  @ViewBuilder let trailing: () -> Trailing

  init(_ title: LocalizedStringKey, @ViewBuilder trailing: @escaping () -> Trailing) {
    self.title = Text(title)
    self.trailing = trailing
  }

  var body: some View {
    HStack(alignment: .firstTextBaseline) {
      title.dreamFont(20, .heavy, relativeTo: .title3).accessibilityAddTraits(.isHeader)
      Spacer(minLength: 8)
      trailing()
        .dreamFont(15.5, .bold, relativeTo: .subheadline)
        .foregroundStyle(Palette.blue)
    }
    .padding(.horizontal, 2)
  }
}

extension DreamSectionTitle where Trailing == EmptyView {
  init(_ title: LocalizedStringKey) { self.init(title) { EmptyView() } }
}

struct DreamChevron: View {
  var body: some View {
    Image(systemName: "chevron.right")
      .font(.footnote.weight(.bold))
      .foregroundStyle(Color(light: 0x8C86A8, dark: 0xA29ABF))
      .accessibilityHidden(true)
  }
}

struct DreamDivider: View {
  var body: some View { Palette.line.frame(height: 2).accessibilityHidden(true) }
}

/// Aviso breve sobre fondo celeste.
struct DreamNote: View {
  let text: LocalizedStringKey

  var body: some View {
    HStack(spacing: 12) {
      DreamTile(systemImage: "info", color: .blue, size: 40)
      Text(text).dreamFont(15.5, .semibold, relativeTo: .subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    .dreamCard(Palette.sky)
  }
}

/// Pone dos vistas lado a lado y las apila con los tamaños de texto grandes.
struct DreamPair<Content: View>: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  var spacing: CGFloat = 12
  @ViewBuilder let content: () -> Content

  var body: some View {
    let layout = dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(spacing: spacing)) : AnyLayout(HStackLayout(spacing: spacing))
    layout { content() }
  }
}
