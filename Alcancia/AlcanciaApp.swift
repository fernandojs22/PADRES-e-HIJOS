import SwiftUI

@main
struct AlcanciaApp: App {
  @UIApplicationDelegateAdaptor(CloudShareAppDelegate.self) private var appDelegate
  @AppStorage(AppLanguage.preferenceKey) private var language = AppLanguage.system

  var body: some Scene {
    WindowGroup {
      FamilySessionView()
        .environment(\.locale, AppLanguage.locale(for: language))
        .preferredColorScheme(.light)
        .fontDesign(.rounded)
    }
    .backgroundTask(.appRefresh(FamilyBackgroundUpdates.queueRetryID)) {
      await FamilyBackgroundUpdates.retrySavedChanges()
    }
  }
}
