// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import Foundation
import SwiftUI
import UIKit

struct ClassicFamilyHistoryView: View {
  @Environment(\.movementWorkspace) private var workspace
  @State private var memberFilter: String
  @State private var typeFilter: ClassicHistoryTypeFilter = .all
  @State private var periodFilter: ClassicHistoryPeriodFilter = .all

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

  private let examples: [ClassicHistoryExample] = [
    ClassicHistoryExample(
      id: "1", member: .xavier, title: "Mesada semanal", amount: "+ $ 150", credit: true, day: .today),
    ClassicHistoryExample(
      id: "2", member: .josefina, title: "Aporte familiar", amount: "+ $ 200", credit: true,
      day: .today),
    ClassicHistoryExample(
      id: "3", member: .xavier, title: "Gasto manual", amount: "− $ 80", credit: false,
      day: .yesterday),
    ClassicHistoryExample(
      id: "4", member: .josefina, title: "Gasto registrado", amount: "− $ 80", credit: false,
      day: .yesterday),
    ClassicHistoryExample(
      id: "5", member: .vacaciones, title: "Aporte familiar", amount: "+ $ 1,000", credit: true,
      day: .today),
    ClassicHistoryExample(
      id: "6", member: .vacaciones, title: "Gasto registrado", amount: "− $ 100", credit: false,
      day: .yesterday),
  ]

  private var filteredExamples: [ClassicHistoryExample] {
    let entries = workspace?.historyEntries.map { entry in
      ClassicHistoryExample(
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

  private func author(for entry: ClassicHistoryExample) -> String {
    return entry.credit || entry.member != .xavier ? "Fernando" : "Xavier"
  }

  private func period(for date: Date) -> ClassicHistoryPeriodFilter {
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
          Text("Todos").tag(ClassicHistoryTypeFilter.all)
          Text("Depósitos").tag(ClassicHistoryTypeFilter.credit)
          Text("Gastos").tag(ClassicHistoryTypeFilter.expense)
        }
        Picker("Período", selection: $periodFilter) {
          Text("Todos").tag(ClassicHistoryPeriodFilter.all)
          Text("Hoy").tag(ClassicHistoryPeriodFilter.today)
          Text("Ayer").tag(ClassicHistoryPeriodFilter.yesterday)
          if workspace != nil {
            Text("Anteriores").tag(ClassicHistoryPeriodFilter.earlier)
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
          Text("Elige otra combinación o limpia los filtros.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
      } else {
        ForEach([ClassicHistoryPeriodFilter.today, .yesterday, .earlier], id: \.self) { day in
          let entries = filteredExamples.filter { $0.day == day }
          if !entries.isEmpty {
            Section(workspace == nil ? "\(day.rawValue) · ejemplos" : day.rawValue) {
              ForEach(entries) { entry in
                if entry.stored == nil && (sharedOnly || readOnly) {
                  ClassicFamilyHistoryRow(
                    member: entry.member, bankName: entry.bankName, title: entry.title, amount: entry.amount,
                    credit: entry.credit, stored: entry.stored
                  )
                } else {
                  NavigationLink {
                    Group {
                      if let stored = entry.stored {
                        ClassicMovementDetailView(entry: stored, readOnly: readOnly || sharedOnly)
                      } else {
                        ClassicMovementDetailView(
                          member: entry.member, title: entry.title, amount: entry.amount,
                          date: entry.day.rawValue, author: author(for: entry), credit: entry.credit)
                      }
                    }
                    .environment(\.movementWorkspace, workspace)
                  } label: {
                    ClassicFamilyHistoryRow(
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

private enum ClassicHistoryTypeFilter {
  case all
  case credit
  case expense
}

private enum ClassicHistoryPeriodFilter: String {
  case all = "Todos"
  case today = "Hoy"
  case yesterday = "Ayer"
  case earlier = "Anteriores"
}

private struct ClassicHistoryExample: Identifiable {
  let id: String
  let member: ExamplePiggyBank
  let title: String
  let amount: String
  let credit: Bool
  let day: ClassicHistoryPeriodFilter
  var stored: MovementWorkspace.Entry?

  var bankID: String { stored?.bankID ?? member.name }
  var bankName: String { stored?.bankName ?? member.name }
}

private struct ClassicFamilyHistoryRow: View {
  let member: ExamplePiggyBank
  let bankName: String
  let title: String
  let amount: String
  let credit: Bool
  let stored: MovementWorkspace.Entry?
  private static var shortDate: DateFormatter {
    let formatter = DateFormatter()
    formatter.locale = AppLanguage.currentLocale
    formatter.dateFormat = "dd-MMM-yy"
    return formatter
  }
  @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey

  @ViewBuilder
  private var avatar: some View {
    if let asset = stored?.localProfileAsset, let profilePhotoStorageKey {
      ClassicProfileAvatar(storageKey: profilePhotoStorageKey, defaultAsset: asset)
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
        ClassicSharedPiggyBankAvatar(
          symbol: stored?.bankSymbol ?? "sun.max.fill", photo: stored?.portrait, size: 44)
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
          if member == .vacaciones { ClassicSharedPiggyBankBadge() }
        }
      }
      Spacer(minLength: 8)
      VStack(alignment: .trailing, spacing: 4) {
        HStack(spacing: 4) {
          if stored?.isPending == true { ClassicPendingMovementIcon() }
          Text(amount)
            .font(.headline)
            .foregroundStyle(credit ? Color(red: 0.04, green: 0.55, blue: 0.30) : .primary)
            .multilineTextAlignment(.trailing)
        }
        if let date = stored?.date {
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
