import SwiftUI

struct FamilyActionProgress: View {
  private let title: LocalizedStringKey

  init(_ title: LocalizedStringKey) {
    self.title = title
  }

  var body: some View {
    ZStack {
      Color.black.opacity(0.28).ignoresSafeArea()
      VStack(spacing: 16) {
        ProgressView().controlSize(.large).tint(Palette.ink)
        Text(title).font(.headline).multilineTextAlignment(.center)
        Text("Por favor, espera.").font(.subheadline).foregroundStyle(.secondary)
      }
      .padding(28)
      .frame(maxWidth: 290)
      .background(.background, in: RoundedRectangle(cornerRadius: 24))
      .accessibilityElement(children: .combine)
    }
  }
}
