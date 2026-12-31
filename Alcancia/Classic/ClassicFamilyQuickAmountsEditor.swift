import SwiftUI

#if DEBUG || FAMILY_ICLOUD
  struct ClassicFamilyQuickAmountsEditor: View {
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
      Form {
        ForEach(FamilyQuickAmounts.Category.allCases, id: \.self) { category in
          Section(category.title) {
            ForEach(0..<FamilyQuickAmounts.maximumSuggestions, id: \.self) { index in
              TextField("Monto sugerido \(index + 1)", text: Binding(
                get: { fields[category]?[index] ?? "" },
                set: { fields[category]?[index] = String($0.filter { $0.isASCII && $0.isNumber }.prefix(9)) }
              ))
              .keyboardType(.numberPad)
              .focused($editingAmount, equals: AmountField(category: category, index: index))
            }
          }
        }
        Section {
          Button("Guardar montos", systemImage: "checkmark.circle.fill") {
            guard let draft else { return }
            editingAmount = nil
            Task { await save(draft) }
          }
          .disabled(draft == nil || draft == baseline || !canEdit())
        } footer: {
          if draft == nil {
            Text("Revisa que los montos sean positivos, no se repitan y no excedan el límite de una meta.")
          } else {
            Text("Usa montos enteros sin repetir en cada lista. Los campos vacíos se omiten.")
          }
        }
      }
      .disabled(saving)
      .initialFormFocus(when: canEdit()) {
        if editingAmount == nil { editingAmount = AmountField(category: .deposit, index: 0) }
      }
      .navigationTitle("Montos rápidos")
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
