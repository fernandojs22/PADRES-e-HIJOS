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
  var bankAvatar: BankAvatar {
    self == .vacaciones ? .shared(symbol: "sun.max.fill", photo: nil) : .asset(avatar)
  }
  var balance: String {
    switch self {
    case .xavier: "$ 420"
    case .vacaciones: "$ 900"
    case .fernando, .josefina: "$ 650"
    }
  }
}

struct PiggyBankDetailView: View {
  @Environment(\.movementWorkspace) private var workspace
  let member: ExamplePiggyBank
  var cotitularDeposit: ((UUID, String, String, Date) async throws -> Void)? = nil

  private var bank: BankPresentation {
    BankPresentation(
      id: member.name,
      name: workspace == nil ? member.name : AppLanguage.text("Alcancía vinculada"),
      balance: workspace.map { MovementWorkspace.amount($0.balance(for: member)) }
        ?? member.balance,
      shared: false, avatar: member.bankAvatar, tint: .mint)
  }

  var body: some View {
    BankDetailScreen(
      bank: bank, entries: workspace?.entries(for: member) ?? [], readOnly: false
    ) {
      Text(workspace == nil
        ? "Datos de ejemplo: esta alcancía y sus movimientos no se guardan todavía."
        : "Los movimientos ficticios se guardan en este dispositivo.")
        .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
    } actions: {
      if let cotitularDeposit {
        NavigationLink {
          AddMoneyView(bankName: "Mi alcancía", submit: cotitularDeposit)
        } label: {
          MovementActionLabel.deposit
        }
        .buttonStyle(DreamPressStyle())
      }
    } extras: {
      EmptyView()
    } goals: {
      PiggyBankGoalsSection(
        bank: member.name, editable: true, example: member == .xavier ? .skates : .trip)
    } history: {
      FamilyHistoryView(member: member).environment(\.movementWorkspace, workspace)
    } footer: {
      EmptyView()
    }
  }
}

struct PiggyBankDetailView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { PiggyBankDetailView(member: .xavier) }
  }
}
