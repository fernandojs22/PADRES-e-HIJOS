import SwiftUI

struct SavingsGoalsView: View {
  var administrator = false
  @State private var selectedBank = "Xavier"
  private let ink = Color(red: 0.13, green: 0.10, blue: 0.31)

  private var exampleGoal: SavingsGoalExample? {
    guard administrator else { return .skates }
    switch selectedBank {
    case "Xavier": return .skates
    case "Josefina": return .trip
    case "Vacaciones": return .familyTrip
    default: return nil
    }
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 20) {
        Text(administrator ? "Metas de ahorro" : "Mis metas")
          .font(.largeTitle.bold())
          .accessibilityAddTraits(.isHeader)
        Text("Cada paso te acerca a lo que quieres lograr.")
          .foregroundStyle(.secondary)

        if administrator {
          HStack {
            Text("Alcancía").font(.headline)
            Spacer()
            Picker("Alcancía", selection: $selectedBank) {
              Text("Fernando").tag("Fernando")
              Text("Xavier").tag("Xavier")
              Text("Josefina").tag("Josefina")
              Label("Vacaciones", systemImage: "person.2.fill").tag("Vacaciones")
            }
            .accessibilityValue(
              selectedBank == "Vacaciones" ? "Vacaciones, compartida" : selectedBank
            )
            .fixedSize(horizontal: true, vertical: false)
          }
          .padding(16)
          .background(.white, in: RoundedRectangle(cornerRadius: 18))
        }

        NavigationLink {
          CreateGoalExampleView(piggyBankName: administrator ? selectedBank : nil)
        } label: {
          Label(administrator ? "Crear una meta" : "Crear mi meta", systemImage: "plus.circle.fill")
            .font(.headline)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(18)
            .background(ink, in: RoundedRectangle(cornerRadius: 18))
        }

        if let goal = exampleGoal {
          Text("En camino")
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
          VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 14) {
              if goal.name == "Patines" {
                Image("Skate")
                  .resizable()
                  .scaledToFit()
                  .frame(width: 68, height: 68)
                  .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                  .accessibilityHidden(true)
              } else {
                Image(systemName: "star.fill")
                  .font(.title)
                  .foregroundStyle(.orange)
                  .frame(width: 68, height: 68)
                  .background(Color.yellow.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                  .accessibilityHidden(true)
              }
              VStack(alignment: .leading, spacing: 5) {
                HStack {
                  Text(goal.name).font(.headline)
                  if goal.shared { SharedPiggyBankBadge() }
                }
                Text("$ \(goal.available) de $ \(goal.target)")
                  .font(.subheadline)
                  .foregroundStyle(.secondary)
              }
            }
            ProgressView(value: goal.progress)
              .tint(Color(red: 0.04, green: 0.55, blue: 0.30))
              .accessibilityLabel("Progreso de \(goal.name)")
            Text("Te faltan $ \(goal.remaining)")
              .font(.subheadline)
              .foregroundStyle(.secondary)
            NavigationLink {
              GoalDetailExampleView(goal: goal)
            } label: {
              Label(administrator ? "Ver la meta" : "Ver mi meta", systemImage: "info.circle")
                .font(.headline)
                .padding(.top, 4)
            }
            NavigationLink {
              WeeklySavingsExampleView(goal: goal)
            } label: {
              Label("Ver cuánto ahorrar", systemImage: "calendar")
                .font(.headline)
                .padding(.top, 4)
            }
          }
          .padding(18)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(.white, in: RoundedRectangle(cornerRadius: 20))
        } else {
          Label("Esta alcancía no tiene metas de ejemplo.", systemImage: "star")
            .foregroundStyle(.secondary)
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white, in: RoundedRectangle(cornerRadius: 20))
        }

        if !administrator || selectedBank == "Xavier" {
          Text("Completadas")
            .font(.title2.bold())
            .accessibilityAddTraits(.isHeader)
          HStack(spacing: 14) {
            Image(systemName: "checkmark.seal.fill")
              .font(.title)
              .foregroundStyle(.green)
              .frame(width: 54, height: 54)
              .background(Color.green.opacity(0.12), in: Circle())
              .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
              Text("Libro de aventuras").font(.headline)
              Text("Meta completada · $ 300")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
          }
          .padding(18)
          .frame(maxWidth: .infinity, alignment: .leading)
          .background(.white, in: RoundedRectangle(cornerRadius: 20))
        }

        Text("Metas de ejemplo. Las metas no reservan dinero ni modifican tu saldo.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
      .frame(maxWidth: 600, alignment: .leading)
      .padding(20)
    }
    .background(Color(red: 0.99, green: 0.97, blue: 0.95).ignoresSafeArea())
    .foregroundStyle(ink)
    .navigationTitle("Metas")
    .navigationBarTitleDisplayMode(.inline)
  }
}

struct SavingsGoalsView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { SavingsGoalsView() }
  }
}
