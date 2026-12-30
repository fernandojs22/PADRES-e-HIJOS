// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI

struct ClassicDepositConceptPicker: View {
  @Environment(\.depositConceptsKey) private var storageKey
  @Binding var selection: String

  var body: some View {
    if let storageKey {
      ClassicStoredDepositConceptPicker(selection: $selection, storageKey: storageKey)
    } else {
      ClassicDepositConceptOptions(selection: $selection, options: DepositConcepts.defaults)
    }
  }

}

private struct ClassicStoredDepositConceptPicker: View {
  @Binding var selection: String
  @AppStorage private var saved: Data?

  init(selection: Binding<String>, storageKey: String) {
    _selection = selection
    _saved = AppStorage(storageKey)
  }

  var body: some View {
    ClassicDepositConceptOptions(selection: $selection, options: DepositConcepts.custom(from: saved))
  }
}

private struct ClassicDepositConceptOptions: View {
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

struct ClassicDepositConceptsEditor: View {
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
        .buttonStyle(ClassicPrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(!canAdd)
      }
    }
    .scrollContentBackground(.hidden)
    .background(ClassicPalette.background.ignoresSafeArea())
    .tint(ClassicPalette.ink)
    .navigationTitle("Conceptos de depósito")
    .navigationBarTitleDisplayMode(.inline)
  }

  private func save(_ concepts: [String]) {
    saved = try? JSONEncoder().encode(concepts)
  }
}
