import SwiftUI

struct FamilyHistoryView: View {
  @Environment(\.dreamLayout) private var layout
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  @Environment(\.movementWorkspace) private var workspace
  @State private var memberFilter: String
  @State private var typeFilter: HistoryTypeFilter = .all
  @State private var periodFilter: HistoryPeriodFilter = .all

  private let sharedOnly: Bool
  private let bankID: String?
  private let readOnly: Bool

  init(
    member: ExamplePiggyBank? = nil, sharedOnly: Bool = false,
    bankID: String? = nil, readOnly: Bool = false
  ) {
    self.sharedOnly = sharedOnly
    self.bankID = bankID
    self.readOnly = readOnly
    _memberFilter = State(initialValue: bankID ?? member?.name ?? "")
  }

  private let examples: [HistoryExample] = [
    HistoryExample(
      id: "1", member: .xavier, title: "Mesada semanal", amount: "+ $ 150", credit: true, day: .today),
    HistoryExample(
      id: "2", member: .josefina, title: "Aporte familiar", amount: "+ $ 200", credit: true,
      day: .today),
    HistoryExample(
      id: "3", member: .xavier, title: "Gasto manual", amount: "− $ 80", credit: false,
      day: .yesterday),
    HistoryExample(
      id: "4", member: .josefina, title: "Gasto registrado", amount: "− $ 80", credit: false,
      day: .yesterday),
    HistoryExample(
      id: "5", member: .vacaciones, title: "Aporte familiar", amount: "+ $ 1,000", credit: true,
      day: .today),
    HistoryExample(
      id: "6", member: .vacaciones, title: "Gasto registrado", amount: "− $ 100", credit: false,
      day: .yesterday),
  ]

  private var filteredExamples: [HistoryExample] {
    let entries = workspace?.historyEntries.map { entry in
      HistoryExample(
        id: entry.historyID, member: entry.bank, title: entry.concept, amount: entry.amount,
        credit: entry.minorUnits > 0, day: period(for: entry.date), stored: entry)
    } ?? examples
    return entries.filter { entry in
      (!sharedOnly || entry.member == .vacaciones)
        && (bankID == nil || bankID == entry.bankID)
        && (memberFilter.isEmpty || memberFilter == entry.bankID)
        && (typeFilter == .all || (
          entry.stored?.kind != .correction && (typeFilter == .credit) == entry.credit))
        && (periodFilter == .all || periodFilter == entry.day)
    }
  }

  private func author(for entry: HistoryExample) -> String {
    return entry.credit || entry.member != .xavier ? "Fernando" : "Xavier"
  }

  private func period(for date: Date) -> HistoryPeriodFilter {
    if Calendar.current.isDateInToday(date) { return .today }
    if Calendar.current.isDateInYesterday(date) { return .yesterday }
    return .earlier
  }

  /// El miembro abre su historial sin edición y ve un título en primera persona.
  private var isPersonal: Bool { workspace?.administrator == false }
  private var showsBankFilter: Bool { !sharedOnly && bankID == nil }

  private var bankOptions: [MovementWorkspace.BankOption] {
    if let workspace { return workspace.historyBanks }
    return [ExamplePiggyBank.xavier, .josefina, .vacaciones].map {
      .init(id: $0.name, name: $0.name, shared: $0 == .vacaciones, avatar: $0.bankAvatar)
    }
  }

  private var periods: [HistoryPeriodFilter] {
    workspace == nil ? [.all, .today, .yesterday] : [.all, .today, .yesterday, .earlier]
  }

  var body: some View {
    DreamScreen(
      title: Text(isPersonal ? "Mis movimientos" : "Movimientos de la familia"), leading: .back
    ) {
      if layout == .tabletLandscape {
        HStack(alignment: .top, spacing: 20) {
          filterPanel.frame(width: 270)
          VStack(alignment: .leading, spacing: 16) {
            hero
            results
          }
        }
      } else {
        hero
        filterCard
        results
      }
      if workspace == nil {
        Text("Estos movimientos son ejemplos y no representan un historial guardado.")
          .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
      }
    }
  }

  private var hero: some View {
    let tablet = layout.isTablet
    let avatar: BankAvatar = .profile(defaultAsset: isPersonal ? "Xavier" : "Avatar")
    return ZStack(alignment: .leading) {
      DreamLandscape(horizon: 0.72, showsSun: false, showsTrees: false)
      HStack(alignment: .bottom, spacing: tablet ? 8 : -4) {
        DreamMascot(width: tablet ? 170 : 116)
        DreamCharacter(avatar: avatar, size: tablet ? 138 : 92).offset(y: 6)
      }
      .frame(minWidth: 0, maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
      .padding(.trailing, tablet ? 24 : 6)
      VStack(alignment: .leading, spacing: 4) {
        Text("Entra y sale").dreamFont(tablet ? 25 : 20, .heavy, relativeTo: .title3)
        Text("Verde entra (+).\nRojo sale (−).")
          .dreamFont(tablet ? 17 : 14.5, .semibold, relativeTo: .subheadline)
      }
      .padding(.leading, tablet ? 26 : 16)
      .padding(.vertical, 12)
      .frame(maxWidth: tablet ? .infinity : 190, alignment: .leading)
    }
    .frame(minHeight: tablet ? 150 : 108)
    .fixedSize(horizontal: false, vertical: true)
    .clipShape(RoundedRectangle(cornerRadius: tablet ? 28 : 24, style: .continuous))
    .accessibilityElement(children: .combine)
  }

  private func clearFilters() {
    memberFilter = bankID ?? ""
    typeFilter = .all
    periodFilter = .all
  }

  // MARK: - Filtros

  private var bankPicker: some View {
    Picker("Alcancía", selection: $memberFilter) {
      Text("Todas").tag("")
      ForEach(bankOptions) { bank in
        if bank.shared {
          Label(bank.name, systemImage: "person.2.fill").tag(bank.id)
        } else {
          Text(verbatim: bank.name).tag(bank.id)
        }
      }
    }
  }

  private var periodPicker: some View {
    Picker("Período", selection: $periodFilter) {
      ForEach(periods, id: \.self) { Text($0.title).tag($0) }
    }
  }

  private var filterCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      DreamSectionTitle("Filtros") {
        Button("Limpiar", action: clearFilters).accessibilityLabel("Limpiar filtros")
      }
      DreamPair(spacing: 8) {
        if showsBankFilter {
          filterMenu(
            "Alcancía",
            value: bankOptions.first { $0.id == memberFilter }.map { Text(verbatim: $0.name) }
              ?? Text("Todas")
          ) { bankPicker }
        }
        filterMenu("Movimiento", value: Text(typeFilter.title)) {
          Picker("Movimiento", selection: $typeFilter) {
            ForEach(HistoryTypeFilter.allCases, id: \.self) { Text($0.title).tag($0) }
          }
        }
        filterMenu("Período", value: Text(periodFilter.title)) { periodPicker }
      }
    }
    .dreamCard(padding: 14)
  }

  private func filterMenu<Options: View>(
    _ title: LocalizedStringKey, value: Text, @ViewBuilder options: () -> Options
  ) -> some View {
    Menu(content: options) {
      VStack(alignment: .leading, spacing: 1) {
        Text(title).dreamFont(13, .semibold, relativeTo: .caption).foregroundStyle(Palette.muted)
        HStack(spacing: 6) {
          value.dreamFont(15, .bold, relativeTo: .subheadline).lineLimit(1)
            .minimumScaleFactor(0.75)
          Image(systemName: "chevron.up.chevron.down").font(.caption2.weight(.bold))
            .accessibilityHidden(true)
        }
        .foregroundStyle(Palette.ink)
      }
      .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
      .padding(.horizontal, 11)
      .background(Palette.field, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
      .overlay {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
          .strokeBorder(Palette.line, lineWidth: 2)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(Text(title))
    .accessibilityValue(value)
    .accessibilityAddTraits(.isButton)
  }

  private var filterPanel: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text("Filtros").dreamFont(21, .heavy, relativeTo: .title3).accessibilityAddTraits(.isHeader)
      if showsBankFilter {
        DreamFieldLabel(title: "Alcancía").padding(.top, 6)
        filterRow(Text("Todas"), selected: memberFilter.isEmpty) {
          Circle().fill(Palette.blue).frame(width: 14, height: 14)
        } action: { memberFilter = "" }
        ForEach(bankOptions) { bank in
          filterRow(Text(verbatim: bank.name), selected: memberFilter == bank.id) {
            DreamAvatar(
              avatar: bank.avatar, size: 32, background: bank.tint.circle, border: 2)
          } action: { memberFilter = bank.id }
        }
      }
      DreamFieldLabel(title: "Movimiento").padding(.top, 10)
      ForEach(HistoryTypeFilter.allCases, id: \.self) { option in
        filterRow(Text(option.title), selected: typeFilter == option) {
          Circle().fill(option.color).frame(width: 14, height: 14)
        } action: { typeFilter = option }
      }
      DreamFieldLabel(title: "Período").padding(.top, 10)
      filterMenu("Período", value: Text(periodFilter.title)) { periodPicker }
      Button(action: clearFilters) {
        DreamButtonLabel("Limpiar filtros", tone: .lilac, height: 50, size: 16)
      }
      .buttonStyle(DreamPressStyle())
      .padding(.top, 10)
    }
    .dreamCard(padding: 18, radius: 28)
  }

  private func filterRow<Icon: View>(
    _ title: Text, selected: Bool, @ViewBuilder icon: () -> Icon, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      HStack(spacing: 11) {
        icon().frame(width: 32).accessibilityHidden(true)
        title.dreamFont(16, .bold).lineLimit(1)
        Spacer(minLength: 4)
        if selected {
          Image(systemName: "checkmark").font(.footnote.weight(.heavy))
            .foregroundStyle(Palette.blue).accessibilityHidden(true)
        }
      }
      .padding(.horizontal, 8)
      .frame(minHeight: 46)
      .background(
        selected ? Palette.sky : .clear,
        in: RoundedRectangle(cornerRadius: 16, style: .continuous))
      .contentShape(Rectangle())
    }
    .buttonStyle(DreamPressStyle())
    .accessibilityAddTraits(selected ? .isSelected : [])
  }

  // MARK: - Movimientos

  @ViewBuilder
  private var results: some View {
    let matches = filteredExamples
    if matches.isEmpty {
      VStack(alignment: .leading, spacing: 6) {
        Label("No hay movimientos para estos filtros.", systemImage: "magnifyingglass")
          .dreamFont(16.5, .bold)
        Text("Elige otra combinación o limpia los filtros.")
          .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
      }
      .dreamCard()
    }
    ForEach([HistoryPeriodFilter.today, .yesterday, .earlier], id: \.self) { day in
      let entries = matches.filter { $0.day == day }
      if !entries.isEmpty {
        DreamSectionTitle(day.title)
        LazyVStack(spacing: 0) {
          ForEach(entries) { entry in
            row(entry)
            if entry.id != entries.last?.id { DreamDivider() }
          }
        }
        .padding(.horizontal, 15)
        .padding(.vertical, 4)
        .dreamCard(padding: 0)
      }
    }
  }

  @ViewBuilder
  private func row(_ entry: HistoryExample) -> some View {
    if let stored = entry.stored {
      NavigationLink {
        MovementDetailView(entry: stored, readOnly: readOnly || sharedOnly)
          .environment(\.movementWorkspace, workspace)
      } label: {
        MovementRow(entry: stored, showsBank: bankID == nil, showsDate: entry.day == .earlier)
      }
      .buttonStyle(DreamPressStyle())
      .accessibilityHint("Abre el detalle del movimiento")
    } else {
      let label = MovementRow(
        symbol: DreamArtwork.movementSymbol(concept: entry.title, credit: entry.credit),
        title: AppLanguage.text(entry.title), detail: entry.bankName, amount: entry.amount,
        credit: entry.credit, showsChevron: !sharedOnly && !readOnly)
      if sharedOnly || readOnly {
        label
      } else {
        NavigationLink {
          MovementDetailView(
            member: entry.member, title: entry.title, amount: entry.amount,
            date: entry.day.rawValue, author: author(for: entry), credit: entry.credit)
            .environment(\.movementWorkspace, workspace)
        } label: {
          label
        }
        .buttonStyle(DreamPressStyle())
        .accessibilityHint("Abre el detalle del movimiento")
      }
    }
  }
}

private enum HistoryTypeFilter: CaseIterable {
  case all
  case credit
  case expense

  var title: LocalizedStringKey {
    switch self {
    case .all: "Todos"
    case .credit: "Depósitos"
    case .expense: "Gastos"
    }
  }

  var color: Color {
    switch self {
    case .all: Palette.blue
    case .credit: Palette.success
    case .expense: Palette.coral
    }
  }
}

private enum HistoryPeriodFilter: String {
  case all = "Todos"
  case today = "Hoy"
  case yesterday = "Ayer"
  case earlier = "Anteriores"

  var title: LocalizedStringKey { LocalizedStringKey(rawValue) }
}

private struct HistoryExample: Identifiable {
  let id: String
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let credit: Bool
  let day: HistoryPeriodFilter
  var stored: MovementWorkspace.Entry?

  var bankID: String { stored?.bankID ?? member.name }
  var bankName: String { stored?.bankName ?? member.name }
}

struct FamilyHistoryView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { FamilyHistoryView() }
  }
}
