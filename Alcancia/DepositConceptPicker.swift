import SwiftUI

enum DepositConcepts {
  static let weekly = "Mesada semanal"
  static let defaults = [
    "Regalo de abuelos",
    "Regalo de cumpleaños",
    "Premio por un buen trabajo",
    "Aporte familiar",
  ]

  static func custom(from data: Data?) -> [String] {
    data.flatMap { try? JSONDecoder().decode([String].self, from: $0) } ?? defaults
  }
}

private struct DepositConceptsKey: EnvironmentKey {
  static let defaultValue: String? = nil
}

extension EnvironmentValues {
  var depositConceptsKey: String? {
    get { self[DepositConceptsKey.self] }
    set { self[DepositConceptsKey.self] = newValue }
  }
}

struct DepositConceptPicker: View {
  @Environment(\.depositConceptsKey) private var storageKey
  @Binding var selection: String

  var body: some View {
    if let storageKey {
      StoredDepositConceptPicker(selection: $selection, storageKey: storageKey)
    } else {
      DepositConceptOptions(selection: $selection, options: DepositConcepts.defaults)
    }
  }

}

private struct StoredDepositConceptPicker: View {
  @Binding var selection: String
  @AppStorage private var saved: Data?

  init(selection: Binding<String>, storageKey: String) {
    _selection = selection
    _saved = AppStorage(storageKey)
  }

  var body: some View {
    DepositConceptOptions(selection: $selection, options: DepositConcepts.custom(from: saved))
  }
}

private struct DepositConceptOptions: View {
  @Binding var selection: String
  let options: [String]

  var body: some View {
    let concepts = [DepositConcepts.weekly] + options
    Picker("Concepto", selection: $selection) {
      if !concepts.contains(selection) {
        Text(selection).tag(selection)
      }
      ForEach(concepts, id: \.self) { concept in
        Text(concept).tag(concept)
      }
    }
  }
}

struct DepositConceptsEditor: View {
  @Environment(\.dismiss) private var dismiss
  @AppStorage private var saved: Data?
  @State private var draft = ""

  init(storageKey: String) {
    _saved = AppStorage(storageKey)
  }

  private var concepts: [String] { DepositConcepts.custom(from: saved) }
  private var name: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }
  private var canAdd: Bool {
    (1...120).contains(name.count) && name.rangeOfCharacter(from: .newlines) == nil
      && !([DepositConcepts.weekly] + concepts).contains {
        $0.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
      }
  }

  var body: some View {
    Form {
      Section {
        Label(DepositConcepts.weekly, systemImage: "lock")
        ForEach(concepts, id: \.self) { concept in
          Text(concept)
            .swipeActions {
              Button("Eliminar", role: .destructive) {
                save(concepts.filter { $0 != concept })
              }
            }
        }
      } header: {
        Text("Conceptos disponibles")
      } footer: {
        Text("Desliza un concepto hacia la izquierda para quitarlo. Los depósitos anteriores conservan su descripción.")
      }
      Section("Nuevo concepto") {
        TextField("Nombre del concepto", text: $draft)
        Button {
          guard canAdd else { return }
          save(concepts + [name])
          dismiss()
        } label: {
          Label("Agregar concepto", systemImage: "plus")
        }
        .buttonStyle(PrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(!canAdd)
      }
    }
    .scrollContentBackground(.hidden)
    .background(Palette.background.ignoresSafeArea())
    .tint(Palette.ink)
    .navigationTitle("Conceptos de depósito")
    .navigationBarTitleDisplayMode(.inline)
  }

  private func save(_ concepts: [String]) {
    saved = try? JSONEncoder().encode(concepts)
  }
}
