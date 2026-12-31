// Modo sencillo del administrador: pantalla anterior al diseño infantil.
import SwiftUI

struct ClassicDepositConceptPicker: View {
  @Environment(\.depositConceptsKey) private var storageKey
  @Environment(\.profilePhotoStorageKey) private var profileKey
  @Binding var selection: String

  var body: some View {
    ClassicDepositConceptOptions(
      selection: $selection,
      options: FamilyPreferenceSync.shared.concepts(profileKey: profileKey, storageKey: storageKey))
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
  let storageKey: String
  let profileKey: String
  @State private var draft = ""
  @State private var saveFailed = false

  private var concepts: [String] {
    FamilyPreferenceSync.shared.concepts(profileKey: profileKey, storageKey: storageKey)
  }
  private var name: String { draft.trimmingCharacters(in: .whitespacesAndNewlines) }
  private var canAdd: Bool {
    (1...120).contains(name.count) && name.rangeOfCharacter(from: .newlines) == nil
      && !([DepositConcepts.weekly] + concepts).contains {
        $0.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
      }
  }

  var body: some View {
    Form {
      Section("Nuevo concepto") {
        TextField("Nombre del concepto", text: $draft)
          .formKeyboard(initialFocus: true)
        Button {
          guard canAdd, save(concepts + [name]) else { return }
          dismiss()
        } label: {
          Label("Agregar concepto", systemImage: "plus")
        }
        .buttonStyle(ClassicPrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(!canAdd)
      }
      Section {
        Label(DepositConcepts.weekly, systemImage: "lock")
        ForEach(concepts, id: \.self) { concept in
          Text(concept)
            .swipeActions {
              Button("Eliminar", role: .destructive) {
                _ = save(concepts.filter { $0 != concept })
              }
            }
        }
      } header: {
        Text("Conceptos disponibles")
      } footer: {
        Text("Desliza un concepto hacia la izquierda para quitarlo. Los depósitos anteriores conservan su descripción.")
      }
    }
    .scrollContentBackground(.hidden)
    .background(ClassicPalette.background.ignoresSafeArea())
    .classicTint()
    .navigationTitle("Conceptos de depósito")
    .navigationBarTitleDisplayMode(.inline)
    .alert("No se pudieron guardar los cambios.", isPresented: $saveFailed) {
      Button("Entendido", role: .cancel) {}
    }
  }

  private func save(_ concepts: [String]) -> Bool {
    do {
      try FamilyPreferenceSync.shared.saveConcepts(concepts, profileKey: profileKey)
      return true
    } catch {
      saveFailed = true
      return false
    }
  }
}
