#if DEBUG || FAMILY_ICLOUD
  import BackgroundTasks
  import CloudKit
  import Observation
  import SwiftUI
  import UIKit

  @MainActor
  @Observable
  final class FamilyBankCatalogState {
    private(set) var confirmedSnapshot = FamilyBankCatalog.Snapshot()
    private(set) var pending: [FamilyBankPendingChange] = []
    private var sentMemberRequests = Set<UUID>()
    private var queueReadable = false
    private let persistsCache: Bool

    init(persistsCache: Bool = true) {
      self.persistsCache = persistsCache
    }

    var snapshot: FamilyBankCatalog.Snapshot {
      var visible = confirmedSnapshot
      guard let cache else { return visible }
      guard let generation = confirmedSnapshot.ledgerGeneration else { return visible }
      for change in pending where change.ledgerGeneration == generation {
        if case .create(let bank, _) = change.action,
          !visible.banks.contains(where: { $0.id == bank.id })
        {
          visible.banks.append(bank)
          continue
        }
        guard let index = visible.banks.firstIndex(where: { $0.id == change.bankID })
        else { continue }
        guard visible.banks[index].rejectedRequests?.contains(change.id) != true,
          change.contributionGrant == nil || change.contributionGrant == visible.contributionGrant
        else { continue }
        _ = try? change.apply(to: &visible.banks[index], isOwner: cache.isOwner)
      }
      return visible
    }
    var administratorBanks: [FamilyBank] {
      let visible = snapshot
      return visible.banks.sorted { first, second in
        let firstOrder = bankOrder(first, ownerBankID: visible.ownerBankID)
        let secondOrder = bankOrder(second, ownerBankID: visible.ownerBankID)
        if firstOrder != secondOrder { return firstOrder < secondOrder }
        let order = first.displayName.localizedStandardCompare(second.displayName)
        return order == .orderedSame ? first.id < second.id : order == .orderedAscending
      }
    }

    private func bankOrder(_ bank: FamilyBank, ownerBankID: String?) -> Int {
      if bank.id == ownerBankID { return 0 }
      return bank.personalOwner == nil ? 2 : 1
    }

    private(set) var busy = false
    private var refreshTask: Task<Void, Never>?
    private var backgroundExecution: FamilyBackgroundExecution?
    private var refreshAfterWrite = false
    private var retryNetworkFailure = false
    private(set) var backgroundRetryAfter: TimeInterval?
    private(set) var confirmedBackgroundRead = false
    private var removingMember = false
    private var savingSharedPhoto = false
    private(set) var showingCachedBanks = false
    private var cache: FamilyBankCache?
    private var generation = 0
    var issue: String?

    func restoreCache(_ cache: FamilyBankCache) {
      guard self.cache == nil else { return }
      self.cache = cache
      do {
        pending = try cache.pendingChanges()
        queueReadable = true
      } catch {
        issue = "No se pudo abrir la lista de cambios guardados."
      }
      guard confirmedSnapshot.banks.isEmpty, let saved = cache.contents(), !saved.banks.isEmpty
      else { return }
      confirmedSnapshot = .init(
        banks: saved.banks, members: saved.members?.map(\.confirmed) ?? [], memberPhotos: saved.memberPhotos, ownerBankID: saved.ownerBankID,
        ledgerGeneration: saved.ledgerGeneration)
      showingCachedBanks = true
    }

    func clearCache() {
      generation += 1
      refreshTask?.cancel()
      cache?.clear()
      confirmedSnapshot = .init()
      showingCachedBanks = false
    }

    func showResetBanks(_ snapshot: FamilyBankCatalog.Snapshot) {
      showConfirmed(snapshot)
      issue = nil
    }

    func createShared(
      id: UUID, name: String, currency: String, symbol: String, amount: Int,
      members: [FamilySharingStore.ConfirmedMember], isActive: () -> Bool
    ) throws {
      guard isActive(), let cache, cache.isOwner, queueReadable,
        let generation = confirmedSnapshot.ledgerGeneration,
        !name.isEmpty, name.count <= 60, ["DOP", "USD"].contains(currency),
        FamilyBank.symbols.contains(symbol), (0...100_000_000).contains(amount),
        !members.isEmpty, members.allSatisfy({ snapshot.members.contains($0) })
      else { throw FamilyBank.Failure.invalidBank }
      guard !pending.contains(where: { $0.id == id }) else { return }
      let initial = FamilyBank.Movement(id: id, amount: amount, concept: "Saldo inicial")
      let bank = FamilyBank(
        id: id.uuidString, name: name, currency: currency, personalOwner: nil,
        movements: amount == 0 ? [] : [initial], symbol: symbol)
      let updated = pending + [.init(
        id: id, bankID: bank.id, action: .create(bank, members.map(FamilyBankPendingChange.Member.init)),
        ledgerGeneration: generation)]
      try cache.savePendingChanges(updated)
      pending = updated
      FamilyBackgroundUpdates.scheduleQueueRetry()
    }

    func enqueue(_ change: FamilyBankPendingChange, isActive: () -> Bool) throws {
      guard isActive(), let cache, queueReadable,
        let generation = confirmedSnapshot.ledgerGeneration,
        var bank = snapshot.banks.first(where: { $0.id == change.bankID })
      else { throw FamilyBank.Failure.invalidAccess }
      guard !pending.contains(where: { $0.id == change.id }) else { return }
      try change.apply(to: &bank, isOwner: cache.isOwner)
      var change = change
      change.ledgerGeneration = generation
      let updated = pending + [change]
      try cache.savePendingChanges(updated)
      pending = updated
      FamilyBackgroundUpdates.scheduleQueueRetry()
    }

    func record(
      id: UUID, in bank: FamilyBank, units: String, concept: String, date: Date,
      expense: Bool, isActive: () -> Bool
    ) throws {
      guard let amount = LocalMovementLedger.minorUnits(from: units)
      else { throw FamilyBank.Failure.invalidBank }
      let signed = expense ? -amount : amount
      let name = concept.trimmingCharacters(in: .whitespacesAndNewlines)
      let action: FamilyBankPendingChange.Action
      if cache?.isOwner == false && (!expense || bank.personalOwner == nil) {
        guard let grant = confirmedSnapshot.contributionGrant,
          let generation = confirmedSnapshot.ledgerGeneration
        else { throw FamilyBank.Failure.invalidAccess }
        action = .contribution(.init(
          bankID: bank.id, grant: grant, generation: generation,
          movement: .init(id: id, amount: signed, concept: name, date: date, fromMember: true)))
      } else {
        action = .movement(amount: signed, concept: name, date: date)
      }
      try enqueue(.init(id: id, bankID: bank.id, action: action), isActive: isActive)
    }

    private func sendPending(
      _ catalog: FamilyBankCatalog, generation: Int, isActive: () -> Bool
    ) async throws -> Bool {
      guard let cache, queueReadable, let ledgerGeneration = confirmedSnapshot.ledgerGeneration
      else { return false }
      var catalog = catalog
      catalog.expectedGeneration = ledgerGeneration
      var projected = confirmedSnapshot.banks
      var blockedBanks = Set<String>()
      var sent = false
      for change in pending {
        guard isActive(), self.generation == generation, !Task.isCancelled else { return false }
        guard change.ledgerGeneration == ledgerGeneration else {
          issue = "Hay cambios pendientes de una versión anterior al reinicio de la familia."
          continue
        }
        guard !blockedBanks.contains(change.bankID) else { continue }
        if let grant = change.contributionGrant, grant != confirmedSnapshot.contributionGrant {
          issue = "El permiso de cotitular cambió. Revisa los cambios pendientes."
          continue
        }
        if case .create(let draft, _) = change.action {
          do {
            try await change.send(to: catalog, bank: draft)
            if !projected.contains(where: { $0.id == draft.id }) { projected.append(draft) }
            guard isActive(), self.generation == generation else { return false }
            let remaining = pending.filter { $0.id != change.id }
            if persistsCache { try cache.savePendingChanges(remaining) }
            pending = remaining
            sent = true
          } catch let error as FamilyBank.Failure {
            blockedBanks.insert(change.bankID)
            issue = AppLanguage.text("Cambio pendiente de revisión. ") + error.localizedDescription
          }
          continue
        }
        guard let index = projected.firstIndex(where: { $0.id == change.bankID }) else {
          issue = "Una alcancía de los cambios pendientes ya no está disponible."
          continue
        }
        if let confirmed = confirmedSnapshot.banks.first(where: { $0.id == change.bankID }),
          change.isConfirmed(in: confirmed)
        {
          continue
        }
        if projected[index].rejectedRequests?.contains(change.id) == true {
          blockedBanks.insert(change.bankID)
          issue = "Un cambio no pudo confirmarse. Revisa los cambios pendientes."
          continue
        }
        do {
          let beforeChange = projected[index]
          try change.apply(to: &projected[index], isOwner: cache.isOwner)
          guard !sentMemberRequests.contains(change.id) else { continue }
          try await change.send(to: catalog, bank: beforeChange)
          if !cache.isOwner { sentMemberRequests.insert(change.id) }
          sent = true
        } catch let error as FamilyBank.Failure {
          blockedBanks.insert(change.bankID)
          issue = AppLanguage.text("Cambio pendiente de revisión. ") + error.localizedDescription
        }
      }
      return sent
    }

    var hasDiscardableChanges: Bool { pending.contains(where: canDiscard) }

    private func canDiscard(_ change: FamilyBankPendingChange) -> Bool {
      guard let generation = confirmedSnapshot.ledgerGeneration else { return false }
      if let grant = change.contributionGrant, !showingCachedBanks, !busy,
        grant != confirmedSnapshot.contributionGrant
      { return true }
      return change.ledgerGeneration != generation || confirmedSnapshot.banks.contains {
        $0.id == change.bankID && $0.rejectedRequests?.contains(change.id) == true
      }
    }

    func discardRejectedChanges() throws {
      guard let cache else { return }
      let remaining = pending.filter { !canDiscard($0) }
      try cache.savePendingChanges(remaining)
      pending = remaining
      issue = nil
    }

    private func removeConfirmedChanges() throws {
      guard let cache, let generation = confirmedSnapshot.ledgerGeneration else { return }
      let remaining = pending.filter { change in
        if case .create = change.action { return true }
        return change.ledgerGeneration != generation || !confirmedSnapshot.banks.contains {
          $0.id == change.bankID && change.isConfirmed(in: $0)
        }
      }
      guard remaining.count != pending.count else { return }
      if persistsCache { try cache.savePendingChanges(remaining) }
      pending = remaining
      sentMemberRequests.formIntersection(remaining.map(\.id))
    }

    func saveSharedPhoto(
      _ data: Data, bankID: String, catalog: FamilyBankCatalog, isActive: () -> Bool
    ) async throws {
      guard let photo = FamilyBankPortrait.thumbnail(from: data) else {
        throw FamilyBank.Failure.invalidBank
      }
      guard isActive(), !savingSharedPhoto, !removingMember else {
        throw FamilyBank.Failure.invalidAccess
      }
      savingSharedPhoto = true
      defer { savingSharedPhoto = false }
      await refreshTask?.value
      try Task.checkCancellation()
      guard isActive(), !busy else { throw FamilyBank.Failure.invalidAccess }
      busy = true
      defer { busy = false }
      let startedGeneration = generation
      let confirmed = try await catalog.saveSharedPhoto(photo, bankID: bankID)
      guard isActive(), startedGeneration == generation else { return }
      var updated = confirmedSnapshot
      var photos = updated.sharedPhotos ?? [:]
      photos[bankID] = confirmed
      updated.sharedPhotos = photos
      showConfirmed(updated)
    }

    func removeSharedBank(
      _ bankID: String, catalog: FamilyBankCatalog, isActive: () -> Bool
    ) async throws {
      guard isActive(), !busy, !pending.contains(where: { $0.bankID == bankID })
      else { throw FamilyBank.Failure.invalidAccess }
      busy = true
      defer { busy = false }
      try await catalog.removeSharedBank(bankID)
      guard isActive() else { return }
      var updated = confirmedSnapshot
      updated.banks.removeAll { $0.id == bankID }
      showConfirmed(updated)
    }

    func remove(
      _ member: FamilySharingStore.ConfirmedMember, from catalog: FamilyBankCatalog,
      isActive: () -> Bool
    ) async throws {
      let key = FamilyBankCatalog.memberKey(member.id, familyID: catalog.family.familyID)
      guard !removingMember, isActive(), catalog.family.isOwner,
        !pending.contains(where: { $0.bankID == key })
      else { throw FamilyBank.Failure.invalidAccess }
      removingMember = true
      defer { removingMember = false }
      refreshTask?.cancel()
      await refreshTask?.value
      guard !busy, isActive(), !pending.contains(where: { $0.bankID == key })
      else { throw FamilyBank.Failure.invalidAccess }
      busy = true
      defer { busy = false }
      try await catalog.store.removeBankMember(member, in: catalog.family)
      guard isActive() else { return }
      var updated = confirmedSnapshot
      updated.members.removeAll { $0.id == member.id }
      updated.banks.removeAll { $0.id == key }
      showConfirmed(updated)
    }

    func synchronizeSavedMovement(_ catalog: FamilyBankCatalog, isActive: @escaping () -> Bool) {
      guard isActive() else { return }
      if refreshTask != nil {
        refreshAfterWrite = true
      }
      startRefresh(catalog, isActive: isActive)
    }

    func confirmSavedCorrection(
      _ change: FamilyBankPendingChange, catalog: FamilyBankCatalog, isActive: @escaping () -> Bool
    ) async -> Bool {
      synchronizeSavedMovement(catalog, isActive: isActive)
      let deadline = ContinuousClock.now + .seconds(12)
      while isActive(), !Task.isCancelled, refreshTask != nil,
        pending.contains(where: { $0.id == change.id }), ContinuousClock.now < deadline
      {
        try? await Task.sleep(for: .milliseconds(250))
      }
      return isActive() && confirmedSnapshot.banks.contains {
        $0.id == change.bankID && change.isConfirmed(in: $0)
      }
    }

    func refresh(
      _ catalog: FamilyBankCatalog, restartAfterCurrent: Bool = false,
      isActive: @escaping () -> Bool
    ) async {
      if let refreshTask {
        await refreshTask.value
        guard restartAfterCurrent || pending.contains(where: {
          if case .create = $0.action { return true }
          return false
        }) else { return }
      }
      guard !busy, !removingMember, !savingSharedPhoto, isActive(), !Task.isCancelled else { return }
      startRefresh(catalog, isActive: isActive)
      await refreshTask?.value
    }

    private func startRefresh(_ catalog: FamilyBankCatalog, isActive: @escaping () -> Bool) {
      guard refreshTask != nil || (!busy && !removingMember && !savingSharedPhoto) else { return }
      if !pending.isEmpty {
        FamilyBackgroundUpdates.scheduleQueueRetry()
      }
      if !pending.isEmpty, backgroundExecution == nil {
        backgroundExecution = FamilyBackgroundExecution { [weak self] in
          self?.refreshTask?.cancel()
        }
      }
      guard refreshTask == nil else { return }
      busy = true
      refreshTask = Task {
        defer {
          backgroundExecution?.finish()
          backgroundExecution = nil
          refreshAfterWrite = false
          refreshTask = nil
          busy = false
          if isActive(), pending.isEmpty {
            BGTaskScheduler.shared.cancel(
              taskRequestWithIdentifier: FamilyBackgroundUpdates.queueRetryID)
          }
        }
        repeat {
          refreshAfterWrite = false
          await refreshCatalog(catalog, isActive: isActive)
          for seconds in [2, 5] where !pending.isEmpty {
            guard retryNetworkFailure, isActive(), !Task.isCancelled else { break }
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { break }
            await refreshCatalog(catalog, isActive: isActive)
          }
        } while refreshAfterWrite && isActive() && !Task.isCancelled
      }
    }

    func refreshInBackground(_ catalog: FamilyBankCatalog, isActive: () -> Bool) async {
      await refreshCatalog(catalog, isActive: isActive)
    }

    private func refreshCatalog(_ catalog: FamilyBankCatalog, isActive: () -> Bool) async {
      let startedGeneration = generation
      retryNetworkFailure = false
      backgroundRetryAfter = nil
      confirmedBackgroundRead = false
      do {
        try await publishOwnerMovements(catalog) {
          isActive() && generation == startedGeneration && !Task.isCancelled
        }
        guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
        let updated = try await catalog.load { readable in
          guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
          var early = readable
          if !catalog.family.isOwner, early.ledgerGeneration == confirmedSnapshot.ledgerGeneration {
            early.contributionGrant = confirmedSnapshot.contributionGrant
          }
          showConfirmed(early)
        } showPersonal: { bank, ledgerGeneration in
          guard isActive(), generation == startedGeneration, !Task.isCancelled,
            bank.acceptsLedgerWrites(in: ledgerGeneration)
          else { return }
          var early = ledgerGeneration == confirmedSnapshot.ledgerGeneration
            ? confirmedSnapshot : .init(ledgerGeneration: ledgerGeneration)
          early.banks = [bank] + early.banks.filter { $0.personalOwner == nil }
          showConfirmed(early)
        }
        guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
        showConfirmed(updated)
        try removeConfirmedChanges()
        issue = nil
        if try await sendPending(catalog, generation: startedGeneration, isActive: isActive) {
          let latest = try await catalog.load(showReadable: { _ in }, showPersonal: { _, _ in })
          guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
          showConfirmed(latest)
          try removeConfirmedChanges()
        }
        confirmedBackgroundRead = true
      } catch {
        guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
        let cloudCode = (error as? CKError)?.code
        if FamilyLedgerSync.isConnectionError(error) || cloudCode == .serviceUnavailable
          || cloudCode == .requestRateLimited || cloudCode == .zoneBusy
        {
          let available = cache?.banksForOfflineDisplay(confirmedSnapshot.banks) ?? []
          confirmedSnapshot = .init(
            banks: available, members: confirmedSnapshot.members,
            memberPhotos: confirmedSnapshot.memberPhotos, ownerBankID: confirmedSnapshot.ownerBankID,
            ledgerGeneration: confirmedSnapshot.ledgerGeneration)
          showingCachedBanks = !available.isEmpty
        }
        retryNetworkFailure = cloudCode == .networkFailure
        if FamilyLedgerSync.isConnectionError(error) || cloudCode == .serviceUnavailable
            || cloudCode == .requestRateLimited || cloudCode == .zoneBusy
            || cloudCode == .serverRecordChanged
        {
          backgroundRetryAfter = max(60, (error as? CKError)?.retryAfterSeconds ?? 60)
        }
        if persistsCache, !pending.isEmpty, let backgroundRetryAfter {
          FamilyBackgroundUpdates.scheduleQueueRetry(after: backgroundRetryAfter)
        }
        issue = retryNetworkFailure
          ? "Conexión con iCloud interrumpida. El cambio sigue guardado para reintentar."
          : error.localizedDescription
      }
    }

    private func publishOwnerMovements(_ catalog: FamilyBankCatalog, isActive: () -> Bool) async throws {
      guard queueReadable else { return }
      try await catalog.publishQueuedOwnerMovements(pending, isActive: isActive) { updated in
        guard let index = confirmedSnapshot.banks.firstIndex(where: { $0.id == updated.id })
        else { return }
        confirmedSnapshot.banks[index] = updated
        storeCurrentCache()
        try removeConfirmedChanges()
      }
    }

    private func showConfirmed(_ value: FamilyBankCatalog.Snapshot) {
      if let revision = value.ledgerGeneration, let current = confirmedSnapshot.ledgerGeneration,
        revision < current
      { return }
      var updated = value
      let personalIDs = Set(value.banks.filter { $0.personalOwner != nil }.map(\.id))
      updated.memberPhotos = (value.memberPhotos ?? confirmedSnapshot.memberPhotos ?? [:])
        .filter { personalIDs.contains($0.key) }
      let sharedIDs = Set(value.banks.filter { $0.personalOwner == nil }.map(\.id))
      updated.sharedPhotos = (value.sharedPhotos ?? confirmedSnapshot.sharedPhotos ?? [:])
        .filter { sharedIDs.contains($0.key) }
      updated.ownerBankID = value.ownerBankID ?? confirmedSnapshot.ownerBankID
      updated.portraitStatus = value.portraitStatus ?? confirmedSnapshot.portraitStatus
      updated.ledgerGeneration = value.ledgerGeneration ?? confirmedSnapshot.ledgerGeneration
      let changed = confirmedSnapshot.members != updated.members || confirmedSnapshot.banks != updated.banks || confirmedSnapshot.memberPhotos != updated.memberPhotos
        || confirmedSnapshot.sharedPhotos != updated.sharedPhotos
        || confirmedSnapshot.ownerBankID != updated.ownerBankID
        || confirmedSnapshot.portraitStatus != updated.portraitStatus
        || confirmedSnapshot.ledgerGeneration != updated.ledgerGeneration
        || confirmedSnapshot.contributionGrant != updated.contributionGrant
      if changed || snapshot.members != updated.members {
        confirmedSnapshot = updated
      }
      if changed || showingCachedBanks { storeCurrentCache() }
      showingCachedBanks = false
    }

    private func storeCurrentCache() {
      guard persistsCache else { return }
      cache?.save(
        confirmedSnapshot.banks, memberPhotos: confirmedSnapshot.memberPhotos ?? [:],
        ownerBankID: confirmedSnapshot.ownerBankID,
        members: confirmedSnapshot.members.map(FamilyBankPendingChange.Member.init),
        ledgerGeneration: confirmedSnapshot.ledgerGeneration)
    }

  }

  extension FamilyBankCatalogState {
    /// Imagen de una alcancía. Solo usa las fotos que ya recibió este perfil.
    func avatar(for bank: FamilyBank, isOwner: Bool) -> BankAvatar {
      if bank.personalOwner == nil {
        return .shared(symbol: bank.symbol, photo: confirmedSnapshot.sharedPhotos?[bank.id])
      }
      guard isOwner else { return .profile(defaultAsset: "") }
      if bank.id == confirmedSnapshot.ownerBankID { return .profile(defaultAsset: "") }
      return confirmedSnapshot.memberPhotos?[bank.id].map(BankAvatar.photo) ?? .unknown
    }

    func tint(for bank: FamilyBank) -> BankTint {
      if bank.personalOwner == nil { return .sun }
      if bank.id == confirmedSnapshot.ownerBankID { return .sky }
      let members = confirmedSnapshot.banks
        .filter { $0.personalOwner != nil && $0.id != confirmedSnapshot.ownerBankID }
        .map(\.id).sorted()
      return .member(at: members.firstIndex(of: bank.id) ?? 0)
    }

    func presentation(of bank: FamilyBank, isOwner: Bool) -> BankPresentation {
      BankPresentation(
        id: bank.id, name: bank.displayName,
        balance: MovementWorkspace.amount(bank.balance, currency: bank.currency),
        shared: bank.personalOwner == nil, avatar: avatar(for: bank, isOwner: isOwner),
        tint: tint(for: bank), goal: bank.savingsGoals.first { !$0.completed })
    }
  }

  extension FamilyBank {
    var savingsGoals: [SavingsGoal] {
      (goals ?? []).map { goal in
        SavingsGoal(
          id: goal.id, bankName: displayName, name: goal.name, available: balance,
          target: goal.target, targetDate: goal.targetDate, completed: goal.completed,
          // El gasto de completar una meta lleva su mismo identificador.
          completedDate: movements.first { $0.id == goal.id }?.date,
          catalogBankID: id, catalogShared: personalOwner == nil, currency: currency,
          symbol: goal.symbol)
      }
    }
  }

  struct FamilyBankCatalogView: View {
    @Environment(\.dreamLayout) private var layout

    private enum BankFilter: String, CaseIterable {
      case all = "Todas"
      case members = "Miembros"
      case shared = "Compartidas"

      func includes(_ bank: FamilyBank) -> Bool {
        switch self {
        case .all: return true
        case .members: return bank.personalOwner != nil
        case .shared: return bank.personalOwner == nil
        }
      }
    }

    private enum Cell: Identifiable {
      case bank(FamilyBank)
      case add
      case invitations

      var id: String {
        switch self {
        case .bank(let bank): bank.id
        case .add: "cell.add"
        case .invitations: "cell.invitations"
        }
      }
    }

    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let isActive: () -> Bool
    let canWrite: () -> Bool
    var legacyDestination: (() -> AnyView)?
    var manualRefresh: (() async -> Void)?
    @State private var filter: BankFilter = .all
    @State private var creating = false
    @State private var inviting = false

    var body: some View {
      DreamScreen(
        title: Text("Tus alcancías"), subtitle: Text("Toca una para ver su dinero y sus metas.")
      ) {
        if isActive() {
          HStack(spacing: 8) {
            ForEach(BankFilter.allCases, id: \.self) { option in
              DreamChip(
                title: Text(LocalizedStringKey(option.rawValue)), selected: filter == option
              ) { filter = option }
            }
          }
          .accessibilityElement(children: .contain)
          .accessibilityLabel("Tipo de alcancía")
          let banks = state.administratorBanks.filter(filter.includes)
          let paged = banks.count > Self.pageSize
          if paged {
            bankPages(banks)
          } else if layout.isTablet {
            DreamGrid(
              items: cells(for: banks), columns: layout == .tabletLandscape ? 3 : 2, spacing: 18,
              stretchesLastRow: false
            ) { cell in
              switch cell {
              case .bank(let bank): bankLink(bank)
              case .add: addMenu(asCard: true)
              case .invitations: invitationsCard
              }
            }
          } else {
            ForEach(banks) { bankLink($0) }
          }
          if filter != .shared, let legacyDestination {
            NavigationLink(destination: legacyDestination) {
              DreamButtonLabel(
                "Alcancía vinculada anteriormente", systemImage: "link", tone: .white)
            }
            .buttonStyle(DreamPressStyle())
          }
          if banks.isEmpty, !state.busy {
            emptyMessage.dreamFont(16).foregroundStyle(Palette.muted)
          }
          if catalog.family.isOwner {
            if !layout.isTablet {
              addMenu(asCard: false)
              invitationsLink
            } else if paged {
              // Con páginas, las acciones quedan fijas debajo y siempre a la vista.
              DreamPair(spacing: 16) {
                addMenu(asCard: false)
                invitationsLink
              }
            }
          }
        }
        if state.busy && state.snapshot.banks.isEmpty {
          ProgressView("Consultando iCloud…").frame(maxWidth: .infinity)
        }
      }
      .task { await refresh() }
      .refreshable {
        if let manualRefresh { await manualRefresh() } else { await refresh() }
      }
      .sheet(isPresented: $creating) {
        NavigationStack {
          FamilyBankCreation(state: state, canWrite: canWrite, refresh: refresh)
        }
      }
      .sheet(isPresented: $inviting) {
        FamilyInvitationEmailView(store: catalog.store, membership: catalog.family) {
          inviting = false
        }
      }
    }

    private static let pageSize = 4

    /// Cuatro alcancías por página: en fila en iPad horizontal, 2 × 2 en vertical.
    private func bankPages(_ banks: [FamilyBank]) -> some View {
      let spacing: CGFloat = layout.isTablet ? 18 : 10
      return DreamPager(
        items: banks, pageSize: Self.pageSize, spacing: spacing, label: "Alcancías de la familia"
      ) { page in
        DreamGrid(
          items: page,
          columns: layout == .tabletLandscape ? Self.pageSize : (layout.isTablet ? 2 : 1),
          spacing: spacing, stretchesLastRow: false
        ) { bankLink($0) }
      }
      .id(filter)
    }

    private func cells(for banks: [FamilyBank]) -> [Cell] {
      banks.map(Cell.bank) + (catalog.family.isOwner ? [.add, .invitations] : [])
    }

    private var emptyMessage: Text {
      switch filter {
      case .shared: Text("Todavía no hay alcancías compartidas.")
      case .members where legacyDestination == nil: Text("Todavía no hay alcancías de miembros.")
      default:
        legacyDestination == nil ? Text("Todavía no hay alcancías disponibles.") : Text(verbatim: "")
      }
    }

    private func addMenu(asCard: Bool) -> some View {
      AddPiggyBankMenu(
        createTitle: "Crear alcancía compartida",
        canCreate: !state.snapshot.members.isEmpty && canWrite(), asCard: asCard,
        create: { creating = true }, invite: { inviting = true })
    }

    private var invitationsLink: some View {
      InvitationStatusLink(tone: layout.isTablet ? .ink : .lilac) {
        FamilyInvitationStatusView(
          store: catalog.store, family: catalog.family, isActive: isActive)
      }
    }

    private var invitationsCard: some View {
      VStack(alignment: .leading, spacing: 6) {
        Text("Invitaciones").dreamFont(23, .heavy, relativeTo: .title3)
        Text("Consulta quién aceptó o invita a otra persona.")
          .dreamFont(15.5, .medium, relativeTo: .subheadline).foregroundStyle(Palette.cardMuted)
        Spacer(minLength: 0)
        DreamCharacter(avatar: .asset("AnimalAdminMujer5"), size: 118)
          .frame(maxWidth: .infinity, alignment: .trailing)
          .padding(.bottom, -24)
        invitationsLink
      }
      .frame(maxHeight: .infinity, alignment: .topLeading)
      .dreamCard(Palette.lilac, padding: 18, radius: 28)
    }

    private func bankLink(_ bank: FamilyBank) -> some View {
      NavigationLink {
        FamilyBankDetail(
          bankID: bank.id, catalog: catalog, state: state, isActive: isActive, canWrite: canWrite,
          refresh: refresh)
      } label: {
        let value = state.presentation(of: bank, isOwner: catalog.family.isOwner)
        if layout.isTablet {
          DreamBankCard(bank: value, showsGoal: true).frame(minHeight: 290)
        } else {
          DreamBankRow(bank: value, showsGoal: true)
        }
      }
      .buttonStyle(DreamPressStyle())
      .accessibilityHint("Abre el detalle de la alcancía")
    }

    private func refresh() async {
      await state.refresh(catalog, isActive: isActive)
    }
  }

  struct FamilyBankHomeActions: View {
    @Environment(\.dreamLayout) private var layout
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canAccess: () -> Bool
    let legacy: MovementWorkspace

    var legacyContribution: ((UUID, String, String, Date) async throws -> Void)? = nil

    var body: some View {
      Group {
        if catalog.family.isOwner || state.snapshot.contributionGrant != nil {
          DreamPair(spacing: layout.isTablet ? 16 : 12) {
            let deposits = destinations(for: .deposit)
            if catalog.family.isOwner || !deposits.isEmpty {
              NavigationLink {
                AddMoneyView(destinations: deposits)
              } label: {
                layout.isTablet ? MovementActionLabel.depositLarge : .deposit
              }
              .disabled(deposits.isEmpty || !canAccess())
            }
            let expenses = destinations(for: .expense)
            if catalog.family.isOwner || !expenses.isEmpty {
              NavigationLink {
                RegisterExpenseView(destinations: expenses)
              } label: {
                layout.isTablet ? MovementActionLabel.expenseLarge : .expense
              }
              .disabled(expenses.isEmpty || !canAccess())
            }
          }
        } else {
          let personal = state.snapshot.banks.filter { $0.personalOwner != nil }
          ForEach(personal) { bank in
            NavigationLink {
              RegisterExpenseView(
                bankName: bank.displayName, bankID: bank.id,
                bank: state.option(for: bank, isOwner: false)
              ) { id, amount, concept, date in
                try state.record(id: id, in: bank, units: amount, concept: concept, date: date,
                                 expense: true, isActive: canAccess)
                state.synchronizeSavedMovement(catalog, isActive: canAccess)
              }
            } label: {
              MemberExpenseLabel()
            }
          }
          if personal.isEmpty && legacy.personalBankAvailable {
            NavigationLink {
              RegisterExpenseView(member: .xavier)
            } label: {
              MemberExpenseLabel()
            }
          }
        }
      }
      .buttonStyle(DreamPressStyle())
    }

    private func destinations(for kind: MovementWorkspace.Kind) -> [MovementBankDestination] {
      let banks = state.snapshot.banks
      let ordered = catalog.family.isOwner ? state.administratorBanks
        : banks.filter { $0.personalOwner != nil } + banks.filter { $0.personalOwner == nil }
      var result = ordered.map { bank in
        MovementBankDestination(
          id: bank.id, name: bank.displayName, weeklyAllowance: bank.weeklyAllowance,
          balance: bank.balance, currency: bank.currency,
          avatar: state.avatar(for: bank, isOwner: catalog.family.isOwner),
          tint: state.tint(for: bank)
        ) { id, units, concept, date in
          guard catalog.family.isOwner || state.snapshot.contributionGrant != nil
            || (kind == .expense && bank.personalOwner != nil)
          else {
            throw FamilyBank.Failure.invalidAccess
          }
          try state.record(
            id: id, in: bank, units: units, concept: concept, date: date,
            expense: kind == .expense, isActive: canAccess)
          state.synchronizeSavedMovement(catalog, isActive: canAccess)
        }
      }
      if legacy.personalBankAvailable {
        let balance = legacy.balance(for: .xavier)
        if catalog.family.isOwner {
          result.append(MovementBankDestination(
            id: "legacy-personal", name: "Alcancía vinculada", balance: balance
          ) { id, units, concept, date in
            try legacy.save(id, "Xavier", kind, units, concept, date)
          })
        } else {
          let index = ordered.firstIndex { $0.personalOwner == nil } ?? ordered.endIndex
          let name = index == 0 ? "Mi alcancía" : "Alcancía vinculada"
          let avatar = BankAvatar.profile(defaultAsset: "Xavier")
          if kind == .expense {
            result.insert(.init(
              id: "legacy-personal", name: name, balance: balance, avatar: avatar
            ) { id, units, concept, date in
              try legacy.save(id, "Xavier", kind, units, concept, date)
            }, at: index)
          } else if let legacyContribution {
            result.insert(.init(
              id: "legacy-personal", name: name, balance: balance, avatar: avatar,
              save: legacyContribution), at: index)
          }
        }
      }
      return result
    }
  }

  extension FamilyBankCatalogState {
    func option(for bank: FamilyBank, isOwner: Bool) -> MovementWorkspace.BankOption {
      .init(
        id: bank.id, name: bank.displayName, shared: bank.personalOwner == nil,
        balance: bank.balance, currency: bank.currency,
        avatar: avatar(for: bank, isOwner: isOwner), tint: tint(for: bank))
    }
  }

  struct FamilyBankHomeCards: View {
    @Environment(\.dreamLayout) private var layout

    private enum Cell: Identifiable {
      case invitation
      case bank(FamilyBank)

      var id: String {
        switch self {
        case .invitation: "cell.invitation"
        case .bank(let bank): bank.id
        }
      }
    }

    private static let pageSize = 4
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let isActive: () -> Bool
    let canWrite: () -> Bool
    @State private var inviting = false

    static func shouldShowInvitation(isOwner: Bool, hasMembers: Bool, hasOwnerBank: Bool) -> Bool {
      isOwner && !hasMembers && hasOwnerBank
    }

    var body: some View {
      VStack(spacing: 14) {
        if isActive() {
          if state.busy && state.snapshot.banks.isEmpty {
            ProgressView("Consultando alcancías…").frame(maxWidth: .infinity)
          }
          if catalog.family.isOwner {
            let cells = ownerCells
            DreamPager(
              items: cells, pageSize: Self.pageSize, spacing: layout.isTablet ? 16 : 12,
              label: "Alcancías de la familia"
            ) { page in
              grid(
                page, columns: columns(for: cells.count),
                stretches: cells.count <= Self.pageSize)
            }
          } else {
            ForEach(state.snapshot.banks.filter { $0.personalOwner == nil }) { bankLink($0) }
          }
        }
      }
      .sheet(isPresented: $inviting) {
        FamilyInvitationEmailView(store: catalog.store, membership: catalog.family) {
          inviting = false
        }
      }
    }

    private var ownerCells: [Cell] {
      let snapshot = state.snapshot
      let banks = state.administratorBanks.filter {
        snapshot.ownerBankID == nil || $0.id == snapshot.ownerBankID || $0.balance != 0
      }
      let showInvitation = Self.shouldShowInvitation(
        isOwner: true, hasMembers: !snapshot.members.isEmpty,
        hasOwnerBank: banks.contains { $0.id == snapshot.ownerBankID })
      return banks.map(Cell.bank) + (showInvitation ? [.invitation] : [])
    }

    private func columns(for count: Int) -> Int {
      layout == .tabletLandscape ? max(min(count, Self.pageSize), 1) : 2
    }

    private func grid(_ cells: [Cell], columns: Int, stretches: Bool) -> some View {
      DreamGrid(
        items: cells, columns: columns, spacing: layout.isTablet ? 16 : 12,
        stretchesLastRow: stretches
      ) { cell in
        switch cell {
        case .invitation:
          Button { inviting = true } label: {
            DreamAddCard(title: "Invitar", detail: "Invitar a otra persona")
          }
          .buttonStyle(DreamPressStyle())
        case .bank(let bank): bankLink(bank)
        }
      }
    }

    private func bankLink(_ bank: FamilyBank) -> some View {
      NavigationLink {
        FamilyBankDetail(
          bankID: bank.id, catalog: catalog, state: state, isActive: isActive, canWrite: canWrite
        ) {
          await state.refresh(catalog, isActive: isActive)
        }
      } label: {
        let value = state.presentation(of: bank, isOwner: catalog.family.isOwner)
        if catalog.family.isOwner {
          DreamBankCard(bank: value)
        } else {
          SharedBankRow(name: value.name, balance: value.balance, avatar: value.avatar)
        }
      }
      .buttonStyle(DreamPressStyle())
      .accessibilityHint("Abre el detalle de la alcancía")
    }
  }

  private struct FamilyBankCreation: View {
    @Environment(\.dismiss) private var dismiss
    let state: FamilyBankCatalogState
    let canWrite: () -> Bool
    let refresh: () async -> Void

    var body: some View {
      let members = state.snapshot.members
      let options = members.map {
        CreatePiggyBankView.SharedCreation.Member(id: $0.id.recordName, name: $0.name)
      }
      let creation = CreatePiggyBankView.SharedCreation(members: options) {
        id, name, currency, symbol, amount, selected in
        let recipients = members.filter { selected.contains($0.id.recordName) }
        try state.createShared(id: id, name: name, currency: currency, symbol: symbol,
                               amount: amount, members: recipients, isActive: canWrite)
        Task { await refresh() }
      }
      CreatePiggyBankView(sharedCreation: creation, onFinish: { dismiss() })
    }
  }

  struct FamilyBankDetail: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.movementWorkspace) private var workspace
    @Environment(\.movementReceiptBanner) private var movementReceiptBanner
    @Environment(\.returnToRoleHome) private var returnToRoleHome
    @State private var editingPhoto = false
    @State private var photoSaved = false
    @State private var confirmingRemoval = false
    @State private var editingAllowance = false
    @State private var removing = false
    @State private var removalError: String?
    let bankID: String
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let isActive: () -> Bool
    let canWrite: () -> Bool
    let refresh: () async -> Void
    var body: some View {
      if isActive(), let bank = state.snapshot.banks.first(where: { $0.id == bankID }) {
        detail(for: bank)
      } else {
        ContentUnavailableView("Alcancía no disponible", systemImage: "tray")
      }
    }

    private func detail(for bank: FamilyBank) -> some View {
      let isOwner = catalog.family.isOwner
      let canEditPhoto = isOwner && bank.personalOwner == nil && canWrite() && !removing
        && !state.showingCachedBanks
      return BankDetailScreen(
        bank: state.presentation(of: bank, isOwner: isOwner),
        editPhoto: canEditPhoto ? { editingPhoto = true } : nil,
        entries: (workspace?.historyEntries ?? []).filter { $0.bankID == bank.id },
        readOnly: !isOwner
      ) {
        if let movementReceiptBanner { movementReceiptBanner(bank.id) }
      } actions: {
        actions(for: bank)
      } extras: {
        if isOwner { allowanceCard(for: bank) }
      } goals: {
        PiggyBankGoalsSection(bank: bank.id, editable: isOwner || bank.personalOwner != nil)
      } history: {
        FamilyHistoryView(bankID: bank.id, readOnly: !isOwner)
      } footer: {
        if isOwner && bank.personalOwner == nil { sharedBankManagement(for: bank) }
      }
      .refreshable { await refresh() }
      .sheet(isPresented: $editingPhoto, onDismiss: {
        guard photoSaved else { return }
        photoSaved = false
        dismiss()
        returnToRoleHome?()
      }) {
        SharedBankPhotoEditor(
          symbol: bank.symbol ?? "sun.max.fill", current: state.snapshot.sharedPhotos?[bank.id]
        ) { data in
          try await state.saveSharedPhoto(data, bankID: bank.id, catalog: catalog, isActive: canWrite)
          photoSaved = true
          editingPhoto = false
        }
      }
      .sheet(isPresented: $editingAllowance) {
        NavigationStack {
          AllowanceEditor(allowance: bank.weeklyAllowance, currency: bank.currency) { allowance in
            try state.enqueue(.init(id: UUID(), bankID: bankID, action: .allowance(allowance)),
                              isActive: canWrite)
            Task { await refresh() }
          }
        }
      }
      .confirmationDialog("¿Eliminar esta alcancía?", isPresented: $confirmingRemoval) {
        Button("Eliminar alcancía", role: .destructive) {
          Task { await removeSharedBank() }
        }
      } message: {
        Text("Se borrarán el historial y las metas de esta alcancía y dejará de aparecer para sus miembros.")
      }
      .alert("No se pudo completar la acción", isPresented: Binding(
        get: { removalError != nil }, set: { if !$0 { removalError = nil } })
      ) {
        Button("Entendido", role: .cancel) { removalError = nil }
      } message: {
        Text(removalError ?? "")
      }
    }

    @ViewBuilder
    private func actions(for bank: FamilyBank) -> some View {
      let canDeposit = catalog.family.isOwner || state.snapshot.contributionGrant != nil
      let option = state.option(for: bank, isOwner: catalog.family.isOwner)
      if canDeposit || bank.personalOwner != nil {
        DreamPair {
          if canDeposit {
            NavigationLink {
              AddMoneyView(
                bankName: bank.displayName, bankID: bank.id, bank: option,
                weeklyAllowance: bank.weeklyAllowance
              ) { id, units, concept, date in
                try await record(id, units: units, concept: concept, date: date, in: bank)
              }
            } label: {
              MovementActionLabel.deposit
            }
          }
          NavigationLink {
            RegisterExpenseView(
              bankName: bank.displayName, bankID: bank.id, bank: option
            ) { id, units, concept, date in
              try await record(id, units: units, concept: concept, date: date, in: bank,
                               expense: true)
            }
          } label: {
            MovementActionLabel.expense
          }
        }
        .buttonStyle(DreamPressStyle())
      }
    }

    private func allowanceCard(for bank: FamilyBank) -> some View {
      HStack(spacing: 12) {
        DreamTile(systemImage: "calendar", color: .sun, size: 46)
        VStack(alignment: .leading, spacing: 1) {
          Text("Mesada semanal").dreamFont(17.5, .bold, relativeTo: .headline)
          Group {
            if let allowance = bank.weeklyAllowance {
              let amount = MovementWorkspace.amount(allowance.amount, currency: bank.currency)
              Text(verbatim: "\(amount) · \(AllowanceEditor.weekdayName(allowance.weekday))")
            } else {
              Text("Sin configurar")
            }
          }
          .dreamFont(14.5, relativeTo: .subheadline).foregroundStyle(Palette.cardMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Button { editingAllowance = true } label: {
          DreamButtonLabel(
            bank.weeklyAllowance == nil ? "Configurar" : "Cambiar", tone: .white, height: 44,
            size: 15.5)
            .frame(width: 118)
        }
        .buttonStyle(DreamPressStyle())
        .accessibilityLabel(bank.weeklyAllowance == nil ? "Configurar mesada" : "Cambiar mesada")
        .disabled(!canWrite())
      }
      .dreamCard(Palette.butter, padding: 14)
    }

    @ViewBuilder
    private func sharedBankManagement(for bank: FamilyBank) -> some View {
      SharedBankAccessEditor(
        bankID: bank.id, catalog: catalog,
        canEdit: { canWrite() && !removing && !state.showingCachedBanks },
        onSaved: { dismiss() })
      let hasPending = state.pending.contains { $0.bankID == bankID }
      Button { confirmingRemoval = true } label: {
        DreamButtonLabel(
          "Eliminar alcancía compartida", systemImage: "trash.fill", tone: .destructive)
      }
      .buttonStyle(DreamPressStyle())
      .disabled(removing || state.busy || !canWrite() || hasPending)
      if hasPending {
        Text("Sincroniza los cambios pendientes antes de eliminarla.")
          .dreamFont(14.5, relativeTo: .footnote).foregroundStyle(Palette.muted)
      }
    }

    private func removeSharedBank() async {
      guard !removing else { return }
      removing = true
      defer { removing = false }
      do {
        try await state.removeSharedBank(bankID, catalog: catalog, isActive: canWrite)
        dismiss()
        Task { await refresh() }
      } catch {
        removalError = error.localizedDescription
      }
    }

    private func record(
      _ id: UUID, units: String, concept: String, date: Date, in bank: FamilyBank,
      expense: Bool = false
    ) async throws {
      try state.record(id: id, in: bank, units: units, concept: concept, date: date,
                       expense: expense, isActive: canWrite)
      state.synchronizeSavedMovement(catalog, isActive: isActive)
    }
  }

  private struct SharedBankPhotoEditor: View {
    @Environment(\.dismiss) private var dismiss
    let symbol: String
    let current: Data?
    let save: (Data) async throws -> Void
    @State private var draft: Data?
    @State private var saving = false
    @State private var error: String?

    var body: some View {
      NavigationStack {
        Form {
          Section {
            AvatarPhotoPicker(accessibilityTitle: "Elegir de la fototeca", size: 100) {
              SharedPiggyBankAvatar(symbol: symbol, photo: draft ?? current, size: 100)
            } save: { photo in
              draft = photo
              error = nil
            }
            .frame(maxWidth: .infinity)
            .disabled(saving)
          }
          Section {
            Button {
              Task { await savePhoto() }
            } label: {
              Label(saving ? "Guardando…" : "Guardar foto", systemImage: "checkmark.circle.fill")
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .listRowBackground(Color.clear)
            .disabled(draft == nil || saving)
            if let error { Text(verbatim: AppLanguage.text(error)).foregroundStyle(.secondary) }
          }
        }
        .navigationTitle("Foto de la alcancía")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cancelar") { dismiss() }.disabled(saving)
          }
        }
      }
      .interactiveDismissDisabled(saving)
    }

    private func savePhoto() async {
      guard let draft, !saving else { return }
      saving = true
      error = nil
      defer { saving = false }
      do {
        try await save(draft)
      } catch {
        self.error = error.localizedDescription
      }
    }
  }

  private struct SharedBankAccessEditor: View {
    let bankID: String
    let catalog: FamilyBankCatalog
    let canEdit: () -> Bool
    let onSaved: () -> Void

    @State private var access: FamilyBankCatalog.SharedAccess?
    @State private var selected = Set<CKRecord.ID>()
    @State private var busy = false
    @State private var status: String?

    var body: some View {
      VStack(alignment: .leading, spacing: 12) {
        Text("Quién tiene acceso").dreamFont(20, .heavy, relativeTo: .title3)
          .accessibilityAddTraits(.isHeader)
        if let access {
          if access.members.isEmpty {
            Text("Todavía no hay miembros confirmados.").foregroundStyle(Palette.muted)
          }
          ForEach(access.members) { member in
            Toggle(member.name, isOn: Binding(
              get: { selected.contains(member.id) },
              set: { enabled in
                if enabled { selected.insert(member.id) } else { selected.remove(member.id) }
              }))
              .tint(Palette.blueFill)
              .dreamField()
              .disabled(busy || !canEdit())
          }
          if !access.members.isEmpty {
            Button(access.selected == selected ? "Volver a publicar accesos" : "Guardar accesos") {
              Task { await save(previous: access.selected) }
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .disabled(busy || !canEdit() || (access.selected.isEmpty && selected.isEmpty))
          }
        }
        if busy {
          ProgressView("Consultando iCloud…")
        } else if access == nil {
          Button("Comprobar accesos") { Task { await load() } }
            .buttonStyle(PrimaryActionButtonStyle(color: Palette.sky, labelColor: Palette.ink))
            .disabled(!canEdit())
        }
        if let status {
          Text(verbatim: AppLanguage.text(status)).dreamFont(14.5, relativeTo: .footnote)
            .foregroundStyle(Palette.muted)
        }
      }
      .dreamFont(16)
      .dreamCard()
      .task(id: bankID) { await load() }
    }

    private func load() async {
      guard !busy else { return }
      busy = true
      defer { busy = false }
      do {
        apply(try await catalog.sharedAccess(for: bankID))
        status = nil
      } catch {
        status = "No pudimos consultar los accesos. Vuelve a comprobar."
      }
    }

    private func save(previous: Set<CKRecord.ID>) async {
      guard canEdit(), !busy else { return }
      busy = true
      defer { busy = false }
      do {
        apply(try await catalog.updateSharedAccess(
          for: bankID, previous: previous, selected: selected))
        onSaved()
      } catch {
        status = "No pudimos confirmar todos los cambios. Vuelve a guardar."
      }
    }

    private func apply(_ result: FamilyBankCatalog.SharedAccess) {
      access = result
      selected = result.selected
    }
  }

  private struct AllowanceEditor: View {
    @Environment(\.dismiss) private var dismiss
    @State private var enabled: Bool
    @State private var amount: String
    @State private var weekday: Int
    @State private var error: String?
    let currency: String
    let save: (FamilyBank.WeeklyAllowance?) throws -> Void

    init(
      allowance: FamilyBank.WeeklyAllowance?, currency: String,
      save: @escaping (FamilyBank.WeeklyAllowance?) throws -> Void
    ) {
      _enabled = State(initialValue: allowance != nil)
      _amount = State(initialValue: allowance.map { String($0.amount / 100) } ?? "")
      _weekday = State(initialValue: allowance?.weekday ?? 2)
      self.currency = currency
      self.save = save
    }

    static func weekdayName(_ day: Int) -> String {
      var calendar = Calendar.current
      calendar.locale = AppLanguage.currentLocale
      let symbols = calendar.weekdaySymbols
      return symbols.indices.contains(day - 1)
        ? symbols[day - 1].capitalized(with: AppLanguage.currentLocale) : ""
    }

    private var allowance: FamilyBank.WeeklyAllowance? {
      guard enabled, let minorUnits = LocalMovementLedger.minorUnits(from: amount) else { return nil }
      let value = FamilyBank.WeeklyAllowance(amount: minorUnits, weekday: weekday)
      return value.isValid ? value : nil
    }

    var body: some View {
      DreamPage(
        title: Text("Mesada semanal"), leading: .close,
        banner: DreamBanner(
          title: Text("Dinero cada semana"), detail: Text("Elige cuánto y qué día."), art: .chest)
      ) {
        DreamToggleRow(title: Text("Activar mesada"), isOn: $enabled) {
          DreamTile(systemImage: "gift.fill", color: .lilac)
        }
        .dreamCard(padding: 12)
        if enabled {
          DreamAmountField(
            digits: $amount, currency: currency,
            quickAmounts: currency == "USD" ? [5, 10, 20] : [50, 100, 200],
            initialFocus: true)
        }
      } secondary: {
        if enabled {
          VStack(alignment: .leading, spacing: 10) {
            Text("Día de entrega").dreamFont(17.5, .bold, relativeTo: .headline)
              .accessibilityAddTraits(.isHeader)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 8)], spacing: 8) {
              ForEach(1...7, id: \.self) { day in
                DreamChip(
                  title: Text(verbatim: Self.weekdayName(day)), selected: weekday == day, fills: true
                ) {
                  weekday = day
                }
              }
            }
          }
          .dreamCard(padding: 14)
          DreamCaption("El miembro recibirá un recordatorio a las 9:00 a. m. si tiene los avisos activados.")
        }
        if let error {
          DreamStatusCard(
            title: Text(verbatim: AppLanguage.text(error)),
            systemImage: "exclamationmark.triangle.fill", color: .coral)
        }
        Button {
          do {
            try save(allowance)
            dismiss()
          } catch {
            self.error = error.localizedDescription
          }
        } label: {
          DreamButtonLabel("Guardar", systemImage: "checkmark.circle.fill")
        }
        .buttonStyle(DreamPressStyle())
        .disabled(enabled && allowance == nil)
      }
    }
  }
#endif
