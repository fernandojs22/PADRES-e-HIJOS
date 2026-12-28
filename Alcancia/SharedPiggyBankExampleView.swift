import SwiftUI
import UIKit

struct SharedPiggyBankAvatar: View {
  let symbol: String
  let photo: Data?
  let size: CGFloat

  var body: some View {
    Group {
      if let photo, let image = UIImage(data: photo) {
        Image(uiImage: image).resizable().scaledToFill()
      } else {
        Image(systemName: symbol)
          .font(.system(size: size * 0.38, weight: .semibold))
          .foregroundStyle(.orange)
      }
    }
    .frame(width: size, height: size)
    .background(Color.yellow.opacity(0.15), in: Circle())
    .clipShape(Circle())
    .accessibilityHidden(true)
  }
}

struct SharedPiggyBankExampleView: View {
  @Environment(\.movementWorkspace) private var workspace
  let administrator: Bool

  var body: some View {
    let bank = ExamplePiggyBank.vacaciones
    BankDetailScreen(
      bank: BankPresentation(
        id: bank.name, name: bank.name,
        balance: workspace.map { MovementWorkspace.amount($0.balance(for: bank)) } ?? bank.balance,
        shared: true, avatar: bank.bankAvatar, tint: .sun),
      entries: workspace?.entries(for: bank) ?? [], readOnly: !administrator
    ) {
      Text(workspace == nil ? "Ejemplo: los datos no se guardan ni se comparten todavía."
        : "Los movimientos ficticios se guardan en este dispositivo.")
        .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
    } actions: {
      if administrator {
        DreamPair {
          NavigationLink {
            AddMoneyView(initialPiggyBank: bank.name).environment(\.movementWorkspace, workspace)
          } label: {
            MovementActionLabel.deposit
          }
          NavigationLink {
            RegisterExpenseView(initialPiggyBank: bank.name)
              .environment(\.movementWorkspace, workspace)
          } label: {
            MovementActionLabel.expense
          }
        }
        .buttonStyle(DreamPressStyle())
      }
    } extras: {
      EmptyView()
    } goals: {
      PiggyBankGoalsSection(bank: bank.name, editable: administrator, example: .familyTrip)
    } history: {
      FamilyHistoryView(member: .vacaciones, sharedOnly: !administrator)
        .environment(\.movementWorkspace, workspace)
    } footer: {
      EmptyView()
    }
  }
}
