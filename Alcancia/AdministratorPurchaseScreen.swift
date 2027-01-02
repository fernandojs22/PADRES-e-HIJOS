import StoreKit
import SwiftUI

/// Pantalla de compra del administrador. Explica la prueba antes de aceptarla.
struct AdministratorPurchaseScreen: View {
  @State private var purchases = AdministratorPurchaseStore.shared
  #if DEBUG
    @State private var showingDiagnostics = false
  #endif

  private var isExpired: Bool { purchases.access == .expired }

  var body: some View {
    DreamEntryPage(title: Text("Administrar mi familia")) { height in
      scene(height: height)
    } content: {
      offer
      benefits
      actions
      restore
    }
    #if DEBUG
      .sheet(isPresented: $showingDiagnostics) {
        NavigationStack {
          AdministratorPurchaseTestView()
          .toolbar {
            ToolbarItem(placement: .confirmationAction) {
              Button("Listo") { showingDiagnostics = false }
            }
          }
        }
      }
    #endif
  }

  /// En el iPad horizontal el paisaje ocupa toda la altura y deja sitio a un título.
  private func scene(height: CGFloat) -> some View {
    let isTall = height > 500
    let unit = isTall ? 310 : height
    return VStack(spacing: 0) {
      if isTall {
        OutlinedTitle(
          lines: isExpired
            ? [.init(text: AppLanguage.text("¡Sigue"), color: .white),
               .init(text: AppLanguage.text("ahorrando!"), color: Color(hex: 0xFFD54A))]
            : [.init(text: AppLanguage.text("60 días"), color: .white),
               .init(text: AppLanguage.text("gratis"), color: Color(hex: 0xFFD54A))],
          outline: Color(hex: 0x1D5FC9), size: 72)
          .padding(.top, height * 0.14)
        Spacer(minLength: 0)
      }
      ZStack(alignment: .bottom) {
        DreamChest(width: unit * 0.66).padding(.bottom, unit * 0.14)
        HStack(alignment: .bottom, spacing: unit * 0.42) {
          character("AnimalAdminMujer2", size: unit * 0.6)
          character("AnimalMiembroChico1", size: unit * 0.56)
        }
      }
    }
    .frame(maxHeight: isTall ? .infinity : nil, alignment: .bottom)
    .accessibilityHidden(true)
  }

  private func character(_ name: String, size: CGFloat) -> some View {
    ZStack(alignment: .bottom) {
      DreamCharacter(avatar: .asset(name), size: size).padding(.bottom, size * 0.14)
      DreamBush().frame(width: size * 1.1)
    }
  }

  private var offer: some View {
    VStack(alignment: .leading, spacing: 2) {
      if isExpired {
        DreamRow(
          title: Text("Tu prueba terminó"),
          detail: Text("Desbloquea la administración para continuar.")
        ) { DreamTile(systemImage: "hourglass.bottomhalf.filled", color: .coral) }
        DreamRow(
          title: Text("Tus datos siguen guardados"),
          detail: Text("Los miembros siguen entrando gratis.")
        ) { DreamTile(systemImage: "lock.shield.fill", color: .green) }
      } else {
        DreamRow(
          title: Text("Prueba gratis de 60 días"),
          detail: Text("Usa todas las funciones del administrador.")
        ) { DreamTile(systemImage: "gift.fill", color: .sun) }
        DreamRow(
          title: Text("¿Y al terminar?"),
          detail: Text("La administración se pausa hasta que la desbloquees con un pago único. Tus datos se conservan y los miembros siguen gratis.")
        ) { DreamTile(systemImage: "calendar", color: .coral) }
      }
    }
    .dreamCard(isExpired ? Palette.rose : Palette.butter, padding: 12)
  }

  private var benefits: some View {
    VStack(alignment: .leading, spacing: 2) {
      DreamRow(title: Text("Crea alcancías personales y compartidas")) {
        DreamTile(systemImage: "star.fill", color: .blue)
      }
      DreamRow(title: Text("Registra depósitos, gastos y metas")) {
        DreamTile(systemImage: "plus.forwardslash.minus", color: .green)
      }
      DreamRow(title: Text("Invita a tu familia y elige sus permisos")) {
        DreamTile(systemImage: "person.2.fill", color: .lilac)
      }
    }
    .dreamCard(padding: 12)
  }

  private var actions: some View {
    VStack(spacing: 12) {
      if let trial = purchases.trial, purchases.access == .unavailable {
        Button { Task { await purchases.purchase(trial) } } label: {
          DreamButtonLabel("Comenzar prueba gratis", systemImage: "gift.fill", tone: .blue, height: 60)
        }
      }
      if let unlock = purchases.unlock {
        Button { Task { await purchases.purchase(unlock) } } label: {
          DreamButtonLabel(
            "Desbloquear por \(unlock.displayPrice)", systemImage: "lock.open.fill",
            tone: isExpired ? .blue : .soft, height: 60)
        }
      }
      if purchases.isLoading || purchases.isRestoring {
        DreamStatusCard(title: Text("Consultando App Store…"), working: true)
      }
      AdministratorPurchaseMessages()
    }
    .buttonStyle(DreamPressStyle())
  }

  private var restore: some View {
    VStack(spacing: 4) {
      Button { Task { await purchases.restore() } } label: {
        secondaryLabel("Restaurar compra", systemImage: "arrow.clockwise")
      }
      .disabled(purchases.isRestoring)
      #if DEBUG
        Button { showingDiagnostics = true } label: {
          secondaryLabel("Prueba de StoreKit", systemImage: "checkmark.seal")
        }
      #endif
    }
    .buttonStyle(DreamPressStyle())
  }

  private func secondaryLabel(_ title: LocalizedStringKey, systemImage: String) -> some View {
    Label(title, systemImage: systemImage)
      .dreamFont(16, .bold, relativeTo: .subheadline)
      .foregroundStyle(Palette.blue)
      .frame(maxWidth: .infinity, minHeight: 44)
      .contentShape(Rectangle())
  }
}

/// Resultado de restaurar y problemas al consultar los productos.
struct AdministratorPurchaseMessages: View {
  @State private var purchases = AdministratorPurchaseStore.shared

  var body: some View {
    ForEach([purchases.restoreMessage, purchases.issue].compactMap { $0 }, id: \.self) { message in
      DreamStatusCard(
        title: Text(verbatim: AppLanguage.text(message)), systemImage: "info", color: .blue)
    }
  }
}
