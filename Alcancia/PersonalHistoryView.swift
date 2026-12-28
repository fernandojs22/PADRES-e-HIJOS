import SwiftUI

/// Historial de demostración del miembro, sin acceso a una familia real.
struct PersonalHistoryView: View {
  var body: some View {
    DreamScreen(
      title: Text("Mis movimientos"), subtitle: Text("Depósitos y gastos de tu alcancía."),
      leading: .back
    ) {
      DreamSectionTitle("Hoy")
      row("Aporte familiar", amount: "+ $ 150", credit: true)
      DreamSectionTitle("Ayer")
      row("Gasto manual", amount: "− $ 80", credit: false)
      Text("Estos movimientos son ejemplos y todavía no se guardan.")
        .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
    }
  }

  private func row(_ concept: String, amount: String, credit: Bool) -> some View {
    MovementRow(
      symbol: DreamArtwork.movementSymbol(concept: concept, credit: credit),
      title: AppLanguage.text(concept), detail: "", amount: amount, credit: credit,
      showsChevron: false)
      .padding(.horizontal, 15)
      .padding(.vertical, 4)
      .dreamCard(padding: 0)
  }
}

struct PersonalHistoryView_Previews: PreviewProvider {
  static var previews: some View {
    NavigationStack { PersonalHistoryView() }
  }
}
