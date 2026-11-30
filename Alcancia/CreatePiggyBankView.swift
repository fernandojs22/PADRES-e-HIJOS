import SwiftUI

struct CreatePiggyBankView: View {
  var onFinish: () -> Void = {}
  @State private var name = ""
  @State private var symbol = "star.fill"
  @State private var currency = "Peso dominicano"
  @State private var openingAmount = "0"
  @State private var showingDetails = false

  private var symbolName: String {
    switch symbol {
    case "heart.fill": "Corazón"
    case "gift.fill": "Regalo"
    case "sun.max.fill": "Sol"
    default: "Estrella"
    }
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

      Section {
        Button {
          showingDetails = true
        } label: {
          Label("Completar", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .disabled(
          name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || openingAmount.isEmpty
        )
        Text("Demostración: todavía no se guardará la alcancía.")
          .font(.footnote)
          .foregroundStyle(.secondary)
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
      Text(
        "Nombre: \(name.trimmingCharacters(in: .whitespacesAndNewlines))\n"
          + "Símbolo: \(symbolName)\nMoneda: \(currency)\n"
          + "Saldo inicial: $ \(openingAmount)\n\n"
          + "Es una demostración: la alcancía no se guardó."
      )
    }
  }
}

struct CreatePiggyBankView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { CreatePiggyBankView() }
  }
}
