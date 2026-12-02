import SwiftUI

struct GoalDetailExampleView: View {
  @State private var name: String
  @State private var target: Int
  @State private var date = Calendar.current.date(
    from: DateComponents(year: 2027, month: 2, day: 8))!
  @State private var showingEdit = false
  @State private var showingConfirmation = false
  @Environment(\.dismiss) private var dismiss
  private let available: Int
  private let shared: Bool

  init(goal: SavingsGoalExample = .skates) {
    _name = State(initialValue: goal.name)
    _target = State(initialValue: goal.target)
    available = goal.available
    shared = goal.shared
  }

  var body: some View {
    Form {
      Section {
        Label {
          VStack(alignment: .leading, spacing: 5) {
            HStack {
              Text(name).font(.title2.bold())
              if shared { SharedPiggyBankBadge() }
            }
            Text("Meta de ejemplo").foregroundStyle(.secondary)
          }
        } icon: {
          Image(systemName: "star.fill")
            .foregroundStyle(.orange)
            .padding(12)
            .background(Color.yellow.opacity(0.16), in: Circle())
        }
      }
      Section("Tu progreso") {
        LabeledContent("Objetivo", value: "$ \(target)")
        LabeledContent("Disponible", value: "$ \(available)")
        LabeledContent("Te falta", value: "$ \(max(0, target - available))")
        ProgressView(value: min(Double(available) / Double(target), 1))
          .tint(.green)
          .accessibilityLabel("Progreso de la meta")
        LabeledContent("Fecha deseada") {
          Text(date, format: .dateTime.day().month(.wide).year())
        }
      }
      Section {
        Button {
          showingEdit = true
        } label: {
          Label("Editar meta", systemImage: "pencil")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        Button {
          showingConfirmation = true
        } label: {
          Label("Completar meta", systemImage: "checkmark.seal.fill")
            .font(.headline)
            .frame(maxWidth: .infinity)
        }
        .disabled(available < target)
        if available < target {
          Text("Podrás completar esta meta cuando el disponible alcance el objetivo.")
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        Text("Los cambios son temporales. Esta meta no reserva dinero ni modifica tu saldo.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Color(red: 0.99, green: 0.97, blue: 0.95))
    .tint(Color(red: 0.13, green: 0.10, blue: 0.31))
    .navigationTitle("Detalle de meta")
    .navigationBarTitleDisplayMode(.inline)
    .alert("¡Alcanzaste tu meta!", isPresented: $showingConfirmation) {
      Button("Cancelar", role: .cancel) {}
      Button("Completar meta") { dismiss() }
    } message: {
      Text("¡Felicidades! Completarla no descontará dinero. Es un ejemplo y no se guardará.")
    }
    .sheet(isPresented: $showingEdit) {
      NavigationStack {
        EditGoalExampleView(name: $name, target: $target, date: $date)
      }
    }
  }
}

private struct EditGoalExampleView: View {
  @Binding var name: String
  @Binding var target: Int
  @Binding var date: Date
  @Environment(\.dismiss) private var dismiss
  @State private var draftName = ""
  @State private var draftTarget = ""
  @State private var draftDate = Date()
  @State private var showingNotice = false

  private var validTarget: Int? {
    guard let value = Int(draftTarget), value > 0, value <= 100_000_000 else { return nil }
    return value
  }

  var body: some View {
    Form {
      Section("Datos de la meta") {
        TextField("Nombre de la meta", text: $draftName)
        TextField("Monto objetivo", text: $draftTarget)
          .keyboardType(.numberPad)
          .onChange(of: draftTarget) { _, value in
            draftTarget = String(value.filter { ("0"..."9").contains($0) }.prefix(9))
          }
        DatePicker("Fecha deseada", selection: $draftDate, displayedComponents: .date)
      }
      Section {
        Button("Aplicar ejemplo") { showingNotice = true }
          .disabled(
            validTarget == nil || draftName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        Text("Los cambios solo se mostrarán mientras visites el detalle; no se guardan.")
          .font(.footnote)
          .foregroundStyle(.secondary)
      }
    }
    .navigationTitle("Editar meta")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .cancellationAction) {
        Button("Cancelar") { dismiss() }
      }
    }
    .onAppear {
      draftName = name
      draftTarget = String(target)
      draftDate = date
    }
    .alert("Cambios de ejemplo", isPresented: $showingNotice) {
      Button("Entendido") {
        guard let value = validTarget else { return }
        name = draftName.trimmingCharacters(in: .whitespacesAndNewlines)
        target = value
        date = draftDate
        dismiss()
      }
    } message: {
      Text("Los cambios se mostrarán temporalmente en el detalle. No se guardarán.")
    }
  }
}
