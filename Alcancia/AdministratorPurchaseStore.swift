import Foundation
import Observation
import StoreKit

/// Estado de la compra de administración para la cuenta de App Store activa.
@MainActor
@Observable
final class AdministratorPurchaseStore {
  static let shared = AdministratorPurchaseStore()
  static let trialID = "do.fernandojs.cofredesuenos.administrador.prueba"
  static let unlockID = "do.fernandojs.cofredesuenos.administrador.desbloqueo"

  enum Access: Equatable {
    case unavailable
    case trial(until: Date)
    case purchased
    case expired
  }

  private(set) var products: [Product] = []
  private(set) var access: Access = .unavailable
  private(set) var issue: String?
  private(set) var isLoading = false
  private(set) var isRestoring = false
  /// Resultado de la última restauración, separado de la carga de productos.
  private(set) var restoreMessage: String?

  var hasAccess: Bool {
    Self.hasAccess(access, now: .now)
  }

  static func hasAccess(_ access: Access, now: Date) -> Bool {
    switch access {
    case .purchased: return true
    case .trial(let end): return end > now
    case .unavailable, .expired: return false
    }
  }

  var trial: Product? { products.first { $0.id == Self.trialID } }
  var unlock: Product? { products.first { $0.id == Self.unlockID } }

  /// La prueba dura 60 días en todos los entornos, también en Sandbox y TestFlight.
  static func trialEnd(purchased: Date) -> Date {
    purchased.addingTimeInterval(60 * 24 * 60 * 60)
  }

  func load() async {
    guard !isLoading else { return }
    isLoading = true
    defer { isLoading = false }
    await refresh()
    await loadProducts()
  }

  private func loadProducts() async {
    issue = nil
    do {
      products = try await Product.products(for: [Self.trialID, Self.unlockID])
      if products.count != 2 {
        issue = "Las compras todavía no están disponibles."
      }
    } catch {
      issue = error.localizedDescription
    }
  }

  func refresh(now: Date = .now) async {
    var trialEnd: Date?
    var purchased = false
    for await result in Transaction.currentEntitlements {
      guard case .verified(let transaction) = result,
        transaction.revocationDate == nil
      else { continue }
      switch transaction.productID {
      case Self.unlockID:
        purchased = true
      case Self.trialID:
        let end = Self.trialEnd(purchased: transaction.originalPurchaseDate)
        trialEnd = max(trialEnd ?? end, end)
      default:
        break
      }
    }
    if purchased {
      access = .purchased
    } else if let trialEnd {
      access = trialEnd > now ? .trial(until: trialEnd) : .expired
    } else {
      access = .unavailable
    }
  }

  func purchase(_ product: Product) async {
    guard product.id == Self.unlockID || (product.id == Self.trialID && access == .unavailable)
    else { return }
    issue = nil
    restoreMessage = nil
    do {
      switch try await product.purchase() {
      case .success(let result):
        guard case .verified(let transaction) = result else {
          issue = "No se pudo verificar la compra."
          return
        }
        await transaction.finish()
        await refresh()
      case .pending:
        issue = "La compra está pendiente de aprobación."
      case .userCancelled:
        break
      @unknown default:
        issue = "No se pudo completar la compra."
      }
    } catch {
      issue = error.localizedDescription
    }
  }

  func observeTransactions() async {
    for await result in Transaction.updates {
      guard case .verified(let transaction) = result,
        transaction.productID == Self.trialID || transaction.productID == Self.unlockID
      else { continue }
      await transaction.finish()
      await refresh()
    }
  }

  /// Restaura y vuelve a comprobar todo. Solo debe llamarse desde un botón:
  /// `AppStore.sync()` puede pedir la contraseña de la cuenta de Apple.
  func restore() async {
    guard !isRestoring else { return }
    isRestoring = true
    defer { isRestoring = false }
    restoreMessage = nil
    var syncError: String?
    do {
      try await AppStore.sync()
    } catch {
      syncError = error.localizedDescription
    }
    await refresh()
    restoreMessage = Self.restoreResult(syncError: syncError, hasAccess: hasAccess)
    await loadProducts()
  }

  static func restoreResult(syncError: String?, hasAccess: Bool) -> String? {
    if let syncError { return syncError }
    return hasAccess ? nil : "No encontramos una compra para restaurar."
  }
}
