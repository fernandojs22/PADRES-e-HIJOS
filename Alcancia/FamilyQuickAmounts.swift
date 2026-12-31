import SwiftUI

struct FamilyQuickAmounts: Codable, Equatable {
  enum Category: CaseIterable {
    case deposit, expense, goal

    var title: LocalizedStringKey {
      switch self {
      case .deposit: "Depósitos"
      case .expense: "Retiros y gastos"
      case .goal: "Creación de metas"
      }
    }
  }

  static let maximumSuggestions = 4
  static let maximumAmount = SavingsGoalDraft.maximumTarget / 100
  static let defaults = Self(
    deposits: [50, 100, 150, 200], expenses: [25, 50, 100, 200], goals: [500, 1_000, 2_000])

  var deposits: [Int]
  var expenses: [Int]
  var goals: [Int]

  subscript(category: Category) -> [Int] {
    switch category {
    case .deposit: deposits
    case .expense: expenses
    case .goal: goals
    }
  }

  var isValid: Bool {
    Category.allCases.allSatisfy { category in
      let amounts = self[category]
      return amounts.count <= Self.maximumSuggestions
        && Set(amounts).count == amounts.count
        && amounts.allSatisfy { (1...Self.maximumAmount).contains($0) }
    }
  }

  struct Snapshot: Codable, Equatable {
    let revision: Int
    let amounts: FamilyQuickAmounts

    static let initial = Self(revision: 0, amounts: .defaults)
  }
}

private struct FamilyQuickAmountsKey: EnvironmentKey {
  static let defaultValue = FamilyQuickAmounts.defaults
}

extension EnvironmentValues {
  var familyQuickAmounts: FamilyQuickAmounts {
    get { self[FamilyQuickAmountsKey.self] }
    set { self[FamilyQuickAmountsKey.self] = newValue }
  }
}

struct ClassicQuickAmountButtons: View {
  let amounts: [Int]
  let select: (Int) -> Void

  var body: some View {
    if !amounts.isEmpty {
      ScrollView(.horizontal) {
        HStack(spacing: 8) {
          ForEach(amounts, id: \.self) { amount in
            Button(amount.formatted()) { select(amount) }
              .buttonStyle(.bordered)
              .fixedSize()
          }
        }
      }
      .scrollIndicators(.hidden)
    }
  }
}

#if DEBUG || FAMILY_ICLOUD
  struct FamilyQuickAmountsEditor: View {
    @Environment(\.dismiss) private var dismiss
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    let account: String
    let canEdit: () -> Bool
    @State private var baseline: FamilyQuickAmounts
    @State private var fields: [FamilyQuickAmounts.Category: [String]]
    @State private var saving = false
    @State private var saveFailed = false
    @FocusState private var editingAmount: AmountField?

    private struct AmountField: Hashable {
      let category: FamilyQuickAmounts.Category
      let index: Int
    }

    init(
      store: FamilySharingStore, family: FamilySharingStore.Membership, account: String,
      canEdit: @escaping () -> Bool
    ) {
      self.store = store
      self.family = family
      self.account = account
      self.canEdit = canEdit
      let amounts = store.quickAmounts(for: family, account: account)
      _baseline = State(initialValue: amounts)
      _fields = State(initialValue: Self.fields(for: amounts))
    }

    private static func fields(for amounts: FamilyQuickAmounts)
      -> [FamilyQuickAmounts.Category: [String]]
    {
      Dictionary(uniqueKeysWithValues: FamilyQuickAmounts.Category.allCases.map { category in
        let entries = amounts[category].map(String.init)
        return (category, entries + Array(
          repeating: "", count: FamilyQuickAmounts.maximumSuggestions - entries.count))
      })
    }

    private var draft: FamilyQuickAmounts? {
      func parse(_ category: FamilyQuickAmounts.Category) -> [Int]? {
        let entries = fields[category, default: []].filter { !$0.isEmpty }
        let amounts = entries.compactMap { Int($0) }
        return amounts.count == entries.count ? amounts : nil
      }
      guard let deposits = parse(.deposit), let expenses = parse(.expense),
        let goals = parse(.goal)
      else { return nil }
      let values = FamilyQuickAmounts(deposits: deposits, expenses: expenses, goals: goals)
      return values.isValid ? values : nil
    }

    var body: some View {
      DreamPage(
        title: Text("Montos rápidos"),
        banner: DreamBanner(
          title: Text("Montos a un toque"), detail: Text("Depósitos, retiros y metas"), art: .chest)
      ) {
        card(.deposit, systemImage: "plus", color: .green)
        card(.expense, systemImage: "minus", color: .coral)
      } secondary: {
        card(.goal, systemImage: "flag.fill", color: .lilac)
        if draft == nil {
          DreamCaption("Revisa que los montos sean positivos, no se repitan y no excedan el límite de una meta.")
        } else {
          DreamCaption("Usa montos enteros sin repetir en cada lista. Los campos vacíos se omiten.")
        }
        Button {
          guard let draft else { return }
          editingAmount = nil
          Task { await save(draft) }
        } label: {
          DreamButtonLabel("Guardar montos", systemImage: "checkmark.circle.fill")
        }
        .buttonStyle(DreamPressStyle())
        .disabled(draft == nil || draft == baseline || !canEdit())
      }
      .disabled(saving)
      .initialFormFocus(when: canEdit()) {
        if editingAmount == nil { editingAmount = AmountField(category: .deposit, index: 0) }
      }
      .formKeyboardDone(when: editingAmount != nil) { editingAmount = nil }
      .overlay { if saving { ProgressView("Guardando…") } }
      .onChange(of: store.quickAmounts(for: family, account: account)) { _, latest in
        guard fields == Self.fields(for: baseline) else { return }
        baseline = latest
        fields = Self.fields(for: latest)
      }
      .alert("No se pudieron guardar los montos.", isPresented: $saveFailed) {
        Button("Entendido", role: .cancel) {}
      } message: {
        Text("Comprueba la conexión. Si cambiaste los montos en otro dispositivo, vuelve a abrir esta pantalla.")
      }
    }

    private func card(
      _ category: FamilyQuickAmounts.Category, systemImage: String, color: DreamTileColor
    ) -> some View {
      VStack(alignment: .leading, spacing: 10) {
        HStack(spacing: 10) {
          DreamTile(systemImage: systemImage, color: color)
          Text(category.title).dreamFont(17.5, .bold, relativeTo: .headline)
            .accessibilityAddTraits(.isHeader)
        }
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 130), spacing: 8)], spacing: 8) {
          ForEach(0..<FamilyQuickAmounts.maximumSuggestions, id: \.self) { index in
            TextField("Monto sugerido \(index + 1)", text: Binding(
              get: { fields[category]?[index] ?? "" },
              set: { fields[category]?[index] = String($0.filter { $0.isASCII && $0.isNumber }.prefix(9)) }
            ), prompt: Text(verbatim: "+"))
            .keyboardType(.numberPad)
            .focused($editingAmount, equals: AmountField(category: category, index: index))
            .dreamField()
          }
        }
      }
      .dreamCard(padding: 14)
    }

    private func save(_ amounts: FamilyQuickAmounts) async {
      guard !saving, canEdit() else { return }
      saving = true
      defer { saving = false }
      do {
        try await store.saveQuickAmounts(
          amounts, replacing: baseline, in: family, account: account, isSelected: canEdit)
        dismiss()
      } catch {
        saveFailed = true
      }
    }
  }
#endif
