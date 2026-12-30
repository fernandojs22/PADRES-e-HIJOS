// Modo sencillo del administrador: pantalla anterior al diseño infantil.
#if DEBUG || FAMILY_ICLOUD
import Foundation
import SwiftUI
import UIKit
import UserNotifications

  struct ClassicFamilyNotificationSettingsView: View {
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    let onAllowed: () -> Void

    @State private var working = false
    @State private var alertsEnabled = false
    @State private var message: String?

    var body: some View {
      Form {
        if family.isOwner {
          if let preferences = store.notificationPreferences(for: family) {
            Section("Administrador") {
              setting(.memberJoined, preferences: preferences)
              setting(.memberExpense, preferences: preferences)
            }
            Section {
              setting(.depositReceived, preferences: preferences)
              setting(.allowanceReminder, preferences: preferences)
              setting(.goalReached, preferences: preferences)
              setting(.goalCompleted, preferences: preferences)
            } header: {
              Text("Miembro")
            } footer: {
              Text("Se aplica a los miembros de esta familia al sincronizar.")
            }
          }
          if working { ProgressView("Comprobando iCloud…") }
          if let message { Text(verbatim: AppLanguage.text(message)).foregroundStyle(.secondary) }
          Section {
            if !alertsEnabled {
              Button("Activar notificaciones", systemImage: "bell") {
                Task {
                  _ = try? await FamilySystemNotifications.shared.requestPermission()
                  await checkPermission()
                }
              }
            }
            systemSettingsButton
          } header: {
            Text("Permiso en este iPhone")
          } footer: {
            Text(alertsEnabled ? "Los avisos están permitidos en este iPhone."
              : "Habilita los avisos en iOS para recibir los que estén activos.")
          }
        } else {
          systemSettingsButton
        }
      }
      .scrollContentBackground(.hidden)
      .background(ClassicPalette.background.ignoresSafeArea())
      .tint(ClassicPalette.ink)
      .navigationTitle("Configurar notificaciones")
      .navigationBarTitleDisplayMode(.inline)
      .task {
        if family.isOwner { await load() }
      }
      .task(id: scenePhase) {
        if scenePhase == .active { await checkPermission() }
      }
    }

    private var systemSettingsButton: some View {
      Button("Abrir Configuración de iOS", systemImage: "gear") {
        if let url = URL(string: UIApplication.openNotificationSettingsURLString) { openURL(url) }
      }
    }

    private func setting(
      _ event: FamilySystemNotifications.Event, preferences: FamilyNotificationPreferences
    ) -> some View {
      Toggle(event.title, isOn: Binding(
        get: { preferences.allows(event) },
        set: { enabled in Task { await update(enabled, for: event) } }))
        .disabled(working || !family.isOwner)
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
