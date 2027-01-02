#if DEBUG
  import Observation
  import StoreKit
  import SwiftUI
  import UIKit

  /// Datos de una transacción de administración para revisar pruebas de compra.
  struct AdministratorPurchaseDiagnostic: Identifiable, Equatable {
    let id: UInt64
    let productID: String
    let environment: AppStore.Environment
    let originalID: UInt64
    let originalPurchaseDate: Date
    let purchaseDate: Date
    let ownershipType: StoreKit.Transaction.OwnershipType
    let revocationDate: Date?
    let isVerified: Bool
    /// Indica si StoreKit incluye la transacción en `currentEntitlements`.
    let isEntitled: Bool

    init(_ result: VerificationResult<StoreKit.Transaction>, entitledIDs: Set<UInt64>) {
      let transaction = result.unsafePayloadValue
      id = transaction.id
      productID = transaction.productID
      environment = transaction.environment
      originalID = transaction.originalID
      originalPurchaseDate = transaction.originalPurchaseDate
      purchaseDate = transaction.purchaseDate
      ownershipType = transaction.ownershipType
      revocationDate = transaction.revocationDate
      if case .verified = result { isVerified = true } else { isVerified = false }
      isEntitled = entitledIDs.contains(transaction.id)
    }

    var canRequestRefund: Bool {
      Self.canRequestRefund(
        environment: environment, isVerified: isVerified, revocationDate: revocationDate)
    }

    /// Nunca permite solicitar reembolsos de producción.
    static func canRequestRefund(
      environment: AppStore.Environment, isVerified: Bool, revocationDate: Date?
    ) -> Bool {
      environment == .sandbox && isVerified && revocationDate == nil
    }
  }

  /// Transacciones y reembolsos de prueba. Solo existe en Debug.
  @MainActor
  @Observable
  final class AdministratorPurchaseDiagnosticsStore {
    static let shared = AdministratorPurchaseDiagnosticsStore()

    private(set) var transactions: [AdministratorPurchaseDiagnostic] = []
    private(set) var refundMessage: String?

    /// Lee todas las transacciones de administración, incluidas las revocadas.
    /// Solo informa: no cambia el acceso.
    func load() async {
      let productIDs = [AdministratorPurchaseStore.unlockID, AdministratorPurchaseStore.trialID]
      var entitled: [VerificationResult<StoreKit.Transaction>] = []
      for await result in StoreKit.Transaction.currentEntitlements
      where productIDs.contains(result.unsafePayloadValue.productID) {
        entitled.append(result)
      }
      let entitledIDs = Set(entitled.map(\.unsafePayloadValue.id))
      var found: [UInt64: AdministratorPurchaseDiagnostic] = [:]
      for result in entitled {
        let diagnostic = AdministratorPurchaseDiagnostic(result, entitledIDs: entitledIDs)
        found[diagnostic.id] = diagnostic
      }
      for await result in StoreKit.Transaction.all
      where productIDs.contains(result.unsafePayloadValue.productID) {
        let diagnostic = AdministratorPurchaseDiagnostic(result, entitledIDs: entitledIDs)
        found[diagnostic.id] = diagnostic
      }
      transactions = found.values.sorted { $0.purchaseDate > $1.purchaseDate }
    }

    /// Abre la hoja de reembolso de Apple, solo para transacciones de Sandbox.
    func requestSandboxRefund(
      of diagnostic: AdministratorPurchaseDiagnostic, in scene: UIWindowScene
    ) async {
      guard diagnostic.canRequestRefund else { return }
      refundMessage = nil
      do {
        switch try await StoreKit.Transaction.beginRefundRequest(for: diagnostic.id, in: scene) {
        case .success:
          refundMessage =
            "Reembolso solicitado. Espera unos segundos y comprueba que revocationDate tenga fecha."
        case .userCancelled:
          refundMessage = "La hoja de reembolso se cerró sin enviar la solicitud."
        @unknown default:
          refundMessage = "No se pudo solicitar el reembolso."
        }
      } catch {
        refundMessage = error.localizedDescription
      }
      await AdministratorPurchaseStore.shared.refresh()
      await load()
    }
  }

  /// Lista las transacciones de administración y permite reembolsar las de Sandbox.
  struct AdministratorPurchaseDiagnosticsSection: View {
    @State private var diagnostics = AdministratorPurchaseDiagnosticsStore.shared
    @State private var refundingID: UInt64?

    var body: some View {
      VStack(alignment: .leading, spacing: 14) {
        Text("Diagnóstico de transacciones")
          .dreamFont(21, .heavy, relativeTo: .headline)
          .foregroundStyle(Palette.ink)
          .accessibilityAddTraits(.isHeader)
        if diagnostics.transactions.isEmpty {
          Text("StoreKit no devuelve transacciones de administración.")
            .dreamFont(16, .medium)
            .foregroundStyle(Palette.muted)
        }
        if let message = diagnostics.refundMessage {
          Text(verbatim: AppLanguage.text(message))
            .dreamFont(16, .bold)
            .foregroundStyle(Palette.ink)
            .fixedSize(horizontal: false, vertical: true)
        }
        ForEach(diagnostics.transactions) { diagnostic in
          card(for: diagnostic)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func card(for diagnostic: AdministratorPurchaseDiagnostic) -> some View {
      VStack(alignment: .leading, spacing: 10) {
        Group {
          if diagnostic.productID == AdministratorPurchaseStore.unlockID {
            Text("Desbloqueo")
          } else {
            Text("Prueba gratis")
          }
        }
        .dreamFont(18, .heavy, relativeTo: .headline)
        .foregroundStyle(Palette.ink)
        Group {
          if diagnostic.isEntitled {
            Text("StoreKit la considera vigente")
          } else {
            Text("StoreKit no la considera vigente")
          }
        }
        .dreamFont(15, .bold)
        .foregroundStyle(Palette.ink)

        // Nombres de la API sin traducir, para compararlos con la documentación.
        row("environment", diagnostic.environment.rawValue)
        row("id", String(diagnostic.id))
        row("originalID", String(diagnostic.originalID))
        row("originalPurchaseDate", dateText(diagnostic.originalPurchaseDate))
        row("purchaseDate", dateText(diagnostic.purchaseDate))
        row("ownershipType", diagnostic.ownershipType.rawValue)
        row("revocationDate", diagnostic.revocationDate.map(dateText) ?? "nil")
        if !diagnostic.isVerified {
          Text("No se pudo verificar la compra.")
            .dreamFont(15, .bold)
            .foregroundStyle(Palette.ink)
        }

        if diagnostic.canRequestRefund {
          Button { requestRefund(of: diagnostic) } label: {
            DreamButtonLabel(
              "Reembolsar compra de prueba", systemImage: "arrow.uturn.backward", tone: .white)
          }
          .disabled(refundingID != nil)
        }
      }
      .dreamCard()
    }

    private func row(_ name: String, _ value: String) -> some View {
      VStack(alignment: .leading, spacing: 2) {
        Text(verbatim: name).dreamFont(13, .bold).foregroundStyle(Palette.muted)
        Text(verbatim: value)
          .dreamFont(15, .medium)
          .foregroundStyle(Palette.ink)
          .textSelection(.enabled)
      }
      .accessibilityElement(children: .combine)
    }

    private func dateText(_ date: Date) -> String {
      date.formatted(
        .dateTime.year().month().day().hour().minute().second().locale(AppLanguage.currentLocale))
    }

    private func requestRefund(of diagnostic: AdministratorPurchaseDiagnostic) {
      let scene = UIApplication.shared.connectedScenes
        .compactMap { $0 as? UIWindowScene }
        .first { $0.activationState == .foregroundActive }
      guard let scene, refundingID == nil else { return }
      refundingID = diagnostic.id
      Task {
        await diagnostics.requestSandboxRefund(of: diagnostic, in: scene)
        refundingID = nil
      }
    }
  }

  /// Diagnóstico de las compras de prueba del administrador.
  struct AdministratorPurchaseTestView: View {
    @State private var purchases = AdministratorPurchaseStore.shared
    @State private var diagnostics = AdministratorPurchaseDiagnosticsStore.shared

    var body: some View {
      ScrollView {
        VStack(spacing: 20) {
          Image(systemName: "checkmark.seal.fill")
            .font(.system(size: 44))
            .foregroundStyle(Palette.blue)
            .accessibilityHidden(true)
          VStack(alignment: .leading, spacing: 14) {
            Text("Prueba de compras")
              .dreamFont(21, .heavy, relativeTo: .headline)
              .accessibilityAddTraits(.isHeader)
            Text("La prueba gratis dura 60 días. Al vencer, el administrador necesita el desbloqueo; los miembros conservan su acceso. Las compras de prueba no tienen cargos.")
              .dreamFont(16, .medium)
              .foregroundStyle(Palette.muted)
              .fixedSize(horizontal: false, vertical: true)
            TimelineView(.periodic(from: .now, by: 5)) { context in
              Group {
                switch purchases.access {
                case .unavailable: Text("Prueba disponible")
                case .trial(let end):
                  if end > context.date {
                    Text("Prueba activa hasta \(end.formatted(date: .abbreviated, time: .shortened))")
                  } else {
                    Text("Prueba vencida")
                  }
                case .expired: Text("Prueba vencida")
                case .purchased: Text("Administración desbloqueada")
                }
              }
              .dreamFont(17, .bold, relativeTo: .headline)
              .foregroundStyle(Palette.ink)
            }
          }
          .dreamCard()

          if let trial = purchases.trial, purchases.access == .unavailable {
            Button { Task { await purchases.purchase(trial) } } label: {
              DreamButtonLabel("Comenzar prueba gratis", systemImage: "clock.fill", tone: .blue)
            }
          }
          if let unlock = purchases.unlock {
            Button { Task { await purchases.purchase(unlock) } } label: {
              DreamButtonLabel("Probar desbloqueo · \(unlock.displayPrice)", systemImage: "lock.open.fill")
            }
          }
          Button { Task { await purchases.restore() } } label: {
            DreamButtonLabel("Restaurar compra", systemImage: "arrow.clockwise", tone: .white)
          }
          Button { Task { await purchases.load() } } label: {
            DreamButtonLabel("Volver a comprobar", systemImage: "arrow.triangle.2.circlepath", tone: .soft)
          }
          if purchases.isLoading || purchases.isRestoring { ProgressView() }
          AdministratorPurchaseMessages()
          AdministratorPurchaseDiagnosticsSection()
        }
        .buttonStyle(DreamPressStyle())
        .padding(24)
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
      }
      .background(Palette.background.ignoresSafeArea())
      .navigationTitle("Prueba de StoreKit")
      .task { await purchases.load() }
      .task { await purchases.observeTransactions() }
      .task {
        while !Task.isCancelled {
          await purchases.refresh()
          await diagnostics.load()
          try? await Task.sleep(for: .seconds(15))
        }
      }
    }
  }
#endif
