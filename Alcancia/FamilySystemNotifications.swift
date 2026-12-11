#if DEBUG
  import Foundation
  import SwiftUI
  import UIKit
  import UserNotifications

  @MainActor
  final class FamilySystemNotifications: NSObject, UNUserNotificationCenterDelegate {
    enum Event: String {
      case memberJoined
      case depositReceived
      case memberExpense
      case goalReached
      case goalCompleted

      var title: String {
        switch self {
        case .memberJoined: return "Un miembro se unió a la familia"
        case .depositReceived: return "Recibiste un depósito"
        case .memberExpense: return "Un miembro registró un gasto"
        case .goalReached: return "Ya tienes suficiente para una meta"
        case .goalCompleted: return "¡Completaste una meta!"
        }
      }
    }

    static let shared = FamilySystemNotifications()
    private let center = UNUserNotificationCenter.current()
    private var inFlight = Set<String>()

    func configure() {
      center.delegate = self
    }

    func requestPermission() async throws -> Bool {
      try await center.requestAuthorization(options: [.alert, .sound])
    }

    func hasAlertPermission() async -> Bool {
      let settings = await center.notificationSettings()
      return settings.authorizationStatus == .authorized && settings.alertSetting == .enabled
    }

    func cancelAllowanceReminder(id: String) {
      center.removePendingNotificationRequests(withIdentifiers: [id])
    }

    func updateAllowanceReminder(
      id: String, weekday: Int?, bankName: String?, isActive: () -> Bool
    ) async {
      guard let weekday, (1...7).contains(weekday), let bankName else {
        cancelAllowanceReminder(id: id)
        return
      }
      guard await hasAlertPermission(), isActive() else { return }
      let date = DateComponents(hour: 9, minute: 0, weekday: weekday)
      let body = "Recuerda pedir tu mesada para «\(bankName)»."
      let requests = await center.pendingNotificationRequests()
      guard isActive(), !Task.isCancelled else { return }
      if requests.contains(where: {
        $0.identifier == id && $0.content.body == body
          && ($0.trigger as? UNCalendarNotificationTrigger)?.dateComponents == date
      }) { return }

      let content = UNMutableNotificationContent()
      content.title = "Hoy toca tu mesada"
      content.body = body
      content.sound = .default
      let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
      try? await center.add(.init(identifier: id, content: content, trigger: trigger))
      if !isActive() { cancelAllowanceReminder(id: id) }
    }

    func schedule(
      _ event: Event, id: String, reportExisting: Bool = true,
      preview: String? = nil,
      canDeliver: () -> Bool = { true }
    ) async -> Bool {
      let identifier = "\(event.rawValue).\(id)"
      let receiptKey = "scheduledFamilyNotification.\(identifier)"
      if UserDefaults.standard.bool(forKey: receiptKey) { return reportExisting }
      guard inFlight.insert(identifier).inserted else { return false }
      defer { inFlight.remove(identifier) }

      guard await hasAlertPermission(), canDeliver(), !Task.isCancelled else { return false }

      let content = UNMutableNotificationContent()
      content.title = event.title
      if let preview { content.body = preview }
      content.sound = .default
      let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
      do {
        try await center.add(request)
        UserDefaults.standard.set(true, forKey: receiptKey)
        return true
      } catch {
        return false
      }
    }

    nonisolated func userNotificationCenter(
      _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
      [.banner, .list, .sound]
    }
  }

  struct FamilyNotificationPermissionButton: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    var onAllowed: () -> Void = {}
    @State private var alertsEnabled = false
    @State private var showingSettings = false

    var body: some View {
      Button(
        alertsEnabled ? "Configurar notificaciones" : "Activar notificaciones",
        systemImage: "bell"
      ) {
        Task {
          if alertsEnabled {
            openSettings()
          } else {
            _ = try? await FamilySystemNotifications.shared.requestPermission()
            alertsEnabled = await FamilySystemNotifications.shared.hasAlertPermission()
            if alertsEnabled {
              onAllowed()
            } else {
              showingSettings = true
            }
          }
        }
      }
      .task(id: scenePhase) {
        guard scenePhase == .active else { return }
        alertsEnabled = await FamilySystemNotifications.shared.hasAlertPermission()
      }
      .alert("Notificaciones", isPresented: $showingSettings) {
        Button("Abrir Configuración", action: openSettings)
        Button("Volver", role: .cancel) {}
      } message: {
        Text("Para ver los banners, habilita las notificaciones de Cofre de Sueños en Configuración.")
      }
    }

    private func openSettings() {
      if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
    }
  }
#endif
