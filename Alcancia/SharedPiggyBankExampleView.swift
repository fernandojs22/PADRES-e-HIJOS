import SwiftUI

struct SharedPiggyBankBadge: View {
  var body: some View {
    Image(systemName: "person.2.fill")
      .font(.caption.weight(.semibold))
      .foregroundStyle(Color(red: 0.13, green: 0.10, blue: 0.31))
      .padding(7)
      .background(Color.blue.opacity(0.12), in: Circle())
      .accessibilityLabel("Alcancía compartida")
  }
}

struct SharedPiggyBankExampleLink: View {
  @Environment(\.movementWorkspace) private var workspace
  let administrator: Bool

  var body: some View {
    NavigationLink {
      SharedPiggyBankExampleView(administrator: administrator)
        .environment(\.movementWorkspace, workspace)
    } label: {
      HStack(alignment: .top, spacing: 12) {
        Image(systemName: "sun.max.fill")
          .font(.title)
          .foregroundStyle(.orange)
          .frame(width: 90, height: 90)
          .background(Color.yellow.opacity(0.15), in: Circle())
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 5) {
          Text("Vacaciones")
            .font(.title2.bold())
            .lineLimit(1)
            .minimumScaleFactor(0.75)
          Text("Disponible").font(.subheadline).foregroundStyle(.secondary)
          Text(workspace.map { MovementWorkspace.amount($0.balance(for: .vacaciones)) } ?? "$ 900")
            .font(.title.bold()).foregroundStyle(.green)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(18)
      .background(.white, in: RoundedRectangle(cornerRadius: 22))
      .overlay(alignment: .topTrailing) {
        SharedPiggyBankBadge()
          .padding(8)
          .scaleEffect(0.75, anchor: .topTrailing)
      }
    }
    .buttonStyle(.plain)
    .accessibilityHint("Abre el detalle de esta alcancía")
  }
}

struct SharedPiggyBankExampleView: View {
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
          SharedPiggyBankBadge()
        }
      }
      Section(workspace == nil ? "Meta de ahorro" : "Meta de ahorro de ejemplo") {
        Label("Viaje familiar", systemImage: "star.circle.fill")
          .font(.headline)
        Text("$ 900 de $ 3,000")
          .font(.subheadline)
          .foregroundStyle(.secondary)
        ProgressView(value: 0.30)
          .tint(.green)
          .accessibilityLabel("Progreso de la meta")
          .accessibilityValue("30 por ciento")
        if administrator {
          NavigationLink {
            GoalDetailExampleView(goal: .familyTrip)
          } label: {
            Label("Ver la meta", systemImage: "info.circle")
          }
          NavigationLink {
            WeeklySavingsExampleView(goal: .familyTrip)
          } label: {
            Label("Ver cuánto ahorrar", systemImage: "calendar")
          }
          NavigationLink {
            CreateGoalExampleView(piggyBankName: "Vacaciones")
          } label: {
            Label("Crear una meta", systemImage: "plus.circle")
          }
        }
        Text("Las metas son informativas y no reservan dinero.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      if administrator {
        Section("Integrantes con acceso") {
          Label("Xavier", systemImage: "person.circle")
          Label("Josefina", systemImage: "person.circle")
        }
        Section(workspace == nil ? "Acciones de ejemplo" : "Acciones") {
          NavigationLink("Poner dinero") {
            AddMoneyView(initialPiggyBank: "Vacaciones").environment(\.movementWorkspace, workspace)
          }
          NavigationLink("Anotar un gasto") {
            RegisterExpenseView(initialPiggyBank: "Vacaciones")
              .environment(\.movementWorkspace, workspace)
          }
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
          FamilyHistoryView(member: .vacaciones, sharedOnly: !administrator)
            .environment(\.movementWorkspace, workspace)
        } label: {
          Label("Ver movimientos de Vacaciones", systemImage: "clock.arrow.circlepath")
        }
      }
      Section {
        Text(workspace == nil ? "Ejemplo: los datos no se guardan ni se comparten todavía."
          : "Los movimientos de prueba se guardan en este dispositivo.")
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
