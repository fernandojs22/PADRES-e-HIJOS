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
  let administrator: Bool

  var body: some View {
    NavigationLink {
      SharedPiggyBankExampleView(administrator: administrator)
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
          Text("$ 900").font(.title.bold()).foregroundStyle(.green)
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
  let administrator: Bool

  var body: some View {
    Form {
      Section {
        HStack {
          VStack(alignment: .leading, spacing: 5) {
            Text("Vacaciones").font(.title2.bold())
            Text("Disponible").font(.subheadline).foregroundStyle(.secondary)
            Text("$ 900").font(.title.bold()).foregroundStyle(.green)
          }
          Spacer()
          SharedPiggyBankBadge()
        }
      }
      Section("Meta de ahorro") {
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
            Label("Ver detalle de la meta", systemImage: "info.circle")
          }
          NavigationLink {
            WeeklySavingsExampleView(goal: .familyTrip)
          } label: {
            Label("Ver plan semanal", systemImage: "calendar")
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
        Section("Acciones de ejemplo") {
          NavigationLink("Agregar dinero") { AddMoneyView(initialPiggyBank: "Vacaciones") }
          NavigationLink("Registrar gasto") { RegisterExpenseView(initialPiggyBank: "Vacaciones") }
        }
      }
      Section("Movimientos de ejemplo") {
        LabeledContent("Aporte familiar", value: "+ $ 1,000")
        LabeledContent("Gasto registrado", value: "− $ 100")
        NavigationLink {
          FamilyHistoryView(member: .vacaciones, sharedOnly: !administrator)
        } label: {
          Label("Ver historial de Vacaciones", systemImage: "clock.arrow.circlepath")
        }
      }
      Section {
        Text("Ejemplo: los datos no se guardan ni se comparten todavía.")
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
