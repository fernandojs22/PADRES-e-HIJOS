import SwiftUI

/// Dibujo que acompaña un paisaje de cabecera.
enum DreamBannerArt {
  case pig
  case chest
  case characters([BankAvatar])
  case picture(String)
}

struct DreamBanner {
  let title: Text
  let detail: Text
  let art: DreamBannerArt
  /// En el iPhone la cabecera se omite cuando el contenido ya es suficiente.
  var tabletOnly = false
  /// Importe destacado de un movimiento, con su color.
  var amount: (text: String, color: Color)?
}

/// Pantalla en una columna (iPhone) o en dos columnas más grandes (iPad).
/// Mide su propio ancho, así funciona también dentro de hojas y antes de entrar.
struct DreamPage<Primary: View, Secondary: View>: View {
  @Environment(\.dynamicTypeSize) private var typeSize
  let title: Text
  var subtitle: Text?
  var leading: DreamLeading = .back
  var backEnabled = true
  var banner: DreamBanner?
  @ViewBuilder let primary: () -> Primary
  @ViewBuilder let secondary: () -> Secondary

  var body: some View {
    GeometryReader { geometry in
      let wide = geometry.size.width >= 600 && !typeSize.isAccessibilitySize
      // El teclado reduce el alto visible: se suma para que la distribución no cambie al escribir.
      let fullHeight = geometry.size.height + geometry.safeAreaInsets.bottom
      let columns = wide && geometry.size.width > fullHeight * 0.9
      DreamScreen(
        title: title, subtitle: subtitle, leading: leading, backEnabled: backEnabled
      ) {
        if let banner, wide || !banner.tabletOnly {
          DreamBannerView(
            banner: banner, wide: wide,
            height: bannerHeight(wide: wide, columns: columns, fullHeight: fullHeight))
        }
        if columns {
          HStack(alignment: .top, spacing: 20) {
            VStack(spacing: 16) { primary() }.frame(maxWidth: .infinity)
            VStack(spacing: 16) { secondary() }.frame(maxWidth: .infinity)
          }
        } else {
          VStack(spacing: wide ? 18 : 14) {
            primary()
            secondary()
          }
        }
      }
      .environment(
        \.dreamLayout,
        wide
          ? (columns ? .tabletLandscape : .tabletPortrait)
          : .phone)
      // En el iPad el texto parte de un tamaño un poco mayor.
      .dynamicTypeSize((wide ? DynamicTypeSize.xxLarge : .xSmall)...)
    }
    .background(Palette.background.ignoresSafeArea())
    .toolbar(.hidden, for: .navigationBar)
    .dreamSheetSize()
  }

  private func bannerHeight(wide: Bool, columns: Bool, fullHeight: CGFloat) -> CGFloat {
    guard wide, let banner else { return banner?.amount == nil ? 130 : 180 }
    // En las hojas la cabecera es más baja para dejar el formulario a la vista.
    if leading == .close { return min(max(fullHeight * 0.2, 150), 220) }
    let share: CGFloat = columns ? 0.34 : (banner.tabletOnly ? 0.26 : 0.32)
    return min(max(fullHeight * share, 210), 400)
  }
}

struct DreamBannerView: View {
  let banner: DreamBanner
  let wide: Bool
  let height: CGFloat

  var body: some View {
    let shape = RoundedRectangle(cornerRadius: wide ? 30 : 26, style: .continuous)
    HStack(alignment: .center, spacing: 8) {
      text
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 14)
      art
        .frame(maxHeight: .infinity, alignment: .bottom)
    }
    .padding(.horizontal, wide ? 26 : 16)
    .frame(minHeight: height)
    .fixedSize(horizontal: false, vertical: true)
    .background { DreamLandscape(horizon: 0.58, showsSun: wide, showsTrees: false) }
    .clipShape(shape)
  }

  @ViewBuilder
  private var text: some View {
    if let amount = banner.amount {
      DreamBubble {
        VStack(alignment: .leading, spacing: 3) {
          banner.title.dreamFont(wide ? 19 : 16, .bold, relativeTo: .headline)
          Text(verbatim: amount.text)
            .dreamFont(wide ? 56 : 40, .heavy, relativeTo: .largeTitle)
            .foregroundStyle(amount.color)
            .lineLimit(1).minimumScaleFactor(0.5)
          banner.detail.dreamFont(wide ? 19 : 15, .bold, relativeTo: .headline)
        }
      }
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityElement(children: .combine)
    } else {
      VStack(alignment: .leading, spacing: 6) {
        banner.title.dreamFont(wide ? 32 : 19, .heavy, relativeTo: .title2)
          .accessibilityAddTraits(.isHeader)
        banner.detail.dreamFont(wide ? 17 : 14, .bold, relativeTo: .subheadline)
      }
    }
  }

  @ViewBuilder
  private var art: some View {
    switch banner.art {
    case .pig:
      DreamMascot(width: height * 1.05).offset(y: height * 0.04)
    case .chest:
      DreamChest(width: height * 0.82).frame(maxHeight: .infinity)
    case .characters(let avatars):
      HStack(alignment: .bottom, spacing: -height * 0.08) {
        ForEach(Array(avatars.prefix(2).enumerated()), id: \.offset) { _, avatar in
          DreamCharacter(avatar: avatar, size: height * 0.72)
        }
      }
      .offset(y: height * 0.05)
    case .picture(let symbol):
      DreamPicture(symbol: symbol, size: height * 0.55).frame(maxHeight: .infinity)
    }
  }
}

/// Pantalla anterior a entrar en la familia: paisaje y acciones.
struct DreamEntryPage<Art: View, Content: View>: View {
  @Environment(\.dynamicTypeSize) private var typeSize
  let title: Text
  var subtitle: Text?
  var leading: DreamLeading = .back
  var backEnabled = true
  @ViewBuilder let art: (CGFloat) -> Art
  @ViewBuilder let content: () -> Content

  var body: some View {
    GeometryReader { geometry in
      let wide = geometry.size.width >= 600 && !typeSize.isAccessibilitySize
      let fullHeight = geometry.size.height + geometry.safeAreaInsets.bottom
      let columns = wide && geometry.size.width > fullHeight * 0.9
      DreamScreen(
        title: title, subtitle: subtitle, leading: leading, backEnabled: backEnabled
      ) {
        if columns {
          HStack(alignment: .top, spacing: 24) {
            hero(height: max(420, fullHeight - 150))
              .frame(maxWidth: .infinity)
            VStack(spacing: 16) { content() }
              .frame(maxWidth: .infinity, minHeight: max(420, fullHeight - 150))
          }
        } else {
          hero(height: wide ? min(max(fullHeight * 0.36, 260), 480) : 190)
          content()
        }
      }
      .environment(\.dreamLayout, wide ? (columns ? .tabletLandscape : .tabletPortrait) : .phone)
      .dynamicTypeSize((wide ? DynamicTypeSize.xxLarge : .xSmall)...)
    }
    .background(Palette.background.ignoresSafeArea())
    .toolbar(.hidden, for: .navigationBar)
    .dreamSheetSize()
  }

  private func hero(height: CGFloat) -> some View {
    DreamLandscape(horizon: 0.58)
      .frame(height: height)
      .overlay(alignment: .bottom) { art(height).padding(.bottom, height * 0.05) }
      .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
  }
}

/// Fila con un dibujo, un título, su explicación y un elemento al final.
struct DreamRow<Icon: View, Trailing: View>: View {
  let title: Text
  var detail: Text?
  @ViewBuilder let icon: () -> Icon
  @ViewBuilder let trailing: () -> Trailing

  var body: some View {
    HStack(spacing: 12) {
      icon()
      VStack(alignment: .leading, spacing: 2) {
        title.dreamFont(16.5, .bold, relativeTo: .headline)
        detail?.dreamFont(14.5, .medium, relativeTo: .subheadline).foregroundStyle(Palette.muted)
      }
      .multilineTextAlignment(.leading)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      trailing()
    }
    .foregroundStyle(Palette.ink)
    .padding(.vertical, 8)
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
  }
}

extension DreamRow where Trailing == EmptyView {
  init(title: Text, detail: Text? = nil, @ViewBuilder icon: @escaping () -> Icon) {
    self.init(title: title, detail: detail, icon: icon, trailing: { EmptyView() })
  }
}

/// Interruptor con el cuadro de color de las propuestas.
struct DreamToggleRow<Icon: View>: View {
  let title: Text
  var detail: Text?
  @Binding var isOn: Bool
  @ViewBuilder let icon: () -> Icon

  var body: some View {
    Toggle(isOn: $isOn) {
      HStack(spacing: 12) {
        icon()
        VStack(alignment: .leading, spacing: 2) {
          title.dreamFont(16, .bold, relativeTo: .headline)
          detail?.dreamFont(14, .medium, relativeTo: .subheadline).foregroundStyle(Palette.muted)
        }
        .fixedSize(horizontal: false, vertical: true)
      }
      .foregroundStyle(Palette.ink)
    }
    .tint(Palette.blueFill)
    .padding(.vertical, 8)
  }
}

/// Explicación breve debajo de una tarjeta.
struct DreamCaption: View {
  let text: Text

  init(_ key: LocalizedStringKey) { text = Text(key) }
  init(verbatim: String) { text = Text(verbatim: verbatim) }

  var body: some View {
    text.dreamFont(14.5, .medium, relativeTo: .footnote)
      .foregroundStyle(Palette.muted)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal, 4)
  }
}

/// Estado de una operación: espera o resultado.
struct DreamStatusCard: View {
  let title: Text
  var detail: Text?
  var working = false
  var systemImage = "icloud.fill"
  var color = DreamTileColor.teal

  var body: some View {
    DreamRow(title: title, detail: detail) {
      if working {
        ProgressView().frame(width: 42, height: 42)
      } else {
        DreamTile(systemImage: systemImage, color: color)
      }
    }
    .dreamCard(padding: 12)
  }
}

/// PIN de cuatro números en cuatro cuadros. Usa el teclado numérico del sistema.
struct DreamPINField: View {
  @Binding var pin: String
  @FocusState private var focused: Bool

  var body: some View {
    HStack(spacing: 12) {
      ForEach(0..<4, id: \.self) { index in
        let filled = index < pin.count
        Text(verbatim: filled ? "•" : " ")
          .font(.system(size: 34, weight: .heavy, design: .rounded))
          .frame(width: 60, height: 72)
          .background(Palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
          .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
              .strokeBorder(
                filled || (focused && index == pin.count) ? Palette.blue : Palette.line,
                lineWidth: 2.5)
          }
      }
    }
    .frame(maxWidth: .infinity)
    .accessibilityHidden(true)
    .overlay {
      SecureField("", text: $pin)
        .accessibilityLabel(Text("PIN de 4 dígitos"))
        .keyboardType(.numberPad)
        .focused($focused)
        .foregroundStyle(.clear)
        .tint(.clear)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
    }
    .onChange(of: pin) { _, value in
      let digits = String(value.filter { ("0"..."9").contains($0) }.prefix(4))
      if digits != value { pin = digits }
    }
    .initialFormFocus { focused = true }
    .formKeyboardDone(when: focused) { focused = false }
  }
}

/// Para nombrar el equipo correcto en los textos.
@MainActor
var isPadDevice: Bool { UIDevice.current.userInterfaceIdiom == .pad }

extension View {
  /// En el iPad, las hojas de estas pantallas usan una página alta y no un recuadro pequeño.
  @ViewBuilder
  func dreamSheetSize() -> some View {
    if #available(iOS 18.0, *) {
      presentationSizing(.page)
    } else {
      self
    }
  }
}
