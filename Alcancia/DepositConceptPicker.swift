import SwiftUI

struct DepositConceptPicker: View {
  @Binding var selection: String

  private let concepts = [
    "Mesada semanal",
    "Regalo de abuelos",
    "Regalo de cumpleaños",
    "Premio por un buen trabajo",
    "Aporte familiar",
  ]

  var body: some View {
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
