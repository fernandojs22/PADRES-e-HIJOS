#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import UIKit

  final class CloudShareAppDelegate: NSObject, UIApplicationDelegate {
    func application(
      _ application: UIApplication,
      didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
      FamilySystemNotifications.shared.configure()
      application.registerForRemoteNotifications()
      return true
    }

    func application(
      _ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any],
      fetchCompletionHandler completion: @escaping (UIBackgroundFetchResult) -> Void
    ) {
      guard let container = FamilyBackgroundUpdates.notificationContainer(from: userInfo) else {
        completion(.noData)
        return
      }
      Task {
        let result = await FamilySharingStore.shared.refreshFromRemoteNotification(
          containerID: container)
        completion(result)
      }
    }

    func application(
      _ application: UIApplication,
      configurationForConnecting session: UISceneSession,
      options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
      let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
      configuration.delegateClass = CloudShareSceneDelegate.self
      return configuration
    }

    func application(
      _ application: UIApplication, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata
    ) {
      FamilySharingStore.shared.receive(metadata)
    }
  }

  final class CloudShareSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(
      _ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions
    ) {
      if let metadata = options.cloudKitShareMetadata {
        FamilySharingStore.shared.receive(metadata)
      }
    }

    func windowScene(
      _ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata
    ) {
      FamilySharingStore.shared.receive(metadata)
    }
  }
#endif
