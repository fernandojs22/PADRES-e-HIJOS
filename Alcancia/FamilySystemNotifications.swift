#if DEBUG || FAMILY_ICLOUD
  import Foundation
  import SwiftUI
  import UIKit
  import UserNotifications

  struct FamilyNotificationPreferences: Codable, Equatable {
    private var disabled: Set<String> = []

    func allows(_ event: FamilySystemNotifications.Event) -> Bool {
      !disabled.contains(event.rawValue)
    }

    mutating func set(_ enabled: Bool, for event: FamilySystemNotifications.Event) {
      if enabled {
        disabled.remove(event.rawValue)
      } else {
        disabled.insert(event.rawValue)
      }
    }
  }

  @MainActor
  final class FamilySystemNotifications: NSObject, UNUserNotificationCenterDelegate {
    enum Event: String {
      case memberJoined
      case depositReceived
      case memberExpense
      case goalReached
      case goalCompleted
      case allowanceReminder

      var title: String {
        switch self {
        case .memberJoined:
          return AppLanguage.text("Un miembro se unió a la familia")
        case .depositReceived:
          return AppLanguage.text("Recibiste un depósito")
        case .memberExpense:
          return AppLanguage.text("Un miembro registró un gasto")
        case .goalReached:
          return AppLanguage.text("Ya tienes suficiente para una meta")
        case .goalCompleted:
          return AppLanguage.text("¡Completaste una meta!")
        case .allowanceReminder:
          return AppLanguage.text("Hoy toca tu mesada")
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
      let body = AppLanguage.format("Recuerda pedir tu mesada para «%@».", bankName)
      let requests = await center.pendingNotificationRequests()
      guard isActive(), !Task.isCancelled else { return }
      if requests.contains(where: {
        $0.identifier == id && $0.content.body == body
          && ($0.trigger as? UNCalendarNotificationTrigger)?.dateComponents == date
      }) { return }

      let content = UNMutableNotificationContent()
      content.title = Event.allowanceReminder.title
      content.body = body
      content.sound = .default
      let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
      try? await center.add(.init(identifier: id, content: content, trigger: trigger))
      if !isActive() { cancelAllowanceReminder(id: id) }
    }

    func schedule(
      _ event: Event, id: String, reportExisting: Bool = true,
      preview: String? = nil,
      isEnabled: () -> Bool,
      canDeliver: () -> Bool = { true }
    ) async -> Bool {
      let identifier = "\(event.rawValue).\(id)"
      let receiptKey = "scheduledFamilyNotification.\(identifier)"
      if UserDefaults.standard.bool(forKey: receiptKey) { return reportExisting }
      guard inFlight.insert(identifier).inserted else { return false }
      defer { inFlight.remove(identifier) }

      guard !Task.isCancelled, canDeliver() else { return false }
      guard isEnabled() else {
        UserDefaults.standard.set(true, forKey: receiptKey)
        return reportExisting
      }
      guard await hasAlertPermission(), canDeliver(), !Task.isCancelled else { return false }
      guard isEnabled() else {
        UserDefaults.standard.set(true, forKey: receiptKey)
        return reportExisting
      }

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

    func deliverCatalog(
      _ banks: [FamilyBank], isOwner: Bool, isEnabled: (Event) -> Bool,
      canDeliver: () -> Bool
    ) async -> Bool {
      guard canDeliver(), await hasAlertPermission()
      else { return false }
      var delivered = false
      for bank in banks {
        for movement in bank.movements where movement.reverses == nil {
          guard canDeliver() else { return delivered }
          let event: FamilySystemNotifications.Event
          if !isOwner && movement.amount > 0 {
            event = .depositReceived
          } else if isOwner && movement.amount < 0 && movement.fromMember == true {
            event = .memberExpense
          } else {
            continue
          }
          let completedGoal = bank.goals?.first {
            $0.id == movement.id && $0.completedByMember
          }
          let preview: String
          if let completedGoal, event == .memberExpense {
            preview = AppLanguage.format(
              "Se completó la meta «%@» en la alcancía de %@.", completedGoal.name, bank.displayName)
          } else if event == .memberExpense {
            preview = AppLanguage.format("Se registró un gasto en la alcancía de %@.", bank.displayName)
          } else {
            preview = AppLanguage.format("Se registró un depósito en «%@».", bank.displayName)
          }
          let posted = await schedule(
            event, id: bank.id + "." + movement.id.uuidString, reportExisting: false,
            preview: preview, isEnabled: { isEnabled(event) },
            canDeliver: canDeliver)
          delivered = delivered || posted
        }
        if !isOwner, bank.personalOwner != nil {
          for goal in bank.goals ?? [] {
            guard canDeliver() else { return delivered }
            let id = bank.id + "." + goal.id.uuidString
            if goal.reached {
              let posted = await schedule(
                .goalReached, id: id, reportExisting: false,
                preview: AppLanguage.format("«%@» en «%@».", goal.name, bank.displayName),
                isEnabled: { isEnabled(.goalReached) },
                canDeliver: canDeliver)
              delivered = delivered || posted
            }
            if goal.completedByMember {
              let posted = await schedule(
                .goalCompleted, id: id, reportExisting: false,
                preview: AppLanguage.format("Completaste «%@» en «%@».", goal.name, bank.displayName),
                isEnabled: { isEnabled(.goalCompleted) },
                canDeliver: canDeliver)
              delivered = delivered || posted
            }
          }
        }
      }
      return delivered
    }

    nonisolated func userNotificationCenter(
      _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
      [.banner, .list, .sound]
    }
  }

  struct FamilyNotificationSettingsView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    let onAllowed: () -> Void

    @State private var working = false
    @State private var alertsEnabled = false
    @State private var message: String?

    var body: some View {
      DreamPage(
        title: Text("Notificaciones"), subtitle: Text("Elige qué avisos recibir"),
        banner: DreamBanner(
          title: Text("Avisos de la familia"),
          detail: Text("Para no olvidar la mesada ni las metas."), art: .picture("🔔"),
          tabletOnly: true)
      ) {
        if family.isOwner, let preferences = store.notificationPreferences(for: family) {
          group("Administrador", [.memberJoined, .memberExpense], preferences: preferences)
        }
        permissionCard
      } secondary: {
        if family.isOwner {
          if let preferences = store.notificationPreferences(for: family) {
            group(
              "Miembro", [.depositReceived, .allowanceReminder, .goalReached, .goalCompleted],
              preferences: preferences)
            DreamCaption("Se aplica a los miembros de esta familia al sincronizar.")
          }
          if working {
            DreamStatusCard(title: Text("Comprobando iCloud…"), working: true)
          }
          if let message {
            DreamStatusCard(
              title: Text(verbatim: AppLanguage.text(message)), systemImage: "info", color: .sun)
          }
        }
      }
      .navigationTitle("Configurar notificaciones")
      .task {
        if family.isOwner { await load() }
      }
      .task(id: scenePhase) {
        if scenePhase == .active { await checkPermission() }
      }
    }

    private var permissionCard: some View {
      VStack(spacing: 10) {
        if family.isOwner {
          DreamRow(
            title: Text(isPadDevice ? "Permiso en este iPad" : "Permiso en este iPhone"),
            detail: alertsEnabled
              ? Text(isPadDevice ? "Los avisos están permitidos en este iPad." : "Los avisos están permitidos en este iPhone.")
              : Text("Habilita los avisos en iOS para recibir los que estén activos.")
          ) { DreamTile(systemImage: "bell.fill", color: .coral) }
          if !alertsEnabled {
            Button {
              Task {
                _ = try? await FamilySystemNotifications.shared.requestPermission()
                await checkPermission()
              }
            } label: {
              DreamButtonLabel("Activar notificaciones", systemImage: "bell.fill", tone: .blue)
            }
            .buttonStyle(DreamPressStyle())
          }
        }
        Button {
          if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
        } label: {
          DreamButtonLabel("Abrir Configuración de iOS", systemImage: "gearshape.fill", tone: .soft)
        }
        .buttonStyle(DreamPressStyle())
      }
      .dreamCard(padding: 12)
    }

    private func group(
      _ title: LocalizedStringKey, _ events: [FamilySystemNotifications.Event],
      preferences: FamilyNotificationPreferences
    ) -> some View {
      VStack(alignment: .leading, spacing: 2) {
        DreamFieldLabel(title: title)
        ForEach(events, id: \.self) { event in
          setting(event, preferences: preferences)
          if event != events.last { DreamDivider() }
        }
      }
      .dreamCard(padding: 14)
    }

    private func setting(
      _ event: FamilySystemNotifications.Event, preferences: FamilyNotificationPreferences
    ) -> some View {
      let tile = Self.tile(for: event)
      return DreamToggleRow(title: Text(verbatim: event.title), isOn: Binding(
        get: { preferences.allows(event) },
        set: { enabled in Task { await update(enabled, for: event) } })
      ) { DreamTile(systemImage: tile.0, color: tile.1) }
      .disabled(working || !family.isOwner)
    }

    private static func tile(
      for event: FamilySystemNotifications.Event
    ) -> (String, DreamTileColor) {
      switch event {
      case .memberJoined: ("person.badge.plus", .lilac)
      case .memberExpense: ("pencil", .coral)
      case .depositReceived: ("plus.circle.fill", .blue)
      case .allowanceReminder: ("calendar", .sun)
      case .goalReached: ("target", .teal)
      case .goalCompleted: ("star.fill", .green)
      }
    }

    private func load() async {
      guard !working else { return }
      working = true
      defer { working = false }
      do {
        try await store.refreshNotificationPreferences(for: family)
      } catch {
        message = "No pudimos comprobar las preferencias en iCloud."
      }
    }

    private func update(_ enabled: Bool, for event: FamilySystemNotifications.Event) async {
      guard !working, family.isOwner else { return }
      working = true
      message = nil
      defer { working = false }
      do {
        try await store.updateNotificationPreference(enabled, for: event, in: family)
      } catch {
        message = "No se pudo guardar el cambio. Vuelve a intentarlo."
      }
    }

    private func checkPermission() async {
      let previouslyEnabled = alertsEnabled
      alertsEnabled = await FamilySystemNotifications.shared.hasAlertPermission()
      if alertsEnabled && !previouslyEnabled { onAllowed() }
    }
  }
#endif
