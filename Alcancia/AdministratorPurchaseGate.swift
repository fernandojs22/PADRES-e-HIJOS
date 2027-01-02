import SwiftUI

/// Muestra el contenido solo con una prueba vigente o el desbloqueo.
struct AdministratorPurchaseGate<Content: View>: View {
  @State private var purchases = AdministratorPurchaseStore.shared
  @State private var checkedAccess = false
  @Environment(\.scenePhase) private var scenePhase
  /// Reemplaza la pantalla de compra cuando el usuario aún no pidió administrar.
  var noAccess: (() -> AnyView)? = nil
  let content: () -> Content

  var body: some View {
    Group {
      if !checkedAccess {
        ProgressView()
          .frame(maxWidth: .infinity, maxHeight: .infinity)
          .background(Palette.background.ignoresSafeArea())
      } else if purchases.hasAccess {
        content()
      } else if let noAccess {
        noAccess()
      } else {
        AdministratorPurchaseScreen()
      }
    }
    .task {
      await purchases.refresh()
      checkedAccess = true
      await purchases.load()
    }
    .task { await purchases.observeTransactions() }
    .task(id: scenePhase) {
      guard scenePhase == .active else { return }
      while !Task.isCancelled {
        await purchases.refresh()
        try? await Task.sleep(for: .seconds(15))
      }
    }
  }
}
