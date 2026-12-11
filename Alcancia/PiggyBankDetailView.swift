import SwiftUI

enum ExamplePiggyBank: CaseIterable {
  case fernando
  case xavier
  case josefina
  case vacaciones

  var name: String {
    switch self {
    case .fernando: "Fernando"
    case .xavier: "Xavier"
    case .josefina: "Josefina"
    case .vacaciones: "Vacaciones"
    }
  }
  var avatar: String { self == .fernando ? "Avatar" : name }
  var balance: String { self == .xavier ? "$ 420" : "$ 650" }
  var symbol: String { self == .xavier ? "star.fill" : "heart.fill" }
  var goal: String { self == .xavier ? "Patines" : "Un viaje" }
  var goalAmount: String { self == .xavier ? "$ 1,200" : "$ 2,000" }
  var progress: Double { self == .xavier ? 0.35 : 0.325 }
}

struct PiggyBankDetailView: View {
  @Environment(\.movementWorkspace) private var workspace
  let member: ExamplePiggyBank
  var cotitularDeposit: ((UUID, String, String, Date) async throws -> Void)? = nil

  var body: some View {
    Form {
      Section {
        HStack(spacing: 16) {
          Image(member.avatar)
            .resizable()
            .scaledToFit()
            .frame(width: 76, height: 76)
            .background(Color.purple.opacity(0.13), in: Circle())
            .clipShape(Circle())
            .accessibilityHidden(true)
          VStack(alignment: .leading, spacing: 4) {
            Text(member.name).font(.title2.bold())
            Text("Disponible").font(.subheadline).foregroundStyle(.secondary)
            Text(workspace.map { MovementWorkspace.amount($0.balance(for: member)) } ?? member.balance)
              .font(.title.bold()).foregroundStyle(.green)
          }
          Spacer(minLength: 0)
          Image(systemName: member.symbol)
            .foregroundStyle(.blue)
            .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
      } footer: {
        Text(workspace == nil ? "Datos de ejemplo: esta alcancía y sus movimientos no se guardan todavía."
          : "Los movimientos ficticios se guardan en este dispositivo.")
      }

      PiggyBankGoalsSection(
        bank: member.name, editable: true, example: member == .xavier ? .skates : .trip)

      if let cotitularDeposit {
        Section("Acciones") {
          NavigationLink {
            AddMoneyView(bankName: "Mi alcancía", submit: cotitularDeposit)
          } label: {
            MovementActionLabel.deposit
          }
          .buttonStyle(.plain)
          .listRowBackground(Color.clear)
        }
      }

      Section(workspace == nil ? "Movimientos de ejemplo" : "Movimientos recientes") {
        if let workspace {
          let entries = workspace.entries(for: member)
          if entries.isEmpty { Text("Todavía no hay movimientos.") }
          ForEach(Array(entries.prefix(2))) { entry in
            DetailMovementRow(
              title: entry.concept,
              date: entry.date.formatted(date: .abbreviated, time: .omitted), amount: entry.amount)
          }
        } else if member == .xavier {
          DetailMovementRow(title: "Mesada semanal", date: "Hoy", amount: "+ $ 150")
          DetailMovementRow(title: "Gasto manual", date: "Ayer", amount: "− $ 80")
        } else {
          DetailMovementRow(title: "Aporte familiar", date: "Hoy", amount: "+ $ 200")
          DetailMovementRow(title: "Gasto registrado", date: "Ayer", amount: "− $ 80")
        }
        NavigationLink {
          FamilyHistoryView(member: member).environment(\.movementWorkspace, workspace)
        } label: {
          Label("Ver movimientos de \(member.name)", systemImage: "clock.arrow.circlepath")
        }
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Detalle de alcancía")
    .navigationBarTitleDisplayMode(.inline)
  }
}

private struct DetailMovementRow: View {
  let title: String
  let date: String
  let amount: String

  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: 4) {
        Text(title).font(.headline)
        Text(date).font(.subheadline).foregroundStyle(.secondary)
      }
      Spacer(minLength: 8)
      Text(amount).font(.headline)
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
  }
}

struct PiggyBankDetailView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { PiggyBankDetailView(member: .xavier) }
  }
}
