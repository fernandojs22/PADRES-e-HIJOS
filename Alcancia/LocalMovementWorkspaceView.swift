#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import Foundation
  import SwiftData
  import SwiftUI

  struct LocalMovementWorkspaceView: View {
    let role: AppRole
    let onExit: () -> Void
    let familyStore: Result<ModelContainer, Error>
    let family: FamilySharingStore.Membership
    let store: FamilySharingStore
    let accountKey: String?
    let canAccess: () -> Bool
    let canDisplay: () -> Bool
    let isSelected: () -> Bool

    var body: some View {
      switch familyStore {
      case .success(let container):
        LocalMovementWorkspaceContent(
          role: role, onExit: onExit, family: family, store: store, accountKey: accountKey,
          canAccess: canAccess, canDisplay: canDisplay, isSelected: isSelected)
          .modelContainer(container)
      case .failure:
        ContentUnavailableView {
          Label("Movimientos no disponibles", systemImage: "tray")
        } description: {
          Text("No pudimos abrir los datos de la familia.")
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
    @State private var greetingName = ""
    @State private var allowanceRemindersActive = false
    @State private var lastPortraitUpload: (selectedAt: Double, photo: Data, uploadedAt: Date)?
    @State private var remoteObserverID = UUID()
    @State private var movementReceipt: MovementReceipt?
    @State private var pendingNoticeID: UUID?
    @State private var confirmingAdministratorExit = false
    #if DEBUG
      @State private var confirmingReset = false
      @State private var resetMessage = ""
      @State private var showingResetResult = false
    #endif
    let role: AppRole
    let onExit: () -> Void
    let family: FamilySharingStore.Membership
    let store: FamilySharingStore
    let accountKey: String?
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
        personalName: personal?.displayName,
        weeklyAllowance: { id in
          bankCatalogState.snapshot.banks.first { $0.id == id }?.weeklyAllowance?.amount
        },
        balance: { id in
          bankCatalogState.snapshot.banks.first { $0.id == id }?.balance
        })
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
      guard role == .administrator else { throw LocalSavingsGoals.Failure.notAllowed }
      if let bank = bankCatalogState.snapshot.banks.first(where: {
        $0.goals?.contains(where: { $0.id == id }) == true
      }) {
        _ = try await changeCatalogGoal(.init(requestID: UUID(), goalID: id, action: .delete), bank: bank)
      } else {
        try authorizedGoals().delete(id: id)
        reloadSnapshots()
        Task { await synchronize() }
      }
    }

    private func changeCatalogGoal(
      _ change: FamilyBank.GoalChange, bank: FamilyBank
    ) async throws -> Bool {
      try bankCatalogState.enqueue(
        .init(id: change.requestID, bankID: bank.id, action: .goal(change)),
        isActive: canQueueCatalogChanges)
      Task { await synchronize() }
      return true
    }

    private var visibleGoals: [SavingsGoal] {
      presentGoals(goals, movements: records)
    }

    private func presentGoals(_ goals: [LocalSavingsGoal], movements: [LocalMovement])
      -> [SavingsGoal]
    {
      guard canDisplay() else { return [] }
      return goals.compactMap { goal in
        guard goal.deletedAt == nil, let bank = goal.bank,
          LocalSavingsGoals.canRead(bank, as: role) else { return nil }
        let available = LocalMovementLedger.balance(movements, in: bank)
        return SavingsGoal(
          id: goal.id, bankName: goal.bankName, name: goal.name, available: available,
          target: goal.target, targetDate: goal.targetDate, completed: goal.completedAt != nil)
      }
    }

    var body: some View {
      HomeView(
        role: role, onExit: onExit, profile: { profileView() },
        bankCatalog: bankCatalogDestination,
        bankCards: {
          AnyView(FamilyBankHomeCards(
            catalog: bankCatalog, state: bankCatalogState, isActive: canDisplay,
            canWrite: canQueueCatalogChanges))
        },
        bankActions: {
          AnyView(FamilyBankHomeActions(
            catalog: bankCatalog, state: bankCatalogState,
            canAccess: canQueueCatalogChanges,
            legacy: workspace, legacyContribution: submitLegacyContribution))
        },
        administratorName: greetingName.isEmpty ? family.ownerGivenName : greetingName,
        refresh: { await synchronize(manual: true) })
        .background {
          if !family.isOwner, let profilePhotoStorageKey {
            ObservedProfilePhoto(storageKey: profilePhotoStorageKey) {
              Task { await publishMemberPortrait() }
            }
          }
        }
        .environment(\.movementReceiptHandler, { movementReceipt = $0 })
        .environment(\.movementReceiptBanner, syncBanner)
        .onChange(of: bankCatalogState.pending.count) { previous, count in
          if family.isOwner && count > previous { pendingNoticeID = UUID() }
        }
        .task(id: pendingNoticeID) {
          guard let noticeID = pendingNoticeID else { return }
          try? await Task.sleep(for: .seconds(2.5))
          guard !Task.isCancelled, pendingNoticeID == noticeID else { return }
          pendingNoticeID = nil
        }
        .task(id: movementReceipt?.id) {
          guard let receiptID = movementReceipt?.id else { return }
          try? await Task.sleep(for: .seconds(2.5))
          guard !Task.isCancelled, movementReceipt?.id == receiptID else { return }
          movementReceipt = nil
        }
        .environment(\.depositConceptsKey, depositConceptsKey)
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
        .onChange(of: store.notificationPreferences(for: family)) { _, preferences in
          if let allowanceReminderID, preferences?.allows(.allowanceReminder) != true {
            FamilySystemNotifications.shared.cancelAllowanceReminder(id: allowanceReminderID)
          }
          Task { await deliverNotifications() }
        }
        .onChange(of: canDisplay()) { _, _ in
          updateSnapshot(records)
        }
        .onAppear {
          allowanceRemindersActive = true
          if family.isOwner, let accountKey {
            greetingName = UserDefaults.standard.string(forKey: "administrator.greeting.\(accountKey)") ?? ""
          }
          if canDisplay(), let accountKey {
            bankCatalogState.restoreCache(.init(
              accountKey: accountKey, familyID: family.familyID, isOwner: family.isOwner))
          }
          store.observeLedgerChanges(id: remoteObserverID) { await synchronize() }
        }
        .onDisappear {
          allowanceRemindersActive = false
          if !family.isOwner, let allowanceReminderID {
            FamilySystemNotifications.shared.cancelAllowanceReminder(id: allowanceReminderID)
          }
          store.stopObservingLedgerChanges(id: remoteObserverID)
        }
        .task(id: scenePhase) {
          guard scenePhase == .active else { return }
          await deliverNotifications()
          var firstCheck = true
          while !Task.isCancelled {
            await synchronize()
            if firstCheck && !family.isOwner
              && !bankCatalogState.snapshot.banks.contains(where: { $0.personalOwner == nil })
            {
              try? await Task.sleep(for: .seconds(8))
              guard !Task.isCancelled else { return }
              await bankCatalogState.refresh(bankCatalog, isActive: canDisplay)
              try? await Task.sleep(for: .seconds(22))
            } else {
              try? await Task.sleep(for: .seconds(30))
            }
            firstCheck = false
          }
        }
    }

    private var syncBanner: ((String?) -> AnyView)? {
      guard canDisplay(), movementReceipt != nil || pendingNoticeID != nil
        || bankCatalogState.hasDiscardableChanges else { return nil }
      return { bankID in
        AnyView(Group {
          if let movementReceipt, bankID == nil || bankID == movementReceipt.bankID {
            movementConfirmation(movementReceipt)
          } else if bankID == nil, pendingNoticeID != nil, !bankCatalogState.pending.isEmpty {
            Label(
              "Cambios pendientes de sincronizar: \(bankCatalogState.pending.count)",
              systemImage: "clock"
            )
            .font(.footnote)
            .foregroundStyle(.secondary)
          }
          if bankID == nil, bankCatalogState.hasDiscardableChanges {
            NavigationLink {
              syncDestination
            } label: {
              Label("Revisar cambios pendientes", systemImage: "exclamationmark.circle")
                .font(.subheadline.weight(.semibold))
            }
          }
        })
      }
    }

    private var syncDestination: some View {
      FamilyLedgerSyncView(
        sync: sync, family: family, portraitStatus: $portraitStatus,
        catalogState: bankCatalogState, refresh: { await synchronize(manual: true) })
    }

    private func movementConfirmation(_ receipt: MovementReceipt) -> some View {
      let banks = bankCatalogState.confirmedSnapshot.banks
      let confirmed = sync.publishedMovementIDs.contains(receipt.id)
        || banks.contains { bank in bank.movements.contains { $0.id == receipt.id } }
      let rejected = banks.contains { $0.rejectedRequests?.contains(receipt.id) == true }
      let saved = !family.isOwner || confirmed
      let title = switch (rejected, receipt.isExpense, saved) {
        case (true, _, _): "Movimiento pendiente de revisión"
        case (false, true, true): "Gasto anotado"
        case (false, false, true): family.isOwner ? "Depósito guardado" : "Depósito anotado"
        case (false, _, false): "Pendiente de sincronizar"
      }
      let symbol = rejected ? "exclamationmark.circle" : (saved ? "checkmark.circle.fill" : "clock")
      return HStack(spacing: 12) {
        Image(systemName: symbol)
          .foregroundStyle(!rejected && saved ? .green : .orange)
          .accessibilityHidden(true)
        VStack(alignment: .leading, spacing: 3) {
          Text(title).font(.headline)
          if family.isOwner {
            Text(saved || rejected ? receipt.bankName : "Guardado en este iPhone · \(receipt.bankName)")
              .font(.subheadline)
              .foregroundStyle(.secondary)
          }
        }
        Spacer()
        Button("Cerrar aviso", systemImage: "xmark") { movementReceipt = nil }
          .labelStyle(.iconOnly)
          .padding(8)
      }
      .padding(12)
      .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }

    private var bankCatalog: FamilyBankCatalog {
      FamilyBankCatalog(store: store, family: family, expectedAccountKey: accountKey)
    }

    private func bankCatalogDestination() -> AnyView {
      AnyView(FamilyBankCatalogView(
        catalog: bankCatalog, state: bankCatalogState, isActive: canDisplay, canWrite: canQueueCatalogChanges,
        legacyDestination: workspace.personalBankAvailable
          ? {
            AnyView(PiggyBankDetailView(
              member: .xavier,
              cotitularDeposit: !family.isOwner && bankCatalogState.snapshot.contributionGrant != nil
                ? submitLegacyContribution : nil))
          } : nil,
        manualRefresh: { await synchronize(manual: true) }))
    }

    private func submitLegacyContribution(
      _ id: UUID, units: String, concept: String, date: Date
    ) async throws {
      guard canChangeLedger, sync.personalReady,
        let grant = bankCatalogState.snapshot.contributionGrant,
        let generation = bankCatalogState.snapshot.ledgerGeneration,
        let amount = LocalMovementLedger.minorUnits(from: units)
      else { throw FamilyBank.Failure.invalidAccess }
      let movement = FamilyBank.Movement(
        id: id, amount: amount, concept: concept.trimmingCharacters(in: .whitespacesAndNewlines),
        date: date, fromMember: true)
      try await sync.submitContribution(
        .init(bankID: LocalPiggyBank.personal.rawValue, grant: grant, generation: generation,
              movement: movement), family: family, store: store, canAccess: { canChangeLedger })
      Task { await synchronize() }
    }

    private func canQueueCatalogChanges() -> Bool {
      canDisplay() && !sync.resetting && !sync.resetPending
    }

    private var canChangeLedger: Bool {
      canAccess() && !sync.resetting && !sync.resetPending
    }

    private var depositConceptsKey: String? {
      guard family.isOwner, let accountKey else { return nil }
      return "depositConcepts.\(accountKey).\(family.familyID.uuidString)"
    }

    private func profileView() -> AnyView {
      AnyView(ProfileExampleView(
        role: role,
        familyManagement: {
          AnyView(FamilyProfileView(store: store, membership: family, onExit: onExit) {
            AnyView(FamilyMemberCodesView(
              store: store, family: family, catalog: bankCatalog, state: bankCatalogState,
              canEdit: canQueueCatalogChanges, isActive: canDisplay))
          })
        },
        sessionSettings: sessionSettings,
        profileDetails: profileDetails,
        onExit: onExit)
        .task(id: scenePhase) {
          guard scenePhase == .active, !family.isOwner else { return }
          await store.prepareMemberExit(for: family)
        })
    }

    private func profileDetails() -> AnyView {
      AnyView(Group {
        if let accountKey {
          Section("Datos de mi perfil") {
            if !family.isOwner {
              NavigationLink {
                FamilyBankNamesView(
                  catalog: bankCatalog, state: bankCatalogState,
                  canEdit: canQueueCatalogChanges, isActive: canDisplay)
              } label: {
                Label("Cambiar nombre de mi alcancía", systemImage: "tag")
              }
            }
            FamilyProfileFields(
              key: FamilyOnboardingProfile.photoKey(account: accountKey, family: family),
              nickname: family.isOwner ? (family.ownerNickname ?? family.ownerGivenName ?? "") : "",
              isOwner: family.isOwner, greeting: greetingName
            ) { name in
              greetingName = name
              UserDefaults.standard.set(name, forKey: "administrator.greeting.\(accountKey)")
            }
          }
        }
      })
    }

    private func sessionSettings() -> AnyView {
      AnyView(Group {
        Section("Preferencias") {
          if let depositConceptsKey {
            NavigationLink {
              DepositConceptsEditor(storageKey: depositConceptsKey)
            } label: {
              Label("Conceptos de depósito", systemImage: "list.bullet")
            }
          }
          NavigationLink {
            FamilyNotificationSettingsView(store: store, family: family) {
              Task {
                await deliverNotifications()
                if family.isOwner { await store.refresh() }
              }
            }
          } label: {
            Label("Configurar notificaciones", systemImage: "bell")
          }
          NavigationLink {
            syncDestination
          } label: {
            Label("Sincronización", systemImage: "icloud")
          }
        }
        if family.isOwner {
          Section {
            Button("Cerrar sesión", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) {
              confirmingAdministratorExit = true
            }
            .alert("¿Cerrar sesión?", isPresented: $confirmingAdministratorExit) {
              Button("Cancelar", role: .cancel) {}
              Button("Cerrar sesión", role: .destructive, action: onExit)
            } message: {
              Text("Volverás a Bienvenida. Tu cuenta de iCloud seguirá activa.")
            }
            #if DEBUG
              if sync.resetting {
                ProgressView("Borrando datos de la familia…")
              } else {
                Button("Borrar datos de la familia", systemImage: "trash", role: .destructive) {
                  confirmingReset = true
                }
                .disabled(!canAccess() || !bankCatalogState.pending.isEmpty
                          || store.closingFamilyID == family.familyID)
              }
            #endif
          } footer: {
            #if DEBUG
              Text("Reinicia los saldos, los movimientos y las metas de esta familia.")
            #endif
          }
          #if DEBUG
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
          #endif
        }
      })
    }

    @discardableResult
    private func synchronize(manual: Bool = false) async -> Bool {
      let previousEntries = snapshot.entries
      let previousGoals = goalSnapshot.goals
      let previousSpending = sync.memberLocalSpending
      let previousBanks = bankCatalogState.snapshot.banks
      if !family.isOwner { Task { await publishMemberPortrait() } }
      await bankCatalogState.refresh(bankCatalog, isActive: canDisplay)
      if queueOnboardingNickname() {
        await bankCatalogState.refresh(bankCatalog, isActive: canDisplay)
      }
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

    private func queueOnboardingNickname() -> Bool {
      guard !family.isOwner, canQueueCatalogChanges(), let profilePhotoStorageKey,
        var profile = FamilyOnboardingProfile.load(at: profilePhotoStorageKey),
        let requestID = profile.pendingNickname,
        let bank = bankCatalogState.snapshot.banks.first(where: { $0.personalOwner != nil })
      else { return false }
      do {
        if bank.displayName == profile.nickname {
          profile.pendingNickname = nil
          try profile.save(at: profilePhotoStorageKey)
          return false
        }
        try bankCatalogState.enqueue(
          .init(id: requestID, bankID: bank.id, action: .rename(profile.nickname)),
          isActive: canQueueCatalogChanges)
        profile.pendingNickname = nil
        try profile.save(at: profilePhotoStorageKey)
        return true
      } catch {
        bankCatalogState.issue = "El apodo está pendiente de sincronizar. " + error.localizedDescription
        return false
      }
    }

    private func publishMemberPortrait() async {
      guard !family.isOwner, !portraitUploadInProgress else { return }
      guard canDisplay(), !sync.resetting, !sync.resetPending else {
        portraitStatus = "Esperando la comprobación de iCloud."
        return
      }
      guard let profilePhotoStorageKey,
        let photo = UserDefaults.standard.data(forKey: profilePhotoStorageKey)
      else {
        portraitStatus = "No hay una foto seleccionada en este perfil."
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
        let published = try await bankCatalog.submitMemberPortrait(
          thumbnail,
          selectedAt: stamp > 0 ? Date(timeIntervalSince1970: stamp) : nil)
        lastPortraitUpload = (stamp, photo, .now)
        portraitStatus = published
          ? "La foto de este iPhone coincide con la de iCloud."
          : "iCloud conserva otra foto más reciente. Vuelve a elegir esta foto si quieres reemplazarla."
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
      guard role == .administrator || entry.bank == .personal,
        let title = entry.kind?.title, let kind = MovementWorkspace.Kind(rawValue: title),
        let bank = ExamplePiggyBank.allCases.first(where: { $0.name == entry.bankName })
      else { return nil }
      return MovementWorkspace.Entry(
        id: entry.id, bank: bank, kind: kind, minorUnits: entry.minorUnits, concept: entry.concept,
        date: entry.movementDate ?? entry.recordedAt, fromMember: entry.fromMember,
        reverses: entry.reverses,
        localProfileAsset: role == .member && entry.bank == .personal ? "Xavier" : nil,
        isPending: role == .member && entry.awaitsHistoryConfirmation)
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
        sync.synchronizeSavedMovement(family: family, store: store, context: context,
                                      isSelected: isSelected) {
          reloadSnapshots()
          _ = await deliverNotifications()
        }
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
      let catalog = bankCatalogState.snapshot
      let pendingBankIDs = Set(bankCatalogState.pending.map(\.bankID))
      let confirmedBanks = Dictionary(uniqueKeysWithValues: bankCatalogState.confirmedSnapshot.banks.map {
        ($0.id, Set($0.movements.map(\.id)))
      })
      return catalog.banks.flatMap { bank in
        let confirmedIDs = confirmedBanks[bank.id] ?? []
        return bank.movements.reversed().map { movement in
          MovementWorkspace.Entry(
            id: movement.id, bank: bank.personalOwner == nil ? .vacaciones : .xavier,
            kind: movement.reverses != nil ? .correction : (movement.amount < 0 ? .expense : .deposit),
            minorUnits: movement.amount, concept: movement.concept,
            date: movement.date ?? .distantPast, fromMember: movement.fromMember == true,
            reverses: movement.reverses, catalogBankID: bank.id, catalogBankName: bank.displayName,
            currency: bank.currency,
            portrait: bank.personalOwner == nil ? catalog.sharedPhotos?[bank.id] : catalog.memberPhotos?[bank.id],
            localProfileAsset: family.isOwner
              ? (catalog.ownerBankID == bank.id ? "Avatar" : nil)
              : (bank.personalOwner == nil ? nil : "Xavier"),
            bankSymbol: bank.symbol,
            isPending: pendingBankIDs.contains(bank.id) && !confirmedIDs.contains(movement.id))
        }
      }
    }

    private func correct(
      _ entry: MovementWorkspace.Entry, replacement: UInt?, concept: String?, date: Date?
    ) async throws {
      guard role == .administrator else { throw LocalMovementLedger.Failure.notAllowed }
      if let bankID = entry.catalogBankID {
        try bankCatalogState.enqueue(.init(
          id: UUID(), bankID: bankID, action: .correction(
            original: entry.id, replacement: replacement, replacementID: UUID(),
            concept: concept, date: date)),
          isActive: canQueueCatalogChanges)
        Task { await synchronize() }
      } else {
        guard canChangeLedger else { throw LocalMovementLedger.Failure.notAllowed }
        guard let record = records.first(where: { $0.id == entry.id })
        else { throw LocalMovementLedger.Failure.invalidMovement }
        try LocalMovementLedger(context: context).correct(
          record, role: role, replacement: replacement, concept: concept, date: date)
        reloadSnapshots()
        if record.bank == .personal { Task { await synchronize() } }
      }
    }

    @discardableResult
    private func deliverCatalogNotifications() async -> Bool {
      let notifications = FamilySystemNotifications.shared
      guard store.notificationPreferences(for: family) != nil else { return false }
      if !family.isOwner, let allowanceReminderID, canChangeLedger,
        !bankCatalogState.showingCachedBanks, notificationEnabled(.allowanceReminder)
      {
        let personal = bankCatalogState.confirmedSnapshot.banks.first { $0.personalOwner != nil }
        await notifications.updateAllowanceReminder(
          id: allowanceReminderID, weekday: personal?.weeklyAllowance?.weekday,
          bankName: personal?.displayName,
          isActive: { allowanceRemindersActive && canDisplay() && notificationEnabled(.allowanceReminder) })
      }
      guard canChangeLedger, !bankCatalogState.showingCachedBanks,
        await notifications.hasAlertPermission()
      else { return false }
      var delivered = false
      for bank in bankCatalogState.confirmedSnapshot.banks {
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
          let completedGoal = bank.goals?.first {
            $0.id == movement.id && $0.completedByMember
          }
          let preview: String
          if let completedGoal, event == .memberExpense {
            preview = "Se completó la meta «\(completedGoal.name)» en la alcancía de \(bank.displayName)."
          } else if event == .memberExpense {
            preview = "Se registró un gasto en la alcancía de \(bank.displayName)."
          } else {
            preview = "Se registró un depósito en «\(bank.displayName)»."
          }
          let posted = await notifications.schedule(
            event, id: bank.id + "." + movement.id.uuidString, reportExisting: false,
            preview: preview, isEnabled: { notificationEnabled(event) },
            canDeliver: { canChangeLedger })
          delivered = delivered || posted
        }
        if role == .member, bank.personalOwner != nil {
          for goal in bank.goals ?? [] {
            guard canChangeLedger else { return delivered }
            let id = bank.id + "." + goal.id.uuidString
            if goal.reached {
              let posted = await notifications.schedule(
                .goalReached, id: id, reportExisting: false,
                preview: "«\(goal.name)» en «\(bank.displayName)».",
                isEnabled: { notificationEnabled(.goalReached) },
                canDeliver: { canChangeLedger })
              delivered = delivered || posted
            }
            if goal.completedByMember {
              let posted = await notifications.schedule(
                .goalCompleted, id: id, reportExisting: false,
                preview: "Completaste «\(goal.name)» en «\(bank.displayName)».",
                isEnabled: { notificationEnabled(.goalCompleted) },
                canDeliver: { canChangeLedger })
              delivered = delivered || posted
            }
          }
        }
      }
      return delivered
    }

    private func notificationEnabled(_ event: FamilySystemNotifications.Event) -> Bool {
      store.notificationPreferences(for: family)?.allows(event) == true
    }

    private var allowanceReminderID: String? {
      accountKey.map { "weeklyAllowance.\($0).\(family.familyID.uuidString)" }
    }

    @discardableResult
    private func deliverNotifications() async -> Bool {
      guard store.notificationPreferences(for: family) != nil,
        canChangeLedger, await FamilySystemNotifications.shared.hasAlertPermission(),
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
            preview: "Se registró un gasto en «\(entry.bank?.rawValue ?? "Alcancía")».",
            isEnabled: { notificationEnabled(.memberExpense) },
            canDeliver: { canChangeLedger })
          delivered = delivered || posted
        } else if role == .member && entry.kind == .deposit
          && (entry.bank == .personal || entry.bank == .shared)
        {
          let posted = await notifications.schedule(
            .depositReceived, id: entry.id.uuidString, reportExisting: false,
            preview: "Se registró un depósito en «\(entry.bank?.rawValue ?? "Alcancía")».",
            isEnabled: { notificationEnabled(.depositReceived) },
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
              preview: "«\(goal.name)» en «\(goal.bank?.rawValue ?? "Alcancía")».",
              isEnabled: { notificationEnabled(.goalReached) },
              canDeliver: { canChangeLedger })
            delivered = delivered || posted
          }
          if goal.completedByMember && canChangeLedger {
            let posted = await notifications.schedule(
              .goalCompleted, id: goal.id.uuidString, reportExisting: false,
              preview: "«\(goal.name)» en «\(goal.bank?.rawValue ?? "Alcancía")».",
              isEnabled: { notificationEnabled(.goalCompleted) },
              canDeliver: { canChangeLedger })
            delivered = delivered || posted
          }
        }
      }
      return delivered
    }
  }
#endif
