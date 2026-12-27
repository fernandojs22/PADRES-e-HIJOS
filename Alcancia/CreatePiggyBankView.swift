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

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("¡Crea tu alcancía!").font(.headline)
            Text("Elige un nombre y un símbolo para identificar tu alcancía.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "sparkles")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section("Tipo de alcancía") {
        if let sharedCreation {
          Label("Compartida", systemImage: "person.2.fill")
          ForEach(sharedCreation.members) { member in
            Toggle(member.name, isOn: Binding(
              get: { selectedMembers.contains(member.id) },
              set: { selected in
                if selected {
                  selectedMembers.insert(member.id)
                } else {
                  selectedMembers.remove(member.id)
                }
              }))
          }
          sharedAccessDescription
        } else {
          exampleOwnership
        }
      }
      .disabled(attemptedSave)

      Section {
        TextField("Nombre de la alcancía", text: $name)
          .textInputAutocapitalization(.words)
        Picker("Símbolo", selection: $symbol) {
          Label("Estrella", systemImage: "star.fill").tag("star.fill")
          Label("Corazón", systemImage: "heart.fill").tag("heart.fill")
          Label("Regalo", systemImage: "gift.fill").tag("gift.fill")
          Label("Sol", systemImage: "sun.max.fill").tag("sun.max.fill")
        }
        Picker("Moneda", selection: $currency) {
          Text("🇩🇴 Pesos").tag("Peso dominicano")
          Text("🇺🇸 Dólares").tag("Dólar estadounidense")
        }
        LabeledContent("Saldo inicial") {
          TextField("Saldo inicial", text: $openingAmount)
            .multilineTextAlignment(.trailing)
            .keyboardType(.numberPad)
            .onChange(of: openingAmount) { _, newValue in
              openingAmount = String(newValue.filter { ("0"..."9").contains($0) })
            }
        }
      } header: {
        Text("Tu alcancía")
      } footer: {
        Text("Ingresa el saldo inicial en unidades enteras de la moneda elegida.")
      }

      .disabled(attemptedSave)

      Section {
        Button {
          if let sharedCreation {
            Task { await save(using: sharedCreation) }
          } else {
            showingDetails = true
          }
        } label: {
          Label(attemptedSave && !saving ? "Reintentar" : "Completar",
                systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(
          saving || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || openingAmount.isEmpty || (sharedCreation != nil && selectedMembers.isEmpty)
            || (shared && !xavierSelected && !josefinaSelected)
        )
        if let issue { Text(verbatim: AppLanguage.text(issue)).font(.footnote).foregroundStyle(.secondary) }
        if sharedCreation == nil {
          Text("Demostración: todavía no se guardará la alcancía.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Crear alcancía")
    .navigationBarTitleDisplayMode(.inline)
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
