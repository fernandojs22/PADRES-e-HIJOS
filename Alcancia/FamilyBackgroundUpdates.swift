#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import BackgroundTasks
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
    static let queueRetryID = "com.example.alcancia.retryMovements"

    @MainActor
    static func scheduleQueueRetry(after seconds: TimeInterval = 60) {
      let request = BGAppRefreshTaskRequest(identifier: queueRetryID)
      request.earliestBeginDate = .now.addingTimeInterval(seconds)
      try? BGTaskScheduler.shared.submit(request)
    }

    @MainActor
    static func retrySavedChanges() async {
      _ = await refreshSelectedFamily()
    }

    @MainActor
    static func refreshSelectedFamily() async -> Bool {
      struct SavedZone: Decodable {
        let name: String
        let owner: String
      }

      let defaults = UserDefaults.standard
      let selectionKey = "lastConfirmedFamily"
      guard let stored = defaults.string(forKey: selectionKey),
        let selection = FamilySessionSelection(storedValue: stored),
        let account = selection.accountKey,
        let zoneData = defaults.data(forKey: "lastConfirmedFamilyZone"),
        let zone = try? JSONDecoder().decode(SavedZone.self, from: zoneData)
      else { return false }
      let cache = FamilyBankCache(accountKey: account, familyID: selection.familyID, isOwner: selection.isOwner)
      guard let pending = try? cache.pendingChanges()
      else { return false }
      let family = FamilySharingStore.Membership(
        id: .init(zoneName: zone.name, ownerName: zone.owner),
        familyID: selection.familyID, isOwner: selection.isOwner)
      let catalog = FamilyBankCatalog(store: .shared, family: family, expectedAccountKey: account)
      // Reprogramar primero para conservar el reintento si iOS suspende la tarea.
      if !pending.isEmpty { scheduleQueueRetry() }
      let state = FamilyBankCatalogState(persistsCache: false)
      state.restoreCache(cache)
      func isSelected() -> Bool {
        !Task.isCancelled && defaults.string(forKey: selectionKey) == stored
          && defaults.data(forKey: "lastConfirmedFamilyZone") == zoneData
      }
      let previous = state.confirmedSnapshot.banks
      await state.refreshInBackground(catalog, isActive: isSelected)
      guard isSelected() else { return false }
      if (try? cache.pendingChanges())?.map(\.id) == pending.map(\.id) {
        if let delay = state.backgroundRetryAfter {
          scheduleQueueRetry(after: delay)
        } else {
          BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: queueRetryID)
        }
      }
      guard state.confirmedBackgroundRead,
        FamilySharingStore.shared.notificationPreferences(for: family) != nil
      else { return false }
      let notified = await FamilySystemNotifications.shared.deliverCatalog(
        state.confirmedSnapshot.banks, isOwner: family.isOwner,
        isEnabled: { FamilySharingStore.shared.notificationPreferences(for: family)?.allows($0) == true },
        canDeliver: isSelected)
      return notified || previous != state.confirmedSnapshot.banks
    }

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
