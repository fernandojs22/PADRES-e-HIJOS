import SwiftUI

struct FamilyHistoryView: View {
  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Historial familiar").font(.headline)
            Text("Consulta los movimientos de las alcancías de tu familia.")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "clock.arrow.circlepath")
            .font(.title2)
            .foregroundStyle(.blue)
            .padding(12)
            .background(.blue.opacity(0.12), in: Circle())
            .accessibilityHidden(true)
        }
      }

      Section("Hoy · ejemplos") {
        FamilyHistoryRow(member: .xavier, title: "Mesada semanal", amount: "+ $ 150", credit: true)
        FamilyHistoryRow(
          member: .josefina, title: "Aporte familiar", amount: "+ $ 200", credit: true
        )
      }

      Section {
        FamilyHistoryRow(member: .xavier, title: "Gasto manual", amount: "− $ 80", credit: false)
        FamilyHistoryRow(
          member: .josefina, title: "Gasto registrado", amount: "− $ 80", credit: false
        )
      } header: {
        Text("Ayer · ejemplos")
      } footer: {
        Text("Estos movimientos son ejemplos y no representan un historial guardado.")
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Historial familiar")
    .navigationBarTitleDisplayMode(.inline)
  }
}

private struct FamilyHistoryRow: View {
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let credit: Bool

  var body: some View {
    HStack(spacing: 12) {
      Image(member.name)
        .resizable()
        .scaledToFit()
        .frame(width: 44, height: 44)
        .background(Color.purple.opacity(0.13), in: Circle())
        .clipShape(Circle())
        .accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        Text(member.name).font(.subheadline).foregroundStyle(.secondary)
      }
      Spacer(minLength: 8)
      Text(amount)
        .font(.headline)
        .foregroundStyle(credit ? Color(red: 0.04, green: 0.55, blue: 0.30) : .primary)
        .multilineTextAlignment(.trailing)
    }
    .padding(.vertical, 6)
    .accessibilityElement(children: .combine)
  }
}

struct FamilyHistoryView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { FamilyHistoryView() }
  }
}
