import SwiftUI

struct FamilyHistoryView: View {
  @State private var memberFilter: HistoryMemberFilter = .all
  @State private var typeFilter: HistoryTypeFilter = .all
  @State private var periodFilter: HistoryPeriodFilter = .all

  private let sharedOnly: Bool

  init(member: ExamplePiggyBank? = nil, sharedOnly: Bool = false) {
    self.sharedOnly = sharedOnly
    let initialFilter: HistoryMemberFilter
    switch member {
    case .xavier: initialFilter = .xavier
    case .josefina: initialFilter = .josefina
    case .vacaciones: initialFilter = .vacaciones
    case nil: initialFilter = .all
    }
    _memberFilter = State(initialValue: initialFilter)
  }

  private let examples: [HistoryExample] = [
    HistoryExample(
      id: 1, member: .xavier, title: "Mesada semanal", amount: "+ $ 150", credit: true, day: .today),
    HistoryExample(
      id: 2, member: .josefina, title: "Aporte familiar", amount: "+ $ 200", credit: true,
      day: .today),
    HistoryExample(
      id: 3, member: .xavier, title: "Gasto manual", amount: "− $ 80", credit: false,
      day: .yesterday),
    HistoryExample(
      id: 4, member: .josefina, title: "Gasto registrado", amount: "− $ 80", credit: false,
      day: .yesterday),
    HistoryExample(
      id: 5, member: .vacaciones, title: "Aporte familiar", amount: "+ $ 1,000", credit: true,
      day: .today),
    HistoryExample(
      id: 6, member: .vacaciones, title: "Gasto registrado", amount: "− $ 100", credit: false,
      day: .yesterday),
  ]

  private var filteredExamples: [HistoryExample] {
    examples.filter { entry in
      (!sharedOnly || entry.member == .vacaciones)
        && (memberFilter == .all || memberFilter.rawValue == entry.member.name)
        && (typeFilter == .all || (typeFilter == .credit) == entry.credit)
        && (periodFilter == .all || periodFilter == entry.day)
    }
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 4) {
            Text("Movimientos de la familia").font(.headline)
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

      Section("Filtros") {
        if !sharedOnly {
          Picker("Alcancía", selection: $memberFilter) {
            Text("Todos").tag(HistoryMemberFilter.all)
            Text("Xavier").tag(HistoryMemberFilter.xavier)
            Text("Josefina").tag(HistoryMemberFilter.josefina)
            Label("Vacaciones", systemImage: "person.2.fill").tag(HistoryMemberFilter.vacaciones)
          }
          .accessibilityValue(
            memberFilter == .vacaciones ? "Vacaciones, compartida" : memberFilter.rawValue
          )
        }
        Picker("Movimiento", selection: $typeFilter) {
          Text("Todos").tag(HistoryTypeFilter.all)
          Text("Depósitos").tag(HistoryTypeFilter.credit)
          Text("Gastos").tag(HistoryTypeFilter.expense)
        }
        Picker("Período", selection: $periodFilter) {
          Text("Todos").tag(HistoryPeriodFilter.all)
          Text("Hoy").tag(HistoryPeriodFilter.today)
          Text("Ayer").tag(HistoryPeriodFilter.yesterday)
        }
        Button("Limpiar filtros") {
          memberFilter = sharedOnly ? .vacaciones : .all
          typeFilter = .all
          periodFilter = .all
        }
      }

      if filteredExamples.isEmpty {
        Section {
          Label("No hay movimientos para estos filtros.", systemImage: "magnifyingglass")
          Text("Prueba otra combinación o limpia los filtros.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      } else {
        ForEach([HistoryPeriodFilter.today, .yesterday], id: \.self) { day in
          let entries = filteredExamples.filter { $0.day == day }
          if !entries.isEmpty {
            Section("\(day.rawValue) · ejemplos") {
              ForEach(entries) { entry in
                if sharedOnly {
                  FamilyHistoryRow(
                    member: entry.member, title: entry.title, amount: entry.amount,
                    credit: entry.credit
                  )
                } else {
                  NavigationLink {
                    MovementDetailView(
                      member: entry.member, title: entry.title, amount: entry.amount,
                      date: entry.day.rawValue,
                      author: entry.credit || entry.member != .xavier ? "Fernando" : "Xavier",
                      credit: entry.credit
                    )
                  } label: {
                    FamilyHistoryRow(
                      member: entry.member, title: entry.title, amount: entry.amount,
                      credit: entry.credit
                    )
                  }
                  .accessibilityHint("Abre el detalle del movimiento")
                }
              }
            }
          }
        }
      }
      Section {
        Text("Estos movimientos son ejemplos y no representan un historial guardado.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Movimientos de la familia")
    .navigationBarTitleDisplayMode(.inline)
  }
}

private enum HistoryMemberFilter: String {
  case all = "Todos"
  case xavier = "Xavier"
  case josefina = "Josefina"
  case vacaciones = "Vacaciones"
}

private enum HistoryTypeFilter {
  case all
  case credit
  case expense
}

private enum HistoryPeriodFilter: String {
  case all = "Todos"
  case today = "Hoy"
  case yesterday = "Ayer"
}

private struct HistoryExample: Identifiable {
  let id: Int
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let credit: Bool
  let day: HistoryPeriodFilter
}

private struct FamilyHistoryRow: View {
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let credit: Bool

  var body: some View {
    HStack(spacing: 12) {
      if member == .vacaciones {
        Image(systemName: "sun.max.fill")
          .foregroundStyle(.orange)
          .frame(width: 44, height: 44)
          .background(Color.yellow.opacity(0.15), in: Circle())
          .accessibilityHidden(true)
      } else {
        Image(member.name)
          .resizable()
          .scaledToFit()
          .frame(width: 44, height: 44)
          .background(Color.purple.opacity(0.13), in: Circle())
          .clipShape(Circle())
          .accessibilityHidden(true)
      }
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        HStack(spacing: 4) {
          Text(member.name).font(.subheadline).foregroundStyle(.secondary)
          if member == .vacaciones { SharedPiggyBankBadge() }
        }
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
