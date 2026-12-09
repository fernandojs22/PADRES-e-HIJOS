#if DEBUG
  import CloudKit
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
    @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
    @Query(sort: \LocalMovement.recordedAt, order: .reverse) private var records: [LocalMovement]
    @State private var snapshot = MovementWorkspace.Snapshot()
    @Query(sort: \LocalSavingsGoal.createdAt, order: .reverse) private var goals: [LocalSavingsGoal]
    @State private var goalSnapshot = SavingsGoalWorkspace.Snapshot()
    @State private var sync = FamilyLedgerSync()
    @State private var bankCatalogState = FamilyBankCatalogState()
    @State private var portraitUploadInProgress = false
    @State private var portraitStatus = "Aún no se ha comprobado."
    @State private var lastPortraitUpload: (selectedAt: Double, photo: Data, uploadedAt: Date)?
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
      MovementWorkspace(
        snapshot: snapshot, personalBankAvailable: canDisplay() && sync.personalReady,
        save: save, correct: correct, catalogHistory: catalogHistory,
        catalogBanks: catalogBanks, administrator: role == .administrator)
    }

    private var goalWorkspace: SavingsGoalWorkspace {
      let personal = bankCatalogState.snapshot.banks.first { $0.personalOwner != nil }
      let linkedID = sync.personalReady ? LocalPiggyBank.personal.rawValue : nil
      return SavingsGoalWorkspace(
        snapshot: goalSnapshot, create: createGoal, update: updateGoal, complete: completeGoal,
        delete: deleteGoal, administrator: role == .administrator,
        catalogGoals: catalogGoals, availableBanks: goalBanks,
        personalBankID: personal?.id ?? linkedID,
        personalName: personal?.displayName)
    }

    private func goalBanks() -> [MovementWorkspace.BankOption] {
      guard canDisplay() else { return [] }
      var banks = catalogBanks()
      if sync.personalReady {
        banks.append(.init(
          id: LocalPiggyBank.personal.rawValue,
          name: role == .administrator ? "Alcancía vinculada" : "Mi alcancía",
          shared: false))
      }
      return banks
    }

    private func catalogGoals() -> [SavingsGoal] {
      guard canDisplay() else { return [] }
      return bankCatalogState.snapshot.banks.flatMap { bank in
        (bank.goals ?? []).map { goal in
          SavingsGoal(
            id: goal.id, bankName: bank.displayName, name: goal.name, available: bank.balance,
            target: goal.target, targetDate: goal.targetDate, completed: goal.completed,
            catalogBankID: bank.id, catalogShared: bank.personalOwner == nil,
            currency: bank.currency)
        }
      }
    }

    private func createGoal(
      _ id: UUID, bankID: String, draft: SavingsGoalDraft
    ) async throws -> Bool {
      if let bank = bankCatalogState.snapshot.banks.first(where: { $0.id == bankID }) {
        return try await changeCatalogGoal(.init(requestID: id, goalID: id, action: .create,
                                                 draft: draft), bank: bank)
      }
      guard let bank = LocalPiggyBank(rawValue: bankID),
        bank != .personal || sync.personalReady
      else { throw LocalSavingsGoals.Failure.notAllowed }
      try authorizedGoals().create(id: id, bank: bank, draft: draft)
      notifyLocalGoalEvents()
      if bank == .personal { Task { await synchronize() } }
      return true
    }

    private func updateGoal(_ id: UUID, draft: SavingsGoalDraft) async throws -> Bool {
      if let bank = bankCatalogState.snapshot.banks.first(where: {
        $0.goals?.contains(where: { $0.id == id }) == true
      }) {
        return try await changeCatalogGoal(.init(requestID: UUID(), goalID: id, action: .update,
                                                 draft: draft), bank: bank)
      }
      try authorizedGoals().update(id: id, draft: draft)
      notifyLocalGoalEvents()
      Task { await synchronize() }
      return true
    }

    private func completeGoal(_ id: UUID) async throws -> Bool {
      if let bank = bankCatalogState.snapshot.banks.first(where: {
        $0.goals?.contains(where: { $0.id == id }) == true
      }) {
        return try await changeCatalogGoal(.init(requestID: UUID(), goalID: id, action: .complete),
                                           bank: bank)
      }
      try authorizedGoals().complete(id: id)
      notifyLocalGoalEvents()
      Task { await synchronize() }
      return true
    }

    private func deleteGoal(_ id: UUID) async throws {
      guard role == .administrator, canChangeLedger, !bankCatalogState.showingCachedBanks,
        let bank = bankCatalogState.snapshot.banks.first(where: {
          $0.goals?.contains(where: { $0.id == id && !$0.completed }) == true
        })
      else { throw LocalSavingsGoals.Failure.notAllowed }
      if let updated = try await bankCatalog.changeGoal(
        .init(requestID: UUID(), goalID: id, action: .delete), in: bank), canDisplay()
      {
        bankCatalogState.addConfirmed(updated)
      }
      Task { await bankCatalogState.refresh(bankCatalog, isActive: canDisplay) }
    }

    private func changeCatalogGoal(
      _ change: FamilyBank.GoalChange, bank: FamilyBank
    ) async throws -> Bool {
      guard canChangeLedger, !bankCatalogState.showingCachedBanks
      else { throw LocalSavingsGoals.Failure.notAllowed }
      if let updated = try await bankCatalog.changeGoal(change, in: bank), canDisplay() {
        bankCatalogState.addConfirmed(updated)
        Task {
          await bankCatalogState.refresh(bankCatalog, isActive: canDisplay)
          _ = await deliverNotifications()
        }
      }
      return family.isOwner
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
      HomeView(
        role: role, onExit: onExit, profile: { profile(sessionSettings) },
        bankCatalog: bankCatalogDestination,
        bankCards: {
          AnyView(FamilyBankHomeCards(
            catalog: bankCatalog, state: bankCatalogState, isActive: canDisplay))
        },
        bankActions: {
          AnyView(FamilyBankHomeActions(
            catalog: bankCatalog, state: bankCatalogState,
            canAccess: { canChangeLedger && !bankCatalogState.showingCachedBanks },
            legacy: workspace))
        },
        bankActivity: {
          AnyView(FamilyBankRecentActivity(
            state: bankCatalogState, administrator: role == .administrator, canDisplay: canDisplay))
        })
        .background {
          if !family.isOwner, let profilePhotoStorageKey {
            ObservedProfilePhoto(storageKey: profilePhotoStorageKey) {
              Task { await publishMemberPortrait() }
            }
          }
        }
        .environment(\.movementWorkspace, workspace)
        .environment(\.savingsGoalWorkspace, goalWorkspace)
        .onChange(of: visibleGoals, initial: true) { _, updated in
          if updated != goalSnapshot.goals { goalSnapshot.goals = updated }
        }
        .onChange(of: records.map(\.id), initial: true) { _, _ in
          updateSnapshot(records)
        }
        .onChange(of: bankCatalogState.snapshot.banks) { _, _ in
          Task { await deliverCatalogNotifications() }
        }
        .onChange(of: canDisplay()) { _, _ in
          updateSnapshot(records)
        }
        .onAppear {
          if canDisplay(), let accountKey = store.accountLedgerKey {
            bankCatalogState.restoreCache(.init(
              accountKey: accountKey, familyID: family.familyID, isOwner: family.isOwner))
          }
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

    private var bankCatalog: FamilyBankCatalog {
      FamilyBankCatalog(store: store, family: family)
    }

    private func bankCatalogDestination() -> AnyView {
      AnyView(FamilyBankCatalogView(
        catalog: bankCatalog, state: bankCatalogState, isActive: canDisplay,
        legacyDestination: workspace.personalBankAvailable
          ? { AnyView(PiggyBankDetailView(member: .xavier)) } : nil))
    }

    private var canChangeLedger: Bool {
      canAccess() && !sync.resetting && !sync.resetPending
    }

    private func sessionSettings() -> AnyView {
      AnyView(Group {
        Section(family.isOwner ? "Alcancías" : "Mi alcancía") {
          NavigationLink {
            FamilyBankNamesView(
              catalog: bankCatalog, state: bankCatalogState,
              canEdit: { canChangeLedger }, isActive: canDisplay)
          } label: {
            Label(family.isOwner ? "Nombres de alcancías" : "Cambiar nombre de mi alcancía",
                  systemImage: "tag")
          }
        }
        Section("Preferencias") {
          FamilyNotificationPermissionButton {
            Task {
              await deliverNotifications()
              if family.isOwner { await store.refresh() }
            }
          }
          NavigationLink {
            FamilyLedgerSyncView(
              sync: sync, family: family, portraitStatus: $portraitStatus,
              catalogState: bankCatalogState,
              refresh: {
                await synchronize(manual: true)
                if !family.isOwner { await publishMemberPortrait() }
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
              .disabled(!canAccess() || store.closingFamilyID == family.familyID)
            }
          } footer: {
            Text("Reinicia los saldos, los movimientos y las metas de esta familia.")
          }
          .alert("¿Borrar los datos de esta familia?", isPresented: $confirmingReset) {
            Button("Cancelar", role: .cancel) {}
            Button("Borrar datos", role: .destructive) {
              Task {
                bankCatalogState.clearCache()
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
      let previousBanks = bankCatalogState.snapshot.banks
      await bankCatalogState.refresh(bankCatalog, isActive: canDisplay)
      if !family.isOwner && !manual { Task { await publishMemberPortrait() } }
      let catalogNotified = canChangeLedger ? await deliverCatalogNotifications() : false
      await sync.synchronize(
        family: family, store: store, context: context, manual: manual, isSelected: isSelected)
      reloadSnapshots()
      let notified = await deliverNotifications()
      return catalogNotified || notified || previousEntries != snapshot.entries
        || previousGoals != goalSnapshot.goals
        || previousSpending != sync.memberLocalSpending
        || previousBanks != bankCatalogState.snapshot.banks
    }

    private func publishMemberPortrait() async {
      guard !family.isOwner, !portraitUploadInProgress else { return }
      guard canChangeLedger, !bankCatalogState.showingCachedBanks else {
        portraitStatus = "Esperando la comprobación de iCloud."
        return
      }
      guard let profilePhotoStorageKey,
        let photo = UserDefaults.standard.data(forKey: profilePhotoStorageKey)
      else {
        portraitStatus = "No hay una foto seleccionada en este perfil."
        return
      }
      guard let bank = bankCatalogState.snapshot.banks.first(where: { $0.personalOwner != nil })
      else {
        portraitStatus = "Esperando la alcancía personal."
        return
      }
      let stamp = UserDefaults.standard.double(forKey: profilePhotoStorageKey + ".updatedAt")
      if let lastPortraitUpload, lastPortraitUpload.photo == photo,
        lastPortraitUpload.selectedAt == stamp, Date.now.timeIntervalSince(lastPortraitUpload.uploadedAt) < 120
      { return }
      guard let thumbnail = FamilyBankPortrait.thumbnail(from: photo) else {
        portraitStatus = "No se pudo preparar la miniatura."
        return
      }

      portraitStatus = "Enviando la foto a iCloud…"
      portraitUploadInProgress = true
      defer { portraitUploadInProgress = false }
      do {
        try await bankCatalog.submitMemberPortrait(
          thumbnail, for: bank.id,
          selectedAt: stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil)
        lastPortraitUpload = (stamp, photo, .now)
        portraitStatus = "Foto comprobada en iCloud."
        if UserDefaults.standard.data(forKey: profilePhotoStorageKey) != photo {
          portraitUploadInProgress = false
          await publishMemberPortrait()
        }
      } catch {
        if let cloudError = error as? CKError {
          portraitStatus = "No se pudo enviar la foto. Código iCloud \(cloudError.code.rawValue)."
        } else {
          portraitStatus = "No se pudo enviar la foto. \(error.localizedDescription)"
        }
      }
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
      guard canChangeLedger, role == .administrator || sync.personalReady
      else { throw LocalSavingsGoals.Failure.notAllowed }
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
      guard bank != .personal || sync.personalReady else {
        throw FamilyLedgerSync.Failure.waitingForMembership
      }
      try LocalMovementLedger(context: context).record(
        id: id, bank: bank, kind: kind == .deposit ? .deposit : .expense,
        unsignedMinorUnits: minorUnits, concept: concept, role: role, date: date)
      if bank == .personal {
        Task { await synchronize() }
      } else {
        Task { await deliverNotifications() }
      }
    }

    private func catalogBanks() -> [MovementWorkspace.BankOption] {
      guard canDisplay() else { return [] }
      return bankCatalogState.snapshot.banks.map {
        .init(id: $0.id, name: $0.displayName, shared: $0.personalOwner == nil)
      }
    }

    private func catalogHistory() -> [MovementWorkspace.Entry] {
      guard canDisplay() else { return [] }
      return bankCatalogState.snapshot.banks.flatMap { bank in
        bank.movements.reversed().map { movement in
          MovementWorkspace.Entry(
            id: movement.id, bank: bank.personalOwner == nil ? .vacaciones : .xavier,
            kind: movement.reverses != nil ? .correction : (movement.amount < 0 ? .expense : .deposit),
            minorUnits: movement.amount, concept: movement.concept,
            date: movement.date ?? .distantPast, fromMember: movement.fromMember == true,
            reverses: movement.reverses, catalogBankID: bank.id, catalogBankName: bank.displayName,
            currency: bank.currency)
        }
      }
    }

    private func correct(
      _ entry: MovementWorkspace.Entry, replacement: UInt?, concept: String?
    ) async throws {
      guard canChangeLedger, role == .administrator else {
        throw LocalMovementLedger.Failure.notAllowed
      }
      if let bankID = entry.catalogBankID {
        guard !bankCatalogState.showingCachedBanks else { throw FamilyBank.Failure.invalidAccess }
        try await bankCatalog.correctMovement(entry.id, in: bankID, replacement: replacement,
                                              concept: concept)
        await bankCatalogState.refresh(bankCatalog, isActive: canDisplay)
      } else {
        guard let record = records.first(where: { $0.id == entry.id })
        else { throw LocalMovementLedger.Failure.invalidMovement }
        try LocalMovementLedger(context: context).correct(
          record, role: role, replacement: replacement, concept: concept)
        if record.bank == .personal { Task { await synchronize() } }
      }
    }

    @discardableResult
    private func deliverCatalogNotifications() async -> Bool {
      let notifications = FamilySystemNotifications.shared
      guard canChangeLedger, !bankCatalogState.showingCachedBanks,
        await notifications.hasAlertPermission()
      else { return false }
      var delivered = false
      for bank in bankCatalogState.snapshot.banks {
        for movement in bank.movements where movement.reverses == nil {
          guard canChangeLedger else { return delivered }
          let event: FamilySystemNotifications.Event
          if role == .member && movement.amount > 0 {
            event = .depositReceived
          } else if role == .administrator && movement.amount < 0 && movement.fromMember == true {
            event = .memberExpense
          } else {
            continue
          }
          let posted = await notifications.schedule(
            event, id: bank.id + "." + movement.id.uuidString, reportExisting: false,
            canDeliver: { canChangeLedger })
          delivered = delivered || posted
        }
        if role == .member, bank.personalOwner != nil {
          for goal in bank.goals ?? [] {
            guard canChangeLedger else { return delivered }
            let id = bank.id + "." + goal.id.uuidString
            if goal.reached {
              let posted = await notifications.schedule(
                .goalReached, id: id, reportExisting: false, canDeliver: { canChangeLedger })
              delivered = delivered || posted
            }
            if goal.completedByMember {
              let posted = await notifications.schedule(
                .goalCompleted, id: id, reportExisting: false, canDeliver: { canChangeLedger })
              delivered = delivered || posted
            }
          }
        }
      }
      return delivered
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
      var delivered = await deliverCatalogNotifications()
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
