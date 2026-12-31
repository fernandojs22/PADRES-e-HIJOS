import SwiftUI

enum DepositConcepts {
  static let weekly = "Mesada semanal"
  static let defaults = [
    "Regalo de abuelos",
    "Regalo de cumpleaños",
    "Premio por un buen trabajo",
    "Aporte familiar",
  ]

  /// Admite los conceptos de la lista y uno escrito para este depósito.
  static func isValid(_ concept: String) -> Bool {
    let name = concept.trimmingCharacters(in: .whitespacesAndNewlines)
    return (1...120).contains(name.count) && name.rangeOfCharacter(from: .newlines) == nil
  }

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
  @Environment(\.profilePhotoStorageKey) private var profileKey
  @Binding var selection: String

  var body: some View {
    DepositConceptOptions(
      selection: $selection,
      options: FamilyPreferenceSync.shared.concepts(profileKey: profileKey, storageKey: storageKey))
  }
}

private struct DepositConceptOptions: View {
  @Binding var selection: String
  @State private var writing = false
  let options: [String]

  private static let otherID = "\u{0}otro"

  var body: some View {
    let concepts = [DepositConcepts.weekly] + options
    let custom = writing || !concepts.contains(selection)
    VStack(spacing: 10) {
      ConceptPickGrid(
        options: concepts.map {
          ConceptOption(
            concept: $0, symbol: DreamArtwork.movementSymbol(concept: $0, credit: true))
        } + [ConceptOption(
          concept: Self.otherID, symbol: "💰", title: AppLanguage.text("Otro"))],
        selection: custom ? Self.otherID : selection
      ) { option in
        if option.concept == Self.otherID {
          if !custom { selection = "" }
          writing = true
        } else {
          writing = false
          selection = option.concept
        }
      }
      if custom {
        HStack {
          TextField("Escribe el concepto", text: $selection)
            .formKeyboard(initialFocus: writing)
            .accessibilityLabel("Concepto")
          Image(systemName: "pencil").foregroundStyle(Palette.muted).accessibilityHidden(true)
        }
        .dreamField()
      }
    }
  }
}

struct DepositConceptsEditor: View {
  @Environment(\.dismiss) private var dismiss
  let storageKey: String
  let profileKey: String
  @State private var draft = ""
  @State private var saveFailed = false
  @State private var removing: String?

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
    DreamPage(
      title: Text("Conceptos de depósito"),
      banner: DreamBanner(
        title: Text("¿De dónde viene?"), detail: Text("Mesada, regalo y otros"), art: .pig)
    ) {
      VStack(alignment: .leading, spacing: 10) {
        Text("Nuevo concepto").dreamFont(17.5, .bold, relativeTo: .headline)
          .accessibilityAddTraits(.isHeader)
        TextField("Nombre del concepto", text: $draft)
          .formKeyboard(initialFocus: true)
          .dreamField()
        Button {
          guard canAdd, save(concepts + [name]) else { return }
          dismiss()
        } label: {
          DreamButtonLabel("Agregar concepto", systemImage: "plus")
        }
        .buttonStyle(DreamPressStyle())
        .disabled(!canAdd)
      }
      .dreamCard(padding: 14)
    } secondary: {
      VStack(alignment: .leading, spacing: 4) {
        Text("Conceptos disponibles").dreamFont(17.5, .bold, relativeTo: .headline)
          .accessibilityAddTraits(.isHeader)
        row(DepositConcepts.weekly) {
          Image(systemName: "lock.fill").foregroundStyle(Palette.muted)
            .frame(width: 44, height: 44).accessibilityHidden(true)
        }
        ForEach(concepts, id: \.self) { concept in
          row(concept) {
            Button { removing = concept } label: {
              Image(systemName: "trash.fill").foregroundStyle(Palette.red)
                .frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(DreamPressStyle())
            .accessibilityLabel(Text("Eliminar \(AppLanguage.text(concept))"))
          }
        }
      }
      .dreamCard(padding: 14)
      DreamCaption("Toca la papelera para quitar un concepto. Los depósitos anteriores conservan su descripción.")
    }
    .confirmationDialog(
      "¿Quitar este concepto?",
      isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }),
      titleVisibility: .visible, presenting: removing
    ) { concept in
      Button("Eliminar", role: .destructive) {
        _ = save(concepts.filter { $0 != concept })
      }
    }
    .alert("No se pudieron guardar los cambios.", isPresented: $saveFailed) {
      Button("Entendido", role: .cancel) {}
    }
  }

  private func row(_ concept: String, @ViewBuilder trailing: () -> some View) -> some View {
    HStack(spacing: 12) {
      DreamPicture(symbol: DreamArtwork.movementSymbol(concept: concept, credit: true), size: 34)
        .accessibilityHidden(true)
      Text(verbatim: AppLanguage.text(concept)).dreamFont(16.5, .semibold)
        .frame(maxWidth: .infinity, alignment: .leading)
      trailing()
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
