import SwiftUI

@main
struct AlcanciaApp: App {
  #if DEBUG
    @UIApplicationDelegateAdaptor(CloudShareAppDelegate.self) private var appDelegate
  #endif

  var body: some Scene {
    WindowGroup {
      #if DEBUG
        FamilySessionView()
          .preferredColorScheme(.light)
      #else
        RoleSelectionView()
          .preferredColorScheme(.light)
      #endif
    }
  }
}
