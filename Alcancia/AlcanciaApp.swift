import SwiftUI

#if DEBUG
  import CloudKit
#endif

@main
struct AlcanciaApp: App {
  #if DEBUG
    @UIApplicationDelegateAdaptor(CloudShareAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @State private var sharing = FamilySharingStore.shared
  #endif

  var body: some Scene {
    WindowGroup {
      #if DEBUG
        NavigationStack {
          WelcomePreviewView(sharing: sharing)
            .toolbar {
              ToolbarItem(placement: .bottomBar) {
                NavigationLink("Ver demostración") { RoleSelectionView() }
              }
            }
        }
        .sheet(item: $sharing.invitation) { invitation in
          FamilyInvitationView(store: sharing, invitation: invitation)
        }
        .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
          sharing.invalidateAccount()
        }
        .onChange(of: scenePhase) { _, phase in
          if phase == .active && !sharing.memberships.isEmpty {
            Task { await sharing.refresh() }
          }
        }
        .preferredColorScheme(.light)
      #else
        RoleSelectionView()
          .preferredColorScheme(.light)
      #endif
    }
  }
}
