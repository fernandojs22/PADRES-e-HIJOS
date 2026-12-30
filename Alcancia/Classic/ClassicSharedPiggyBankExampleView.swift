// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI
import UIKit

struct ClassicSharedPiggyBankBadge: View {
  var body: some View {
    Image(systemName: "person.2.fill")
      .font(.caption.weight(.semibold))
      .foregroundStyle(Color(red: 0.13, green: 0.10, blue: 0.31))
      .padding(7)
      .background(Color.blue.opacity(0.12), in: Circle())
      .accessibilityLabel("Alcancía compartida")
  }
}

struct ClassicSharedPiggyBankExampleLink: View {
  @Environment(\.movementWorkspace) private var workspace
  let administrator: Bool

  var body: some View {
    NavigationLink {
      ClassicSharedPiggyBankExampleView(administrator: administrator)
        .environment(\.movementWorkspace, workspace)
    } label: {
      ClassicSharedPiggyBankCard(
        name: "Vacaciones",
        balance: workspace.map { MovementWorkspace.amount($0.balance(for: .vacaciones)) } ?? "$ 900")
    }
    .buttonStyle(.plain)
    .accessibilityHint("Abre el detalle de esta alcancía")
  }
}

struct ClassicSharedPiggyBankAvatar: View {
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

struct ClassicSharedPiggyBankCard: View {
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize
  let name: String
  let balance: String
  var symbol = "sun.max.fill"
  var photo: Data? = nil

  var body: some View {
    let stacked = dynamicTypeSize.isAccessibilitySize
    let layout = stacked
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    layout {
      ClassicSharedPiggyBankAvatar(symbol: symbol, photo: photo, size: 90)
      VStack(alignment: .leading, spacing: 5) {
        Text(name)
          .font(.title2.bold())
          .lineLimit(stacked ? nil : 1)
          .minimumScaleFactor(0.75)
        Text("Disponible").font(.subheadline).foregroundStyle(.secondary)
        Text(balance)
          .font(.title.bold()).foregroundStyle(.green)
          .lineLimit(1).minimumScaleFactor(0.55)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(18)
    .background(.white, in: RoundedRectangle(cornerRadius: 22))
    .overlay(alignment: .topTrailing) {
      ClassicSharedPiggyBankBadge()
        .padding(8)
        .scaleEffect(0.75, anchor: .topTrailing)
    }
  }
}

struct ClassicSharedPiggyBankExampleView: View {
  @Environment(\.movementWorkspace) private var workspace
  let administrator: Bool

  var body: some View {
    Form {
      Section {
        HStack {
          VStack(alignment: .leading, spacing: 5) {
            Text("Vacaciones").font(.title2.bold())
            Text("Disponible").font(.subheadline).foregroundStyle(.secondary)
            Text(workspace.map { MovementWorkspace.amount($0.balance(for: .vacaciones)) } ?? "$ 900")
              .font(.title.bold()).foregroundStyle(.green)
          }
          Spacer()
          ClassicSharedPiggyBankBadge()
        }
      }
      ClassicPiggyBankGoalsSection(bank: "Vacaciones", editable: administrator, example: .familyTrip)
      if administrator {
        Section("Integrantes con acceso") {
          Label("Xavier", systemImage: "person.circle")
          Label("Josefina", systemImage: "person.circle")
        }
        Section(workspace == nil ? "Acciones de ejemplo" : "Acciones") {
          NavigationLink {
            ClassicAddMoneyView(initialPiggyBank: "Vacaciones").environment(\.movementWorkspace, workspace)
          } label: {
            ClassicMovementActionLabel.deposit
          }
          .buttonStyle(.plain)
          .listRowBackground(Color.clear)
          NavigationLink {
            ClassicRegisterExpenseView(initialPiggyBank: "Vacaciones")
              .environment(\.movementWorkspace, workspace)
          } label: {
            ClassicMovementActionLabel.expense
          }
          .buttonStyle(.plain)
          .listRowBackground(Color.clear)
        }
      }
      Section(workspace == nil ? "Movimientos de ejemplo" : "Movimientos") {
        if let workspace {
          let entries = workspace.entries(for: .vacaciones)
          if entries.isEmpty { Text("Todavía no hay movimientos.") }
          ForEach(Array(entries.prefix(2))) { entry in
            LabeledContent(entry.concept, value: entry.amount)
          }
        } else {
          LabeledContent("Aporte familiar", value: "+ $ 1,000")
          LabeledContent("Gasto registrado", value: "− $ 100")
        }
        NavigationLink {
          ClassicFamilyHistoryView(member: .vacaciones, sharedOnly: !administrator)
            .environment(\.movementWorkspace, workspace)
        } label: {
          Label("Ver movimientos de Vacaciones", systemImage: "clock.arrow.circlepath")
        }
      }
      Section {
        Text(workspace == nil ? "Ejemplo: los datos no se guardan ni se comparten todavía."
          : "Los movimientos ficticios se guardan en este dispositivo.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Detalle de alcancía")
    .navigationBarTitleDisplayMode(.inline)
  }
}
