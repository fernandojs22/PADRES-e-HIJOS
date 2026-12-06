#if DEBUG
  import Foundation
  import SwiftData
  import SwiftUI

  struct LocalMovementWorkspaceView: View {
    let role: AppRole
    let onExit: () -> Void
    var profile: (() -> AnyView)?
    var familyStore: Result<ModelContainer, Error>?
    var canAccess: () -> Bool = { true }
    var canDisplay: () -> Bool = { true }

    var body: some View {
      switch familyStore ?? LocalMovementLedger.container {
      case .success(let container):
        LocalMovementWorkspaceContent(
          role: role, onExit: onExit, profile: profile, canAccess: canAccess, canDisplay: canDisplay)
          .modelContainer(container)
      case .failure:
        ContentUnavailableView {
          Label("Movimientos no disponibles", systemImage: "tray")
        } description: {
          Text("No pudimos abrir los datos de prueba.")
        } actions: {
          Button("Volver", action: onExit)
        }
      }
    }
  }

  private struct LocalMovementWorkspaceContent: View {
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \LocalMovement.recordedAt, order: .reverse) private var records: [LocalMovement]
    @State private var snapshot = MovementWorkspace.Snapshot()
    let role: AppRole
    let onExit: () -> Void
    let profile: (() -> AnyView)?
    let canAccess: () -> Bool
    let canDisplay: () -> Bool

    private var workspace: MovementWorkspace {
      MovementWorkspace(snapshot: snapshot, save: save, correct: correct) {
        Task { await deliverNotifications() }
      }
    }

    private var notificationIDs: [UUID] {
      records.filter { entry in
        if role == .administrator {
          return entry.kind == .expense && entry.fromMember
        }
        return entry.kind == .deposit && (entry.bank == .personal || entry.bank == .shared)
      }.map(\.id)
    }

    var body: some View {
      HomeView(role: role, onExit: onExit, profile: profile)
        .environment(\.movementWorkspace, workspace)
        .onChange(of: records.map(\.id), initial: true) { _, _ in
          updateSnapshot()
        }
        .onChange(of: canDisplay()) { _, _ in
          updateSnapshot()
        }
        .task(id: notificationIDs) { await deliverNotifications() }
        .onChange(of: scenePhase) { _, phase in
          if phase == .active { Task { await deliverNotifications() } }
        }
    }

    private func updateSnapshot() {
      snapshot.entries = canDisplay() ? records.compactMap(present) : []
    }

    private func present(_ entry: LocalMovement) -> MovementWorkspace.Entry? {
      guard role == .administrator || entry.bank == .personal || entry.bank == .shared,
        let title = entry.kind?.title, let kind = MovementWorkspace.Kind(rawValue: title),
        let bank = ExamplePiggyBank.allCases.first(where: { $0.name == entry.bankName })
      else { return nil }
      return MovementWorkspace.Entry(
        id: entry.id, bank: bank, kind: kind, minorUnits: entry.minorUnits, concept: entry.concept,
        date: entry.movementDate ?? entry.recordedAt, fromMember: entry.fromMember,
        reverses: entry.reverses)
    }

    private func save(
      id: UUID, name: String, kind: MovementWorkspace.Kind, amount: String, concept: String, date: Date
    ) throws {
      guard canAccess() else { throw LocalMovementLedger.Failure.notAllowed }
      guard let bank = LocalPiggyBank(rawValue: name),
        let minorUnits = LocalMovementLedger.minorUnits(from: amount), kind != .correction
      else { throw LocalMovementLedger.Failure.invalidMovement }
      try LocalMovementLedger(context: context).record(
        id: id, bank: bank, kind: kind == .deposit ? .deposit : .expense,
        unsignedMinorUnits: minorUnits, concept: concept, role: role, date: date)
    }

    private func correct(_ id: UUID) throws {
      guard canAccess() else { throw LocalMovementLedger.Failure.notAllowed }
      guard let record = records.first(where: { $0.id == id })
      else { throw LocalMovementLedger.Failure.invalidMovement }
      try LocalMovementLedger(context: context).correct(record, role: role)
    }

    private func deliverNotifications() async {
      guard scenePhase == .active, canAccess() else { return }
      let event: FamilySystemNotifications.Event =
        role == .administrator ? .memberExpense : .depositReceived
      for id in notificationIDs.reversed() {
        guard await FamilySystemNotifications.shared.schedule(event, id: id.uuidString)
        else { return }
      }
    }
  }
#endif
