#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import UIKit

  @MainActor
  final class FamilyBackgroundExecution {
    private var identifier: UIBackgroundTaskIdentifier = .invalid

    init(onExpiration: @escaping @MainActor () -> Void) {
      identifier = UIApplication.shared.beginBackgroundTask(withName: "Sincronizar alcancía") {
        [weak self] in
        onExpiration()
        self?.finish()
      }
    }

    func finish() {
      guard identifier != .invalid else { return }
      UIApplication.shared.endBackgroundTask(identifier)
      identifier = .invalid
    }
  }

  enum FamilyBackgroundUpdates {
    private static let privateID = "cofre.family.private.v1"
    private static let sharedID = "cofre.family.shared.v1"

    static func register(in container: CKContainer) async throws {
      try await ensureSubscription(privateID, in: container.privateCloudDatabase)
      try await ensureSubscription(sharedID, in: container.sharedCloudDatabase)
    }

    static func notificationContainer(from userInfo: [AnyHashable: Any]) -> String? {
      guard let notification = CKNotification(fromRemoteNotificationDictionary: userInfo)
        as? CKDatabaseNotification,
        let container = notification.containerIdentifier
      else { return nil }
      switch notification.databaseScope {
      case .private: return notification.subscriptionID == privateID ? container : nil
      case .shared: return notification.subscriptionID == sharedID ? container : nil
      default: return nil
      }
    }

    private static func ensureSubscription(_ id: String, in database: CKDatabase) async throws {
      do {
        _ = try await database.subscription(for: id)
      } catch let error as CKError where error.code == .unknownItem {
        let subscription = CKDatabaseSubscription(subscriptionID: id)
        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true
        subscription.notificationInfo = info
        _ = try await database.save(subscription)
      }
    }
  }
#endif
