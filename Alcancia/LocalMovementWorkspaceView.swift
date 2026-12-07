#if DEBUG
  import Foundation
  import SwiftData
  import SwiftUI

  struct LocalMovementWorkspaceView: View {
    let role: AppRole
    let onExit: () -> Void
    let profile: () -> AnyView
    let familyStore: Result<ModelContainer, Error>
    let canAccess: () -> Bool
    let canDisplay: () -> Bool

    var body: some View {
      switch familyStore {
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
    @Query(sort: \LocalSavingsGoal.createdAt, order: .reverse) private var goals: [LocalSavingsGoal]
    @State private var goalSnapshot = SavingsGoalWorkspace.Snapshot()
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

    private var goalWorkspace: SavingsGoalWorkspace {
      SavingsGoalWorkspace(
        snapshot: goalSnapshot,
        create: { id, name, draft in
          guard let bank = LocalPiggyBank(rawValue: name) else {
            throw LocalSavingsGoals.Failure.notAllowed
          }
          try authorizedGoals().create(id: id, bank: bank, draft: draft)
          updateGoals()
        },
        update: { id, draft in
          try authorizedGoals().update(id: id, draft: draft)
          updateGoals()
        },
        complete: { id in
          try authorizedGoals().complete(id: id)
          updateGoals()
        })
    }

    private struct GoalNotice: Hashable {
      let id: UUID
      let event: FamilySystemNotifications.Event
    }

    private var goalNotices: [GoalNotice] {
      guard role == .member else { return [] }
      return goals.reversed().filter { $0.bank == .personal }.flatMap { goal in
        var events: [GoalNotice] = []
        if goal.firstReachedAt != nil {
          events.append(GoalNotice(id: goal.id, event: .goalReached))
        }
        if goal.completedByMember { events.append(GoalNotice(id: goal.id, event: .goalCompleted)) }
        return events
      }
    }

    private var visibleGoals: [SavingsGoal] {
      guard canDisplay() else { return [] }
      return goals.compactMap { goal in
        guard let bank = goal.bank, LocalSavingsGoals.canRead(bank, as: role) else { return nil }
        let available = LocalMovementLedger.balance(records, in: bank)
        return SavingsGoal(
          id: goal.id, bankName: goal.bankName, name: goal.name, available: available,
          target: goal.target, targetDate: goal.targetDate, completed: goal.completedAt != nil)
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
        .environment(\.savingsGoalWorkspace, goalWorkspace)
        .onChange(of: visibleGoals, initial: true) { _, updated in
          goalSnapshot.goals = updated
        }
        .task(id: goalNotices) { await deliverGoalNotifications() }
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

    private func updateGoals() {
      goalSnapshot.goals = visibleGoals
    }

    private func authorizedGoals() throws -> LocalSavingsGoals {
      guard canAccess() else { throw LocalSavingsGoals.Failure.notAllowed }
      return LocalSavingsGoals(context: context, role: role)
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
      await deliverGoalNotifications()
    }

    private func deliverGoalNotifications() async {
      guard scenePhase == .active, canAccess() else { return }
      for notice in goalNotices {
        guard canAccess(), await FamilySystemNotifications.shared.schedule(
          notice.event, id: notice.id.uuidString)
        else { return }
      }
    }
  }
#endif
