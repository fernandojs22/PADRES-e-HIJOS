import Foundation
import SwiftUI
import UIKit

struct FamilyHistoryView: View {
  @Environment(\.movementWorkspace) private var workspace
  @State private var memberFilter: String
  @State private var typeFilter: HistoryTypeFilter = .all
  @State private var periodFilter: HistoryPeriodFilter = .all

  private let sharedOnly: Bool
  private let bankID: String?
  private let readOnly: Bool

  init(
    member: ExamplePiggyBank? = nil, sharedOnly: Bool = false,
    bankID: String? = nil, readOnly: Bool = false
  ) {
    self.sharedOnly = sharedOnly
    self.bankID = bankID
    self.readOnly = readOnly
    _memberFilter = State(initialValue: bankID ?? member?.name ?? "")
  }

  private let examples: [HistoryExample] = [
    HistoryExample(
      id: "1", member: .xavier, title: "Mesada semanal", amount: "+ $ 150", credit: true, day: .today),
    HistoryExample(
      id: "2", member: .josefina, title: "Aporte familiar", amount: "+ $ 200", credit: true,
      day: .today),
    HistoryExample(
      id: "3", member: .xavier, title: "Gasto manual", amount: "− $ 80", credit: false,
      day: .yesterday),
    HistoryExample(
      id: "4", member: .josefina, title: "Gasto registrado", amount: "− $ 80", credit: false,
      day: .yesterday),
    HistoryExample(
      id: "5", member: .vacaciones, title: "Aporte familiar", amount: "+ $ 1,000", credit: true,
      day: .today),
    HistoryExample(
      id: "6", member: .vacaciones, title: "Gasto registrado", amount: "− $ 100", credit: false,
      day: .yesterday),
  ]

  private var filteredExamples: [HistoryExample] {
    let entries = workspace?.historyEntries.map { entry in
      HistoryExample(
        id: entry.historyID, member: entry.bank, title: entry.concept, amount: entry.amount,
        credit: entry.minorUnits > 0, day: period(for: entry.date), stored: entry)
    } ?? examples
    return entries.filter { entry in
      (!sharedOnly || entry.member == .vacaciones)
        && (bankID == nil || bankID == entry.bankID)
        && (memberFilter.isEmpty || memberFilter == entry.bankID)
        && (typeFilter == .all || (
          entry.stored?.kind != .correction && (typeFilter == .credit) == entry.credit))
        && (periodFilter == .all || periodFilter == entry.day)
    }
  }

  private func author(for entry: HistoryExample) -> String {
    if let stored = entry.stored { return stored.fromMember ? entry.bankName : "Administrador" }
    return entry.credit || entry.member != .xavier ? "Fernando" : "Xavier"
  }

  private func period(for date: Date) -> HistoryPeriodFilter {
    if Calendar.current.isDateInToday(date) { return .today }
    if Calendar.current.isDateInYesterday(date) { return .yesterday }
    return .earlier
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
        if !sharedOnly && bankID == nil {
          Picker("Alcancía", selection: $memberFilter) {
            Text("Todos").tag("")
            if let workspace {
              ForEach(workspace.historyBanks) { bank in
                if bank.shared { Label(bank.name, systemImage: "person.2.fill").tag(bank.id) }
                else { Text(bank.name).tag(bank.id) }
              }
            } else {
              Text("Xavier").tag("Xavier")
              Text("Josefina").tag("Josefina")
              Label("Vacaciones", systemImage: "person.2.fill").tag("Vacaciones")
            }
          }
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
          if workspace != nil {
            Text("Anteriores").tag(HistoryPeriodFilter.earlier)
          }
        }
        Button("Limpiar filtros") {
          memberFilter = bankID ?? ""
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
        ForEach([HistoryPeriodFilter.today, .yesterday, .earlier], id: \.self) { day in
          let entries = filteredExamples.filter { $0.day == day }
          if !entries.isEmpty {
            Section(workspace == nil ? "\(day.rawValue) · ejemplos" : day.rawValue) {
              ForEach(entries) { entry in
                if sharedOnly || readOnly {
                  FamilyHistoryRow(
                    member: entry.member, bankName: entry.bankName, title: entry.title, amount: entry.amount,
                    credit: entry.credit, stored: entry.stored
                  )
                } else {
                  NavigationLink {
                    MovementDetailView(
                      member: entry.member, title: entry.title, amount: entry.amount,
                      date: entry.stored.map {
                        $0.date == .distantPast ? "Fecha no registrada"
                          : $0.date.formatted(date: .abbreviated, time: .omitted)
                      } ?? entry.day.rawValue,
                      author: author(for: entry),
                      credit: entry.credit,
                      stored: entry.stored
                    )
                    .environment(\.movementWorkspace, workspace)
                  } label: {
                    FamilyHistoryRow(
                      member: entry.member, bankName: entry.bankName, title: entry.title, amount: entry.amount,
                      credit: entry.credit, stored: entry.stored
                    )
                  }
                  .accessibilityHint("Abre el detalle del movimiento")
                }
              }
            }
          }
        }
      }
      if workspace == nil {
        Section {
          Text("Estos movimientos son ejemplos y no representan un historial guardado.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Movimientos de la familia")
    .navigationBarTitleDisplayMode(.inline)
  }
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
  case earlier = "Anteriores"
}

private struct HistoryExample: Identifiable {
  let id: String
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let credit: Bool
  let day: HistoryPeriodFilter
  var stored: MovementWorkspace.Entry?

  var bankID: String { stored?.bankID ?? member.name }
  var bankName: String { stored?.bankName ?? member.name }
}

private struct FamilyHistoryRow: View {
  let member: ExamplePiggyBank
  let bankName: String
  let title: String
  let amount: String
  let credit: Bool
  let stored: MovementWorkspace.Entry?
  @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey

  @ViewBuilder
  private var avatar: some View {
    if stored?.isOwnerBank == true, let profilePhotoStorageKey {
      ProfileAvatar(storageKey: profilePhotoStorageKey, defaultAsset: "Avatar")
    } else if let data = stored?.portrait, let photo = UIImage(data: data) {
      Image(uiImage: photo).resizable().scaledToFill()
    } else if stored != nil {
      Image(systemName: "person.crop.circle.fill").resizable().scaledToFit()
    } else {
      Image(member.avatar).resizable().scaledToFit()
    }
  }

  var body: some View {
    HStack(spacing: 12) {
      if member == .vacaciones {
        Image(systemName: "sun.max.fill")
          .foregroundStyle(.orange)
          .frame(width: 44, height: 44)
          .background(Color.yellow.opacity(0.15), in: Circle())
          .accessibilityHidden(true)
      } else {
        avatar
          .frame(width: 44, height: 44)
          .background(Color.purple.opacity(0.13), in: Circle())
          .clipShape(Circle())
          .accessibilityHidden(true)
      }
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        HStack(spacing: 4) {
          Text(bankName).font(.subheadline).foregroundStyle(.secondary)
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
