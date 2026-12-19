import SwiftUI

@main
struct AlcanciaApp: App {
  @UIApplicationDelegateAdaptor(CloudShareAppDelegate.self) private var appDelegate

  var body: some Scene {
    WindowGroup {
      FamilySessionView()
        .preferredColorScheme(.light)
    }
    .backgroundTask(.appRefresh(FamilyBackgroundUpdates.queueRetryID)) {
      await FamilyBackgroundUpdates.retrySavedChanges()
    }
  }
}
