import SwiftUI

struct AddMoneyView: View {
  @State private var selectedMember = "Xavier"
  @State private var amount = ""
  @State private var concept = "Mesada semanal"
  @State private var date = Date()
  @State private var showingDetails = false

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("¡Cada aporte cuenta!").font(.headline)
            Text("Elige una alcancía y agrega un depósito de ejemplo.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "banknote.fill")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section("Datos del depósito") {
        Picker("Alcancía", selection: $selectedMember) {
          Text("Xavier").tag("Xavier")
          Text("Josefina").tag("Josefina")
        }
        TextField("Importe en unidades enteras", text: $amount)
          .keyboardType(.numberPad)
          .onChange(of: amount) { _, newValue in
            amount = String(newValue.filter { ("0"..."9").contains($0) })
          }
        Picker("Concepto", selection: $concept) {
          Text("Mesada semanal").tag("Mesada semanal")
          Text("Regalo de abuelos").tag("Regalo de abuelos")
          Text("Regalo de cumpleaños").tag("Regalo de cumpleaños")
          Text("Premio por un buen trabajo").tag("Premio por un buen trabajo")
          Text("Aporte familiar").tag("Aporte familiar")
        }
        DatePicker("Fecha", selection: $date, displayedComponents: .date)
      }

      Section {
        Button {
          showingDetails = true
        } label: {
          Label("Completar depósito", systemImage: "checkmark.circle.fill")
            .frame(maxWidth: .infinity)
        }
        .disabled(!amount.contains { $0 != "0" })
        Text("Demostración: no se guardará ningún movimiento.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Agregar dinero")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Detalle del depósito", isPresented: $showingDetails) {
      Button("Entendido", role: .cancel) {}
    } message: {
      Text(
        "Alcancía: \(selectedMember)\nImporte: $ \(amount)\nConcepto: \(concept)\n"
          + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
          + "Es una demostración: no se guardó el depósito ni cambió el saldo."
      )
    }
  }
}

struct AddMoneyView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { AddMoneyView() }
  }
}
