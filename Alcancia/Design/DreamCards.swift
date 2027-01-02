import SwiftUI

/// Datos necesarios para dibujar una alcancía en cualquier pantalla.
struct BankPresentation: Identifiable, Equatable {
  let id: String
  let name: String
  let balance: String
  let shared: Bool
  let avatar: BankAvatar
  let tint: BankTint
  var goal: SavingsGoal? = nil
}

/// Tarjeta de alcancía para las cuadrículas.
struct DreamBankCard: View {
  @Environment(\.dreamLayout) private var layout
  let bank: BankPresentation
  var showsGoal = false

  var body: some View {
    let large = layout.isTablet
    VStack(alignment: .leading, spacing: 0) {
      HStack(alignment: .top) {
        DreamAvatar(avatar: bank.avatar, size: large ? 74 : 58)
        Spacer(minLength: 4)
        if large {
          // En tarjetas angostas, la etiqueta se cambia por su icono.
          ViewThatFits(in: .horizontal) {
            (bank.shared ? DreamTag.shared : DreamTag.personal).fixedSize()
            BankBadge(shared: bank.shared)
          }
        } else {
          BankBadge(shared: bank.shared)
        }
      }
      Text(verbatim: bank.name).dreamFont(large ? 20 : 17.5, .bold, relativeTo: .headline)
        .lineLimit(2).minimumScaleFactor(0.75)
        .padding(.top, 8)
      Text("Disponible").dreamFont(14.5, .medium, relativeTo: .subheadline)
        .foregroundStyle(Palette.cardMuted)
      Text(verbatim: bank.balance).dreamFont(large ? 31 : 26, .heavy, relativeTo: .title)
        .lineLimit(1).minimumScaleFactor(0.5)
      if showsGoal {
        Spacer(minLength: 12)
        BankGoalStrip(goal: bank.goal)
      }
    }
    .foregroundStyle(Palette.ink)
    .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    .dreamCard(bank.tint.card, padding: large ? 17 : 14, radius: large ? 28 : 24)
    .accessibilityElement(children: .combine)
  }
}

/// Alcancía en una fila completa. Con `showsGoal`, todas miden igual, tengan meta o no.
struct DreamBankRow: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let bank: BankPresentation
  var showsGoal = false

  var body: some View {
    let layout = dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
      : AnyLayout(HStackLayout(spacing: 12))
    layout {
      DreamAvatar(avatar: bank.avatar, size: 66)
      VStack(alignment: .leading, spacing: 2) {
        // La etiqueta se cambia por su icono antes que cortar el nombre.
        ViewThatFits(in: .horizontal) {
          HStack(spacing: 8) {
            name.fixedSize()
            Spacer(minLength: 0)
            (bank.shared ? DreamTag.shared : DreamTag.personal).fixedSize()
          }
          HStack(spacing: 8) {
            name
            Spacer(minLength: 0)
            BankBadge(shared: bank.shared)
          }
        }
        .frame(minHeight: 28)
        Text(verbatim: bank.balance).dreamFont(26, .heavy, relativeTo: .title)
          .lineLimit(1).minimumScaleFactor(0.5)
        if showsGoal { goalLine }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .foregroundStyle(Palette.ink)
    .dreamCard(bank.tint.card, padding: showsGoal ? 10 : 14)
    .accessibilityElement(children: .combine)
  }

  private var name: some View {
    Text(verbatim: bank.name).dreamFont(17.5, .bold, relativeTo: .headline)
      .lineLimit(dynamicTypeSize.isAccessibilitySize ? 2 : 1).minimumScaleFactor(0.8)
  }

  private var goalLine: some View {
    VStack(alignment: .leading, spacing: 4) {
      if let goal = bank.goal {
        HStack(spacing: 4) {
          Text(verbatim: "\(goal.displaySymbol) \(goal.name)").lineLimit(1)
          Spacer(minLength: 4)
          Text(verbatim: "\(goal.percent)%")
        }
        .dreamFont(14.5, .bold, relativeTo: .subheadline)
        DreamProgressBar(value: goal.progress, height: 7)
      } else {
        Text("Sin metas definidas").dreamFont(14.5, .medium, relativeTo: .subheadline)
          .foregroundStyle(Palette.cardMuted).lineLimit(1)
        // Guarda el sitio de la barra para igualar la altura.
        Color.clear.frame(height: 7)
      }
    }
  }
}

/// Icono que reemplaza la etiqueta cuando no hay sitio.
private struct BankBadge: View {
  let shared: Bool

  var body: some View {
    Image(systemName: shared ? "person.2.fill" : "star.fill")
      .font(.system(size: 12, weight: .bold))
      .foregroundStyle(shared ? Color(light: 0x50359F, dark: 0xCDBEFF) : Color(light: 0x154A96, dark: 0xA9CEFF))
      .padding(.horizontal, 10)
      .frame(height: 27)
      .background(shared ? Palette.lilac : Color(light: 0xEAF4FF, dark: 0x28456F), in: Capsule())
      .accessibilityLabel(shared ? "Alcancía compartida" : "Alcancía personal")
  }
}

private struct BankGoalStrip: View {
  let goal: SavingsGoal?

  var body: some View {
    HStack(spacing: 12) {
      if let goal {
        DreamPictureTile(symbol: goal.displaySymbol, size: 38, background: Palette.surface)
        VStack(spacing: 5) {
          HStack {
            Text(verbatim: goal.name).lineLimit(1)
            Spacer(minLength: 4)
            Text(verbatim: "\(goal.percent)%")
          }
          .dreamFont(14.5, .bold, relativeTo: .subheadline)
          DreamProgressBar(value: goal.progress, height: 9)
        }
      } else {
        Text("Sin metas definidas").dreamFont(14.5, .medium, relativeTo: .subheadline)
          .foregroundStyle(Palette.cardMuted)
          .frame(maxWidth: .infinity, minHeight: 38, alignment: .leading)
      }
    }
    .padding(.horizontal, 10)
    .padding(.vertical, 8)
    .background(Palette.surface.opacity(0.78), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
  }
}

/// Reparte vistas en filas de igual altura; la última ocupa el espacio libre.
struct DreamGrid<Item: Identifiable, Cell: View>: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let items: [Item]
  let columns: Int
  var spacing: CGFloat = 12
  var stretchesLastRow = true
  @ViewBuilder let cell: (Item) -> Cell

  var body: some View {
    let count = dynamicTypeSize.isAccessibilitySize ? 1 : max(1, columns)
    let starts = Array(stride(from: 0, to: items.count, by: count))
    VStack(spacing: spacing) {
      ForEach(starts, id: \.self) { start in
        let row = Array(items[start..<min(start + count, items.count)])
        HStack(alignment: .top, spacing: spacing) {
          ForEach(row) { item in cell(item).frame(maxWidth: .infinity, maxHeight: .infinity) }
          if !stretchesLastRow && row.count < count {
            ForEach(row.count..<count, id: \.self) { _ in
              Color.clear.frame(maxWidth: .infinity, maxHeight: 1)
            }
          }
        }
        .fixedSize(horizontal: false, vertical: true)
      }
    }
  }
}

/// Páginas que se deslizan de lado. Con más de una, asoma el borde de la siguiente.
struct DreamPager<Item: Identifiable, Page: View>: View {
  let items: [Item]
  let pageSize: Int
  var spacing: CGFloat = 12
  let label: LocalizedStringKey
  @ViewBuilder let page: ([Item]) -> Page

  private let peek: CGFloat = 30

  var body: some View {
    if items.count <= pageSize {
      page(items)
    } else {
      ScrollView(.horizontal) {
        HStack(alignment: .top, spacing: spacing) {
          ForEach(Array(stride(from: 0, to: items.count, by: pageSize)), id: \.self) { start in
            page(Array(items[start..<min(start + pageSize, items.count)]))
              .containerRelativeFrame(.horizontal) { width, _ in width - spacing - peek }
          }
        }
        .scrollTargetLayout()
        // Deja sitio a las sombras de las tarjetas.
        .padding(.vertical, 8)
      }
      .scrollTargetBehavior(.viewAligned)
      .scrollIndicators(.hidden)
      .padding(.vertical, -8)
      .accessibilityElement(children: .contain)
      .accessibilityLabel(label)
    }
  }
}

struct MovementRow: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let symbol: String
  let title: String
  let detail: String
  let amount: String
  let credit: Bool
  var isPending = false
  var showsChevron = true

  init(
    symbol: String, title: String, detail: String, amount: String, credit: Bool,
    isPending: Bool = false, showsChevron: Bool = true
  ) {
    self.symbol = symbol
    self.title = title
    self.detail = detail
    self.amount = amount
    self.credit = credit
    self.isPending = isPending
    self.showsChevron = showsChevron
  }

  /// `showsBank` añade el nombre de la alcancía antes de la fecha.
  init(entry: MovementWorkspace.Entry, showsBank: Bool = true, showsDate: Bool = true) {
    let credit = entry.minorUnits > 0
    let date = showsDate ? Self.shortDate(entry.date) : nil
    self.init(
      symbol: DreamArtwork.movementSymbol(
        concept: entry.concept, credit: credit, correction: entry.kind == .correction),
      title: entry.concept,
      detail: [showsBank ? entry.bankName : nil, date].compactMap { $0 }.joined(separator: " · "),
      amount: entry.amount, credit: credit, isPending: entry.isPending)
  }

  static func shortDate(_ date: Date) -> String? {
    guard date != .distantPast else { return nil }
    let sameYear = Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
    let style = Date.FormatStyle(locale: AppLanguage.currentLocale).day().month(.abbreviated)
    return date.formatted(sameYear ? style : style.year()).replacingOccurrences(of: ".", with: "")
  }

  var body: some View {
    let stacked = dynamicTypeSize.isAccessibilitySize
    let layout = stacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
      : AnyLayout(HStackLayout(spacing: 8))
    HStack(spacing: 12) {
      DreamPictureTile(
        symbol: symbol, size: 46, background: credit ? Color(light: 0xD5F6E3, dark: 0x1D5540) : Palette.rose)
      layout {
        VStack(alignment: .leading, spacing: 2) {
          Text(verbatim: title).dreamFont(16.5, .bold, relativeTo: .headline)
            .lineLimit(stacked ? nil : 2)
          if !detail.isEmpty {
            Text(verbatim: detail).dreamFont(14.5, .medium, relativeTo: .subheadline)
              .foregroundStyle(Palette.muted)
          }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, alignment: .leading)
        HStack(spacing: 5) {
          if isPending { PendingMovementIcon() }
          Text(verbatim: amount).dreamFont(18, .bold, relativeTo: .headline)
            .foregroundStyle(credit ? Palette.green : Palette.red)
            .lineLimit(1).minimumScaleFactor(0.7)
        }
        .layoutPriority(1)
      }
      if showsChevron { DreamChevron() }
    }
    .foregroundStyle(Palette.ink)
    .padding(.vertical, 10)
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
  }
}

struct PendingMovementIcon: View {
  var body: some View {
    Image(systemName: "clock")
      .font(.caption)
      .foregroundStyle(Palette.muted)
      .accessibilityLabel("Pendiente de sincronizar")
  }
}

/// Lista de movimientos en una tarjeta; cada fila abre su detalle.
struct MovementListCard: View {
  @Environment(\.movementWorkspace) private var workspace
  let entries: [MovementWorkspace.Entry]
  var showsBank = true
  var showsDate = true
  var readOnly = false

  var body: some View {
    VStack(spacing: 0) {
      if entries.isEmpty {
        Text("Todavía no hay movimientos.").dreamFont(15.5)
          .foregroundStyle(Palette.muted)
          .frame(maxWidth: .infinity, alignment: .leading)
          .padding(.vertical, 12)
      }
      ForEach(entries, id: \.historyID) { entry in
        NavigationLink {
          MovementDetailView(entry: entry, readOnly: readOnly)
            .environment(\.movementWorkspace, workspace)
        } label: {
          MovementRow(entry: entry, showsBank: showsBank, showsDate: showsDate)
        }
        .buttonStyle(DreamPressStyle())
        .accessibilityHint("Abre el detalle del movimiento")
        if entry.historyID != entries.last?.historyID { DreamDivider() }
      }
    }
  }
}

/// Meta en una fila compacta con su avance.
struct GoalProgressRow: View {
  let goal: SavingsGoal
  var bankName: String?

  var body: some View {
    HStack(spacing: 12) {
      DreamPictureTile(symbol: goal.displaySymbol, size: 60)
      VStack(alignment: .leading, spacing: 5) {
        HStack(alignment: .firstTextBaseline) {
          Text(verbatim: goal.name).dreamFont(17, .bold, relativeTo: .headline)
            .lineLimit(2).multilineTextAlignment(.leading)
          Spacer(minLength: 6)
          Text(verbatim: "\(goal.percent)%").dreamFont(17, .bold, relativeTo: .headline)
            .foregroundStyle(Palette.green)
        }
        Group {
          if goal.completed {
            Text("Meta completada · \(MovementWorkspace.amount(goal.target, currency: goal.currency))")
          } else {
            GoalAmountText(goal: goal, bankName: bankName)
          }
        }
        .dreamFont(14.5, .medium, relativeTo: .subheadline)
        .foregroundStyle(Palette.muted)
        DreamProgressBar(value: goal.progress, height: 12)
      }
    }
    .foregroundStyle(Palette.ink)
    .contentShape(Rectangle())
    .accessibilityElement(children: .combine)
  }
}

struct GoalAmountText: View {
  let goal: SavingsGoal
  var bankName: String?

  var body: some View {
    let available = MovementWorkspace.amount(goal.available, currency: goal.currency)
    let target = MovementWorkspace.amount(goal.target, currency: goal.currency)
    if let bankName {
      Text("\(available) de \(target)") + Text(verbatim: " · " + bankName)
    } else {
      Text("\(available) de \(target)")
    }
  }
}
