#if DEBUG
  import Foundation
  import SwiftData
  import SwiftUI

  struct LocalMovementWorkspaceView: View {
    let role: AppRole
    let onExit: () -> Void
    let profile: (@escaping () -> AnyView) -> AnyView
    let familyStore: Result<ModelContainer, Error>
    let family: FamilySharingStore.Membership
    let store: FamilySharingStore
    let canAccess: () -> Bool
    let canDisplay: () -> Bool
    let isSelected: () -> Bool

    var body: some View {
      switch familyStore {
      case .success(let container):
        LocalMovementWorkspaceContent(
          role: role, onExit: onExit, profile: profile, family: family, store: store,
          canAccess: canAccess, canDisplay: canDisplay, isSelected: isSelected)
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
    @State private var sync = FamilyLedgerSync()
    @State private var remoteObserverID = UUID()
    @State private var confirmingReset = false
    @State private var resetMessage = ""
    @State private var showingResetResult = false
    let role: AppRole
    let onExit: () -> Void
    let profile: (@escaping () -> AnyView) -> AnyView
    let family: FamilySharingStore.Membership
    let store: FamilySharingStore
    let canAccess: () -> Bool
    let canDisplay: () -> Bool
    let isSelected: () -> Bool

    private var workspace: MovementWorkspace {
      MovementWorkspace(snapshot: snapshot, save: save, correct: correct)
    }

    private var goalWorkspace: SavingsGoalWorkspace {
      SavingsGoalWorkspace(
        snapshot: goalSnapshot,
        create: { id, name, draft in
          guard let bank = LocalPiggyBank(rawValue: name) else {
            throw LocalSavingsGoals.Failure.notAllowed
          }
          try authorizedGoals().create(id: id, bank: bank, draft: draft)
          notifyLocalGoalEvents()
          if bank == .personal { Task { await synchronize() } }
        },
        update: { id, draft in
          try authorizedGoals().update(id: id, draft: draft)
          notifyLocalGoalEvents()
          Task { await synchronize() }
        },
        complete: { id in
          try authorizedGoals().complete(id: id)
          notifyLocalGoalEvents()
          Task { await synchronize() }
        })
    }

    private var visibleGoals: [SavingsGoal] {
      presentGoals(goals, movements: records)
    }

    private func presentGoals(_ goals: [LocalSavingsGoal], movements: [LocalMovement])
      -> [SavingsGoal]
    {
      guard canDisplay() else { return [] }
      return goals.compactMap { goal in
        guard let bank = goal.bank, LocalSavingsGoals.canRead(bank, as: role) else { return nil }
        let available = LocalMovementLedger.balance(movements, in: bank)
        return SavingsGoal(
          id: goal.id, bankName: goal.bankName, name: goal.name, available: available,
          target: goal.target, targetDate: goal.targetDate, completed: goal.completedAt != nil)
      }
    }

    var body: some View {
      HomeView(role: role, onExit: onExit, profile: { profile(sessionSettings) })
        .environment(\.movementWorkspace, workspace)
        .environment(\.savingsGoalWorkspace, goalWorkspace)
        .onChange(of: visibleGoals, initial: true) { _, updated in
          if updated != goalSnapshot.goals { goalSnapshot.goals = updated }
        }
        .onChange(of: records.map(\.id), initial: true) { _, _ in
          updateSnapshot(records)
        }
        .onChange(of: canDisplay()) { _, _ in
          updateSnapshot(records)
        }
        .onAppear {
          store.observeLedgerChanges(id: remoteObserverID) { await synchronize() }
        }
        .onDisappear {
          store.stopObservingLedgerChanges(id: remoteObserverID)
        }
        .task(id: scenePhase) {
          guard scenePhase == .active else { return }
          await deliverNotifications()
          while !Task.isCancelled {
            await synchronize()
            try? await Task.sleep(for: .seconds(30))
          }
        }
    }

    private var canChangeLedger: Bool {
      canAccess() && !sync.resetting && !sync.resetPending
    }

    private func sessionSettings() -> AnyView {
      AnyView(Group {
        Section("Preferencias") {
          FamilyNotificationPermissionButton {
            Task {
              await deliverNotifications()
              if family.isOwner { await store.refresh() }
            }
          }
          NavigationLink {
            FamilyLedgerSyncView(
              sync: sync, family: family, store: store, refresh: { await synchronize(manual: true) },
              link: { member in
                if await sync.link(member, family: family, store: store, canAccess: canAccess) {
                  await synchronize(manual: true)
                }
              })
          } label: {
            Label("Sincronización", systemImage: "icloud")
          }
        }
        if family.isOwner {
          Section {
            if sync.resetting {
              ProgressView("Borrando datos de la familia…")
            } else {
              Button("Borrar datos de la familia", systemImage: "trash", role: .destructive) {
                confirmingReset = true
              }
              .disabled(!canAccess() || store.closingFamilyID == family.familyID || sync.linking)
            }
          } footer: {
            Text("Reinicia los saldos, los movimientos y las metas de esta familia.")
          }
          .alert("¿Borrar los datos de esta familia?", isPresented: $confirmingReset) {
            Button("Cancelar", role: .cancel) {}
            Button("Borrar datos", role: .destructive) {
              Task {
                resetMessage = await sync.reset(
                  family: family, store: store, context: context, isSelected: isSelected)
                reloadSnapshots()
                showingResetResult = true
              }
            }
          } message: {
            Text(
              "Se borrarán los movimientos y las metas, incluso los gastos pendientes. "
                + "Los saldos volverán a cero cuando cada iPhone sincronice. "
                + "La familia y los miembros seguirán vinculados. El borrado es permanente."
            )
          }
          .alert("Borrado de datos", isPresented: $showingResetResult) {
            Button("Entendido", role: .cancel) {}
          } message: {
            Text(resetMessage)
          }
        }
      })
    }

    @discardableResult
    private func synchronize(manual: Bool = false) async -> Bool {
      let previousEntries = snapshot.entries
      let previousGoals = goalSnapshot.goals
      let previousSpending = sync.memberLocalSpending
      await sync.synchronize(
        family: family, store: store, context: context, manual: manual, isSelected: isSelected)
      reloadSnapshots()
      let notified = await deliverNotifications()
      return notified || previousEntries != snapshot.entries || previousGoals != goalSnapshot.goals
        || previousSpending != sync.memberLocalSpending
    }

    private func reloadSnapshots() {
      if canDisplay(),
        let storedGoals = try? context.fetch(
          FetchDescriptor<LocalSavingsGoal>(sortBy: [SortDescriptor(\.createdAt, order: .reverse)])),
        let storedMovements = try? context.fetch(
          FetchDescriptor<LocalMovement>(sortBy: [SortDescriptor(\.recordedAt, order: .reverse)]))
      {
        updateSnapshot(storedMovements)
        let updated = presentGoals(storedGoals, movements: storedMovements)
        if updated != goalSnapshot.goals { goalSnapshot.goals = updated }
      }
    }

    private func notifyLocalGoalEvents() {
      Task { await deliverNotifications() }
    }

    private func authorizedGoals() throws -> LocalSavingsGoals {
      guard canChangeLedger else { throw LocalSavingsGoals.Failure.notAllowed }
      return LocalSavingsGoals(context: context, role: role)
    }

    private func updateSnapshot(_ movements: [LocalMovement]) {
      let entries = canDisplay() ? movements.compactMap(present) : []
      if entries != snapshot.entries { snapshot.entries = entries }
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
      guard canChangeLedger else { throw LocalMovementLedger.Failure.notAllowed }
      guard let bank = LocalPiggyBank(rawValue: name),
        let minorUnits = LocalMovementLedger.minorUnits(from: amount), kind != .correction
      else { throw LocalMovementLedger.Failure.invalidMovement }
      try LocalMovementLedger(context: context).record(
        id: id, bank: bank, kind: kind == .deposit ? .deposit : .expense,
        unsignedMinorUnits: minorUnits, concept: concept, role: role, date: date)
      if bank == .personal {
        Task { await synchronize() }
      } else {
        Task { await deliverNotifications() }
      }
    }

    private func correct(_ id: UUID) throws {
      guard canChangeLedger else { throw LocalMovementLedger.Failure.notAllowed }
      guard let record = records.first(where: { $0.id == id })
      else { throw LocalMovementLedger.Failure.invalidMovement }
      try LocalMovementLedger(context: context).correct(record, role: role)
      if family.isOwner && record.bank == .personal { Task { await synchronize() } }
    }

    @discardableResult
    private func deliverNotifications() async -> Bool {
      guard canChangeLedger, await FamilySystemNotifications.shared.hasAlertPermission(),
        canChangeLedger
      else { return false }
      let movements = (try? context.fetch(
        FetchDescriptor<LocalMovement>(sortBy: [SortDescriptor(\.recordedAt)]))) ?? []
      let goals = (try? context.fetch(
        FetchDescriptor<LocalSavingsGoal>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
      var delivered = false
      let notifications = FamilySystemNotifications.shared
      for entry in movements {
        guard canChangeLedger else { return delivered }
        if role == .administrator && entry.kind == .expense && entry.fromMember {
          let posted = await notifications.schedule(
            .memberExpense, id: entry.id.uuidString, reportExisting: false,
            canDeliver: { canChangeLedger })
          delivered = delivered || posted
        } else if role == .member && entry.kind == .deposit
          && (entry.bank == .personal || entry.bank == .shared)
        {
          let posted = await notifications.schedule(
            .depositReceived, id: entry.id.uuidString, reportExisting: false,
            canDeliver: { canChangeLedger })
          delivered = delivered || posted
        }
      }
      if role == .member {
        for goal in goals where goal.bank == .personal {
          guard canChangeLedger else { return delivered }
          if goal.firstReachedAt != nil {
            let posted = await notifications.schedule(
              .goalReached, id: goal.id.uuidString, reportExisting: false,
              canDeliver: { canChangeLedger })
            delivered = delivered || posted
          }
          if goal.completedByMember && canChangeLedger {
            let posted = await notifications.schedule(
              .goalCompleted, id: goal.id.uuidString, reportExisting: false,
              canDeliver: { canChangeLedger })
            delivered = delivered || posted
          }
        }
      }
      return delivered
    }
  }
#endif
