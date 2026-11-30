import SwiftUI

struct ReviewMovementView: View {
  @Environment(\.dismiss) private var dismiss
  let title: String
  let member: String
  let amount: String
  let detailLabel: String
  let detail: String
  let date: Date
  @State private var showingDemoNotice = false

  var body: some View {
    Form {
      Section {
        Text("Demostración: no se guardará ningún movimiento ni cambiará el saldo.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      Section("Comprueba los datos") {
        LabeledContent("Alcancía", value: member)
        LabeledContent("Importe", value: "$ \(amount)")
        LabeledContent(detailLabel, value: detail)
        LabeledContent("Fecha") {
          Text(date, format: .dateTime.day().month().year())
        }
      }
      Section {
        Button("Confirmar") {
          showingDemoNotice = true
        }
        .frame(maxWidth: .infinity)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle(title)
    .navigationBarTitleDisplayMode(.inline)
    .alert("Solo es una demostración", isPresented: $showingDemoNotice) {
      Button("Entendido") { dismiss() }
    } message: {
      Text("No se guardó ningún movimiento ni se modificó el saldo.")
    }
  }
}
