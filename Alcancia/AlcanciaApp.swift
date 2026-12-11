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
        ContentUnavailableView(
          "Cofre de Sueños", systemImage: "icloud",
          description: Text("El acceso familiar con iCloud aún no está disponible en esta compilación."))
          .preferredColorScheme(.light)
      #endif
    }
  }
}
