import SwiftUI

/// Selección de la alcancía con su avatar.
struct BankPickGrid: View {
  @Environment(\.dreamLayout) private var layout
  let destinations: [MovementBankDestination]
  @Binding var selection: String

  var body: some View {
    let columns = destinations.count >= 4 ? 4 : max(destinations.count, 2)
    DreamGrid(items: destinations, columns: columns, spacing: 9, stretchesLastRow: false) { bank in
      DreamPick(selected: selection == bank.id, action: { selection = bank.id }) {
        VStack(spacing: 5) {
          DreamAvatar(
            avatar: bank.avatar, size: layout.isTablet ? 66 : 54, background: bank.tint.circle)
          Text(verbatim: bank.name).dreamFont(13, .bold, relativeTo: .caption)
            .lineLimit(2).minimumScaleFactor(0.75).multilineTextAlignment(.center)
          if layout.isTablet, let balance = bank.balance {
            Text(verbatim: MovementWorkspace.amount(balance, currency: bank.currency))
              .dreamFont(14.5, .medium, relativeTo: .subheadline)
              .foregroundStyle(Palette.muted)
              .lineLimit(1).minimumScaleFactor(0.7)
          }
        }
      }
    }
  }
}

/// Importe grande en unidades enteras, con importes rápidos.
struct DreamAmountField: View {
  @Environment(\.dreamLayout) private var layout
  @ScaledMetric(relativeTo: .largeTitle) private var size = 42.0
  @FocusState private var focused: Bool
  @Binding var digits: String
  var currency: String?
  var maximumDigits = 10
  let quickAmounts: [Int]
  var initialFocus = false
  var onEdit: () -> Void = {}

  var body: some View {
    let options = layout == .tabletLandscape
      ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 10))
    options {
      field
      HStack(spacing: 8) {
        ForEach(quickAmounts, id: \.self) { amount in
          DreamChip(
            title: Text(verbatim: MovementWorkspace.amount(amount * 100, currency: currency)),
            selected: digits == String(amount), fills: true
          ) {
            onEdit()
            digits = String(amount)
            focused = false
          }
        }
      }
    }
  }

  private var field: some View {
    let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)
    return HStack(spacing: 10) {
      Text(verbatim: currency == "USD" ? "US$" : "$").accessibilityHidden(true)
      TextField("Importe", text: Binding(
        get: { Self.grouped(digits) },
        set: { value in
          let typed = String(value.filter { ("0"..."9").contains($0) }.prefix(maximumDigits))
          guard typed != digits else { return }
          onEdit()
          digits = typed
        }), prompt: Text(verbatim: "0").foregroundStyle(Color(light: 0x8C86A8, dark: 0xA29ABF)))
        .keyboardType(.numberPad)
        .focused($focused)
        .accessibilityLabel("Importe")
        .accessibilityHint("Escribe el importe en unidades enteras.")
    }
    .font(.system(size: min(size, 60), weight: .heavy, design: .rounded))
    .minimumScaleFactor(0.5)
    .foregroundStyle(Palette.ink)
    .padding(.horizontal, 20)
    .frame(maxWidth: layout == .tabletLandscape ? 260 : .infinity, minHeight: 74)
    .background(Color(light: 0xF6FAFF, dark: 0x1C1738), in: shape)
    .overlay { shape.strokeBorder(Palette.blue, lineWidth: 3) }
    .contentShape(shape)
    .onTapGesture { focused = true }
    .initialFormFocus(when: initialFocus) { focused = true }
    .formKeyboardDone(when: focused) { focused = false }
  }

  static func grouped(_ digits: String) -> String {
    guard let value = Int(digits) else { return digits }
    return value.formatted(.number.locale(AppLanguage.currentLocale))
  }
}

struct ConceptOption: Identifiable, Equatable {
  /// Texto que se guarda en el movimiento.
  let concept: String
  let symbol: String
  /// Texto visible cuando no coincide con el que se guarda.
  var title: String? = nil
  var id: String { concept }
}

struct ConceptPickGrid: View {
  @Environment(\.dreamLayout) private var layout
  let options: [ConceptOption]
  let selection: String?
  let select: (ConceptOption) -> Void

  var body: some View {
    let columns = options.count > 4 && options.count.isMultiple(of: 3) && !layout.isTablet ? 3 : 4
    DreamGrid(items: options, columns: columns, spacing: 9, stretchesLastRow: false) { option in
      DreamPick(selected: selection == option.concept, action: { select(option) }) {
        VStack(spacing: 5) {
          DreamPicture(symbol: option.symbol, size: layout.isTablet ? 46 : 38)
          Text(verbatim: option.title ?? option.concept).dreamFont(13, .bold, relativeTo: .caption)
            .lineLimit(3).minimumScaleFactor(0.75).multilineTextAlignment(.center)
        }
      }
    }
  }
}

struct DreamDateField<Label: View>: View {
  @Binding var date: Date
  var range: PartialRangeFrom<Date>?
  @ViewBuilder let label: () -> Label

  var body: some View {
    HStack(spacing: 8) {
      Group {
        if let range {
          DatePicker(selection: $date, in: range, displayedComponents: .date, label: label)
        } else {
          DatePicker(selection: $date, displayedComponents: .date, label: label)
        }
      }
      .tint(Palette.blue)
      Image(systemName: "calendar").foregroundStyle(Palette.blue).accessibilityHidden(true)
    }
    .dreamField()
  }
}

/// Muestra el saldo que quedaría. Es una ayuda visual y no guarda nada.
struct MovementPreview: View {
  @Environment(\.dreamLayout) private var layout
  let bankName: String?
  let avatar: BankAvatar
  let balance: Int
  let amount: Int
  let currency: String?
  let expense: Bool
  let isOwnBank: Bool

  private var result: Int { expense ? balance - amount : balance + amount }
  private var insufficient: Bool { result < 0 }
  private var sign: String { expense ? "−" : "+" }

  private func money(_ value: Int) -> String {
    MovementWorkspace.amount(value, currency: currency)
  }

  private var resultLabel: Text {
    if insufficient { return Text("Te falta dinero") }
    guard !isOwnBank, let bankName else {
      return Text(expense ? "Te quedarán" : "Tendrás")
    }
    return expense ? Text("A \(bankName) le quedarán") : Text("\(bankName) tendrá")
  }

  var body: some View {
    Group {
      if layout == .tabletLandscape { tall } else { compact }
    }
    .accessibilityElement(children: .combine)
  }

  private func landscape(horizon: Double) -> DreamLandscape {
    DreamLandscape(
      horizon: horizon, top: expense ? DreamLandscape.sunsetTop : Color(light: 0x8CCBFF, dark: 0x1C2A63),
      low: expense ? DreamLandscape.sunsetLow : Color(light: 0xE3F5FF, dark: 0x46589C),
      showsSun: false, showsTrees: false, showsClouds: layout == .tabletLandscape)
  }

  private var compact: some View {
    ZStack(alignment: .leading) {
      landscape(horizon: 0.6)
      DreamMascot(width: 150)
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .offset(x: 14, y: 12)
      DreamBubble(padding: 12) {
        VStack(alignment: .leading, spacing: 3) {
          HStack(spacing: 5) {
            Text(verbatim: money(balance)).foregroundStyle(Palette.muted)
            Text(verbatim: "\(sign) \(money(amount))")
              .foregroundStyle(expense ? Palette.red : Palette.green)
          }
          .dreamFont(14.5, .bold, relativeTo: .subheadline)
          resultLabel.dreamFont(14.5, .bold, relativeTo: .subheadline)
            .foregroundStyle(Palette.muted)
          Text(verbatim: money(abs(result))).dreamFont(32, .heavy, relativeTo: .title)
            .foregroundStyle(insufficient ? Palette.red : Palette.ink)
        }
        .lineLimit(1).minimumScaleFactor(0.6)
        .frame(minWidth: 170, alignment: .leading)
      }
      .padding(12)
      .frame(maxWidth: 260, alignment: .leading)
    }
    .frame(minHeight: 128)
    .fixedSize(horizontal: false, vertical: true)
    .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
  }

  private var tall: some View {
    ZStack(alignment: .top) {
      landscape(horizon: 0.6)
      if expense {
        DreamMascot(width: 230)
          .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
          .offset(x: -34, y: -30)
        ZStack(alignment: .bottom) {
          if case .shared = avatar {
            DreamAvatar(avatar: avatar, size: 110).padding(.bottom, 48)
          } else {
            DreamCharacter(avatar: avatar, size: 170).padding(.bottom, 34)
          }
          DreamBush().frame(width: 200)
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
        .offset(x: 14)
      } else {
        ZStack(alignment: .top) {
          DreamMascot(width: 310).padding(.top, 70)
          HStack(spacing: 12) {
            DreamCoin().frame(width: 46, height: 46).offset(y: 14)
            DreamCoin().frame(width: 54, height: 54).offset(y: 40)
            DreamCoin().frame(width: 40, height: 40)
          }
        }
        .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
        .offset(y: -26)
      }
      DreamBubble(padding: 18, radius: 26) {
        VStack(spacing: 12) {
          Text("Así quedará").dreamFont(22, .heavy, relativeTo: .title2)
          line(
            isOwnBank ? Text("Tienes") : Text("\(bankName ?? "") tiene"), money(balance),
            Palette.ink)
          line(
            Text(expense ? "Vas a gastar" : "Vas a poner"), "\(sign) \(money(amount))",
            expense ? Palette.red : Palette.green)
          DreamDivider()
          resultLabel.dreamFont(16, .bold, relativeTo: .subheadline)
            .foregroundStyle(Palette.muted)
          Text(verbatim: money(abs(result))).dreamFont(50, .heavy, relativeTo: .largeTitle)
            .foregroundStyle(insufficient ? Palette.red : Palette.ink)
            .lineLimit(1).minimumScaleFactor(0.5)
        }
        .frame(maxWidth: .infinity)
      }
      .padding(20)
    }
    .frame(minHeight: 560)
    .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
  }

  private func line(_ title: Text, _ value: String, _ color: Color) -> some View {
    HStack {
      title.dreamFont(16, .bold, relativeTo: .subheadline).foregroundStyle(Palette.muted)
      Spacer(minLength: 6)
      Text(verbatim: value).dreamFont(20, .bold, relativeTo: .headline).foregroundStyle(color)
        .lineLimit(1).minimumScaleFactor(0.6)
    }
  }
}

/// Datos visibles de la alcancía elegida en un formulario.
struct MovementFormSelection {
  let name: String?
  let balance: Int?
  let currency: String?
  let avatar: BankAvatar

  init(
    destinations: [MovementBankDestination], selectedID: String,
    bank: MovementWorkspace.BankOption?, workspace: MovementWorkspace?
  ) {
    if let destination = destinations.first(where: { $0.id == selectedID }) {
      name = destination.name
      balance = destination.balance
      currency = destination.currency
      avatar = destination.avatar
    } else if let bank {
      name = bank.name
      balance = bank.balance
      currency = bank.currency
      avatar = bank.avatar
    } else if destinations.isEmpty, let workspace {
      name = nil
      balance = workspace.balance(for: .xavier)
      currency = nil
      avatar = .profile(defaultAsset: "Xavier")
    } else {
      name = nil
      balance = nil
      currency = nil
      avatar = .unknown
    }
  }
}

/// Formulario de depósito o gasto con la vista previa del saldo.
struct MovementFormScreen<Fields: View, Submit: View>: View {
  @Environment(\.dreamLayout) private var layout
  let title: LocalizedStringKey
  let subtitle: LocalizedStringKey
  let selection: MovementFormSelection
  let amount: String
  let expense: Bool
  var isOwnBank = false
  @ViewBuilder let fields: () -> Fields
  @ViewBuilder let submit: () -> Submit

  var body: some View {
    DreamScreen(title: Text(title), subtitle: Text(subtitle), leading: .back) {
      switch layout {
      case .phone:
        fields()
        preview
        submit()
      case .tabletPortrait:
        VStack(alignment: .leading, spacing: 22) {
          fields()
          preview
          submit()
        }
        .dreamCard(padding: 26, radius: 28)
      case .tabletLandscape:
        HStack(alignment: .top, spacing: 20) {
          VStack(alignment: .leading, spacing: 22) {
            fields()
            submit()
          }
          .dreamCard(padding: 24, radius: 28)
          preview.frame(width: 320)
        }
        .fixedSize(horizontal: false, vertical: true)
      }
    }
  }

  @ViewBuilder
  private var preview: some View {
    if let balance = selection.balance {
      MovementPreview(
        bankName: selection.name, avatar: selection.avatar, balance: balance,
        amount: LocalMovementLedger.minorUnits(from: amount) ?? 0, currency: selection.currency,
        expense: expense, isOwnBank: isOwnBank || selection.name == nil)
    }
  }
}

/// Alcancía del movimiento: tarjetas para elegir o una fila cuando ya se conoce.
struct MovementBankField: View {
  @Environment(\.movementWorkspace) private var workspace
  let label: LocalizedStringKey
  let destinations: [MovementBankDestination]
  let bank: MovementWorkspace.BankOption?
  let bankName: String?
  var isOwnBank = false
  @Binding var selection: String

  var body: some View {
    if !destinations.isEmpty {
      picker(destinations)
    } else if let bankName {
      row(name: bankName, avatar: bank?.avatar ?? .profile(defaultAsset: "Xavier"),
          tint: bank?.tint ?? .mint)
    } else if workspace == nil {
      picker([ExamplePiggyBank.xavier, .josefina, .vacaciones].map { example in
        MovementBankDestination(
          id: example.name, name: example.name, avatar: example.bankAvatar) { _, _, _, _ in }
      })
    } else {
      row(name: AppLanguage.text("Alcancía vinculada"), avatar: .unknown, tint: .mint)
    }
  }

  private func picker(_ banks: [MovementBankDestination]) -> some View {
    VStack(alignment: .leading, spacing: 10) {
      DreamFieldLabel(title: label)
      BankPickGrid(destinations: banks, selection: $selection)
    }
  }

  private func row(name: String, avatar: BankAvatar, tint: BankTint) -> some View {
    HStack(spacing: 10) {
      Text(isOwnBank ? "Tu alcancía" : "Alcancía")
      Spacer(minLength: 8)
      DreamAvatar(avatar: avatar, size: 46, background: tint.circle, border: 3)
      Text(verbatim: name).lineLimit(2)
    }
    .dreamField(height: 62)
    .accessibilityElement(children: .combine)
  }
}

struct MovementFormStatus: View {
  let error: String?
  let isDemo: Bool

  var body: some View {
    if let error {
      Label(error, systemImage: "exclamationmark.circle").dreamFont(15.5, .semibold)
        .foregroundStyle(Palette.red)
    } else if isDemo {
      Text("Demostración: no se guardará ningún movimiento.")
        .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
    }
  }
}
