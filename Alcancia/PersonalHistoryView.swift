import SwiftUI

struct PersonalHistoryView: View {
  @Environment(\.movementWorkspace) private var workspace
  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Tus movimientos").font(.headline)
            Text("Depósitos y gastos de tu alcancía.")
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

      if let workspace {
        Section("Historial") {
          let entries = workspace.historyEntries.filter {
            !$0.shared && ($0.catalogBankID != nil || $0.bank == .xavier)
          }
          if entries.isEmpty { Text("Todavía no hay movimientos.") }
          ForEach(entries) { entry in
            historyRow(
              entry.concept, amount: entry.amount,
              symbol: entry.kind == .correction ? "arrow.uturn.backward.circle" : "banknote",
              credit: entry.minorUnits > 0, date: entry.date)
          }
        }
      } else {
        Section("Hoy · ejemplo") {
          historyRow(
            "Aporte familiar", amount: "+ $ 150", symbol: "arrow.down.circle.fill", credit: true)
        }
        Section("Ayer · ejemplo") {
          historyRow("Gasto manual", amount: "− $ 80", symbol: "bag.fill", credit: false)
        }
        Section {
          Text("Estos movimientos son ejemplos y todavía no se guardan.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Mis movimientos")
    .navigationBarTitleDisplayMode(.inline)
  }

  private static let shortDate: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "es")
    formatter.dateFormat = "dd-MMM-yy"
    return formatter
  }()

  private func historyRow(
    _ title: String, amount: String, symbol: String, credit: Bool, date: Date? = nil
  ) -> some View
  {
    HStack(spacing: 12) {
      Image(systemName: symbol)
        .font(.title2)
        .foregroundStyle(credit ? .green : .orange)
        .frame(width: 44, height: 44)
        .background(credit ? Color.green.opacity(0.12) : Color.orange.opacity(0.12), in: Circle())
        .accessibilityHidden(true)
      Text(title).font(.headline)
      Spacer(minLength: 8)
      VStack(alignment: .trailing, spacing: 4) {
        Text(amount)
          .font(.headline)
          .foregroundStyle(credit ? Color.green : Color.primary)
        if let date {
          Text(Self.shortDate.string(from: date).replacingOccurrences(of: ".", with: ""))
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
    }
    .padding(.vertical, 6)
    .accessibilityElement(children: .combine)
  }
}

struct PersonalHistoryView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { PersonalHistoryView() }
  }
}
