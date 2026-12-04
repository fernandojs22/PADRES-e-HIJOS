import SwiftUI

struct CreateGoalExampleView: View {
  var piggyBankName: String? = nil
  @Environment(\.dismiss) private var dismiss
  @State private var goalName = ""
  @State private var targetAmount = ""
  @State private var hasTargetDate = true
  @State private var targetDate = Calendar.current.startOfDay(for: Date())
  @State private var showingSummary = false

  private var validAmount: Int? {
    guard let value = Int(targetAmount), value > 0, value <= 100_000_000 else { return nil }
    return value
  }

  private var summary: String {
    let name = goalName.trimmingCharacters(in: .whitespacesAndNewlines)
    let dateText = hasTargetDate ? targetDate.formatted(date: .long, time: .omitted) : "Sin fecha"
    return
      "Meta: \(name)\nMonto: $ \(validAmount ?? 0)\nFecha: \(dateText)\n\nEs un ejemplo y no se guardará."
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 5) {
            Text("¡Vamos por tu meta!").font(.headline)
            Text("Piensa en algo que quieras comprar o lograr.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "star.fill")
            .font(.title2)
            .foregroundStyle(.orange)
            .padding(12)
            .background(Color.yellow.opacity(0.16), in: Circle())
            .accessibilityHidden(true)
        }
      }
      if let piggyBankName {
        Section("Alcancía de ejemplo") {
          LabeledContent("Alcancía", value: piggyBankName)
        }
      }
      Section {
        TextField("¿Qué quieres lograr?", text: $goalName)
          .textInputAutocapitalization(.sentences)
        LabeledContent("¿Cuánto cuesta?") {
          TextField("Monto", text: $targetAmount)
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
            .onChange(of: targetAmount) { _, value in
              targetAmount = String(value.filter { ("0"..."9").contains($0) }.prefix(9))
            }
        }
        Toggle("Elegir fecha deseada", isOn: $hasTargetDate)
        if hasTargetDate {
          DatePicker(
            "¿Cuándo quieres lograrlo?", selection: $targetDate,
            in: Calendar.current.startOfDay(for: Date())..., displayedComponents: .date
          )
        }
      } header: {
        Text("Tu meta")
      } footer: {
        Text("Ingresa el monto en unidades enteras. La fecha es opcional.")
      }
      Section {
        Button {
          showingSummary = true
        } label: {
          Label("Completar ejemplo", systemImage: "checkmark.circle.fill")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        .disabled(
          validAmount == nil || goalName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Text("Demostración: la meta no se guardará ni modificará tu saldo.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Crear meta")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Tu meta de ejemplo", isPresented: $showingSummary) {
      Button("Entendido") { dismiss() }
    } message: {
      Text(summary)

    }
  }
}

struct CreateGoalExampleView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { CreateGoalExampleView() }
  }
}
