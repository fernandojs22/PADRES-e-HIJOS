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

  var hasAccess: Bool {
    switch access {
    case .purchased: return true
    case .trial(let end): return end > .now
    case .unavailable, .expired: return false
    }
  }

  var trial: Product? { products.first { $0.id == Self.trialID } }
  var unlock: Product? { products.first { $0.id == Self.unlockID } }

  static func trialEnd(purchased: Date, isProduction: Bool) -> Date {
    purchased.addingTimeInterval(isProduction ? 60 * 24 * 60 * 60 : 60 * 60)
  }

  func load() async {
    guard !isLoading else { return }
    isLoading = true
    defer { isLoading = false }
    issue = nil
    do {
      products = try await Product.products(for: [Self.trialID, Self.unlockID])
      await refresh()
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
        let end = Self.trialEnd(
          purchased: transaction.originalPurchaseDate,
          isProduction: transaction.environment == .production)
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

  func restore() async {
    issue = nil
    do {
      try await AppStore.sync()
      await refresh()
    } catch {
      issue = error.localizedDescription
    }
  }
}
