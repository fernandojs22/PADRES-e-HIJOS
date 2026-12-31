import SwiftUI

struct CreatePiggyBankView: View {
  struct SharedCreation {
    struct Member: Identifiable {
      let id: String
      let name: String
    }

    let members: [Member]
    let save: (UUID, String, String, String, Int, Set<String>) async throws -> Void
  }

  var sharedCreation: SharedCreation? = nil
  var onFinish: () -> Void = {}
  @State private var creationID = UUID()
  @State private var selectedMembers = Set<String>()
  @State private var saving = false
  @State private var attemptedSave = false
  @State private var issue: String?
  @State private var name = ""
  @State private var symbol = "star.fill"
  @State private var currency = "Peso dominicano"
  @State private var openingAmount = "0"
  @State private var showingDetails = false
  @State private var shared = false
  @State private var owner = "Fernando"
  @State private var xavierSelected = false
  @State private var josefinaSelected = false

  private var symbolName: String {
    switch symbol {
    case "heart.fill": "Corazón"
    case "gift.fill": "Regalo"
    case "sun.max.fill": "Sol"
    default: "Estrella"
    }
  }

  private var ownershipSummary: String {
    guard shared else { return AppLanguage.format("Titular: %@", owner) }
    let names = [xavierSelected ? "Xavier" : nil, josefinaSelected ? "Josefina" : nil]
    return AppLanguage.format("Integrantes: %@", names.compactMap { $0 }.joined(separator: ", "))
  }

  private static let symbols: [(String, String, String, DreamTileColor)] = [
    ("star.fill", "Estrella", "star.fill", .sun), ("heart.fill", "Corazón", "heart.fill", .coral),
    ("gift.fill", "Regalo", "gift.fill", .lilac), ("sun.max.fill", "Sol", "sun.max.fill", .teal),
  ]

  private var canComplete: Bool {
    !(saving || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
      || openingAmount.isEmpty || (sharedCreation != nil && selectedMembers.isEmpty)
      || (shared && !xavierSelected && !josefinaSelected))
  }

  var body: some View {
    DreamPage(
      title: Text("Crear alcancía"),
      subtitle: sharedCreation == nil ? nil : Text("Será compartida."),
      leading: .close,
      banner: DreamBanner(
        title: Text("¡Crea tu alcancía!"),
        detail: Text("Elige un nombre y un símbolo para identificar tu alcancía."), art: .pig)
    ) {
      nameCard.disabled(attemptedSave)
      moneyCard.disabled(attemptedSave)
    } secondary: {
      accessCard.disabled(attemptedSave)
      Button {
        if let sharedCreation {
          Task { await save(using: sharedCreation) }
        } else {
          showingDetails = true
        }
      } label: {
        DreamButtonLabel(
          attemptedSave && !saving ? "Reintentar" : "Completar",
          systemImage: "checkmark.circle.fill", tone: .blue)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(!canComplete)
      if let issue { DreamCaption(verbatim: AppLanguage.text(issue)) }
      if sharedCreation == nil {
        DreamCaption("Demostración: todavía no se guardará la alcancía.")
      }
    }
    .navigationTitle("Crear alcancía")
    .alert("Tu alcancía de ejemplo", isPresented: $showingDetails) {
      Button("Entendido") { onFinish() }
    } message: {
      Text(verbatim: AppLanguage.format(
        "Nombre: %@\nTipo: %@\n%@\nSímbolo: %@\nMoneda: %@\nSaldo inicial: $ %@\n\nEs una demostración: la alcancía no se guardó.",
        name.trimmingCharacters(in: .whitespacesAndNewlines),
        AppLanguage.text(shared ? "Compartida" : "Propia"), ownershipSummary,
        AppLanguage.text(symbolName), AppLanguage.text(currency), openingAmount))
    }
  }

  private var nameCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      DreamFieldLabel(title: "Nombre de la alcancía")
      TextField("Nombre de la alcancía", text: $name)
        .formKeyboard(capitalization: .words, initialFocus: true)
        .dreamField()
      DreamFieldLabel(title: "Símbolo").padding(.top, 6)
      HStack(spacing: 8) {
        ForEach(Self.symbols, id: \.0) { item in
          DreamPick(selected: symbol == item.0, action: { symbol = item.0 }) {
            VStack(spacing: 6) {
              DreamTile(systemImage: item.2, color: item.3, size: 46)
              Text(LocalizedStringKey(item.1)).dreamFont(13, .bold, relativeTo: .caption)
                .lineLimit(1).minimumScaleFactor(0.6)
            }
          }
          .accessibilityLabel(Text(LocalizedStringKey(item.1)))
        }
      }
      .fixedSize(horizontal: false, vertical: true)
    }
    .dreamCard()
  }

  private var moneyCard: some View {
    VStack(alignment: .leading, spacing: 10) {
      DreamFieldLabel(title: "Moneda")
      HStack(spacing: 8) {
        DreamChip(title: Text("🇩🇴 Pesos"), selected: currency == "Peso dominicano") {
          currency = "Peso dominicano"
        }
        DreamChip(title: Text("🇺🇸 Dólares"), selected: currency == "Dólar estadounidense") {
          currency = "Dólar estadounidense"
        }
      }
      DreamFieldLabel(title: "Saldo inicial").padding(.top, 6)
      TextField("Saldo inicial", text: $openingAmount)
        .formKeyboard(.numberPad)
        .dreamFont(34, .heavy, relativeTo: .largeTitle)
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .background(Palette.field, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .overlay {
          RoundedRectangle(cornerRadius: 22, style: .continuous)
            .strokeBorder(Palette.line, lineWidth: 2)
        }
        .onChange(of: openingAmount) { _, newValue in
          openingAmount = String(newValue.filter { ("0"..."9").contains($0) })
        }
      DreamCaption("Ingresa el saldo inicial en unidades enteras de la moneda elegida.")
    }
    .dreamCard()
  }

  private var accessCard: some View {
    VStack(alignment: .leading, spacing: 8) {
      DreamFieldLabel(title: "Tipo de alcancía")
      if let sharedCreation {
        DreamTag.shared
        ForEach(sharedCreation.members) { member in
          DreamToggleRow(title: Text(verbatim: member.name), isOn: Binding(
            get: { selectedMembers.contains(member.id) },
            set: { selected in
              if selected {
                selectedMembers.insert(member.id)
              } else {
                selectedMembers.remove(member.id)
              }
            })
          ) { DreamTile(systemImage: "person.fill", color: .blue) }
        }
        sharedAccessDescription
      } else {
        exampleOwnership
      }
    }
    .dreamCard()
  }

  @ViewBuilder
  private var exampleOwnership: some View {
    Picker("Tipo", selection: $shared) {
      Text("Propia").tag(false)
      Label("Compartida", systemImage: "person.2.fill").tag(true)
    }
    .pickerStyle(.segmented)
    if shared {
      Toggle("Xavier", isOn: $xavierSelected)
      Toggle("Josefina", isOn: $josefinaSelected)
      sharedAccessDescription
    } else {
      Picker("Titular", selection: $owner) {
        Text("Fernando").tag("Fernando")
        Text("Xavier").tag("Xavier")
        Text("Josefina").tag("Josefina")
      }
    }
  }

  private var sharedAccessDescription: some View {
    Text("Los integrantes seleccionados podrán consultar esta alcancía y sus movimientos.")
      .font(.footnote)
      .foregroundStyle(.secondary)
  }

  @MainActor
  private func save(using creation: SharedCreation) async {
    guard let units = Int(openingAmount), (0...1_000_000).contains(units) else {
      issue = "Escribe un importe válido en unidades enteras."
      return
    }
    attemptedSave = true
    saving = true
    issue = nil
    defer { saving = false }
    do {
      try await creation.save(
        creationID, name.trimmingCharacters(in: .whitespacesAndNewlines),
        currency == "Peso dominicano" ? "DOP" : "USD", symbol, units * 100, selectedMembers)
      onFinish()
    } catch {
      issue = error.localizedDescription
    }
  }
}

struct CreatePiggyBankView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { CreatePiggyBankView() }
  }
}
