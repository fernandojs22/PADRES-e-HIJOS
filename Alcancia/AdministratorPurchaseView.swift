import StoreKit
import SwiftUI

/// Acceso voluntario a StoreKit para probar la beta sin bloquear familias existentes.
struct AdministratorPurchaseTestView: View {
  @State private var purchases = AdministratorPurchaseStore.shared

  static var isAvailable: Bool {
    #if DEBUG
      true
    #else
      Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
    #endif
  }

  var body: some View {
    Form {
      Section("Prueba de compras") {
        Text("Esta prueba no bloquea el acceso a tu familia. La prueba gratis dura una hora y la compra no tiene cargos en TestFlight.")
        TimelineView(.periodic(from: .now, by: 5)) { context in
          switch purchases.access {
          case .unavailable: Text("Prueba disponible")
          case .trial(let end):
            if end > context.date {
              Text("Prueba activa hasta \(end.formatted(date: .omitted, time: .shortened))")
            } else {
              Text("Prueba vencida")
            }
          case .expired: Text("Prueba vencida")
          case .purchased: Text("Administración desbloqueada")
          }
        }
        if let trial = purchases.trial, purchases.access == .unavailable {
          Button("Comenzar prueba gratis de una hora") { Task { await purchases.purchase(trial) } }
        }
        if let unlock = purchases.unlock {
          Button("Probar desbloqueo · \(unlock.displayPrice)") { Task { await purchases.purchase(unlock) } }
        }
        Button("Restaurar compra") { Task { await purchases.restore() } }
        Button("Volver a comprobar") { Task { await purchases.load() } }
        if purchases.isLoading { ProgressView() }
        if let issue = purchases.issue { Text(issue).foregroundStyle(.secondary) }
      }
    }
    .navigationTitle("Prueba de StoreKit")
    .task { await purchases.load() }
    .task { await purchases.observeTransactions() }
    .task {
      while !Task.isCancelled {
        await purchases.refresh()
        try? await Task.sleep(for: .seconds(15))
      }
    }
  }
}

struct AdministratorPurchaseGate<Content: View>: View {
  @State private var purchases = AdministratorPurchaseStore.shared
  @Environment(\.scenePhase) private var scenePhase
  var onExit: (() -> Void)? = nil
  let content: () -> Content

  var body: some View {
    Group {
      if purchases.hasAccess {
        content()
      } else {
        purchaseScreen
      }
    }
    .task { await purchases.load() }
    .task { await purchases.observeTransactions() }
    .task(id: scenePhase) {
      guard scenePhase == .active else { return }
      while !Task.isCancelled {
        await purchases.refresh()
        try? await Task.sleep(for: .seconds(15))
      }
    }
  }

  private var purchaseScreen: some View {
    ScrollView {
      VStack(spacing: 20) {
        Text("Administrar mi familia")
          .font(.largeTitle.bold())
        Text("Prueba la administración gratis. Al terminar, puedes desbloquearla con un pago único. Los miembros pueden seguir entrando gratis.")
          .multilineTextAlignment(.center)
        if let trial = purchases.trial, purchases.access == .unavailable {
          Text(trial.displayName).font(.headline)
          Button("Comenzar prueba gratis") {
            Task { await purchases.purchase(trial) }
          }
          .buttonStyle(.borderedProminent)
        }
        if let unlock = purchases.unlock {
          Button("Desbloquear administración · \(unlock.displayPrice)") {
            Task { await purchases.purchase(unlock) }
          }
          .buttonStyle(.borderedProminent)
        }
        Button("Restaurar compra") { Task { await purchases.restore() } }
        if purchases.isLoading { ProgressView() }
        if let issue = purchases.issue { Text(issue).foregroundStyle(.secondary) }
        Button("Volver a comprobar") { Task { await purchases.load() } }
        if let onExit { Button("Volver a bienvenida", action: onExit) }
      }
      .padding(24)
      .frame(maxWidth: 520)
      .frame(maxWidth: .infinity)
    }
    .background(Palette.background.ignoresSafeArea())
  }
}
