#if DEBUG
  import CloudKit
  import UIKit

  final class CloudShareAppDelegate: NSObject, UIApplicationDelegate {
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
