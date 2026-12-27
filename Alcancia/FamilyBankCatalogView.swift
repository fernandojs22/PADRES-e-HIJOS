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
      cache?.clear()
      confirmedSnapshot = .init()
      showingCachedBanks = false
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

    func refresh(_ catalog: FamilyBankCatalog, isActive: @escaping () -> Bool) async {
      if let refreshTask {
        await refreshTask.value
        guard pending.contains(where: {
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
        } showPersonal: { bank in
          guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
          var early = confirmedSnapshot
          early.banks = [bank] + early.banks.filter { $0.personalOwner == nil }
          showConfirmed(early)
        }
        guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
        showConfirmed(updated)
        try removeConfirmedChanges()
        issue = nil
        if try await sendPending(catalog, generation: startedGeneration, isActive: isActive) {
          let latest = try await catalog.load(showReadable: { _ in }, showPersonal: { _ in })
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

  struct FamilyBankCatalogView: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isWideTablet: Bool {
      UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
        && !dynamicTypeSize.isAccessibilitySize
    }
    private enum BankFilter: String, CaseIterable {
      case all = "Todas"
      case members = "De miembros"
      case shared = "Compartidas"

      func includes(_ bank: FamilyBank) -> Bool {
        switch self {
        case .all: return true
        case .members: return bank.personalOwner != nil
        case .shared: return bank.personalOwner == nil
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
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text("Tus alcancías").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
          Text("Aquí puedes ver las alcancías de tu familia y cuánto tienen disponible.")
            .font(.subheadline).foregroundStyle(.secondary)
          if isActive() {
            let banks = state.administratorBanks
            let ownerID = state.snapshot.ownerBankID
            if let personal = banks.first(where: { $0.id == ownerID }) {
              bankLink(personal)
            }
            HStack {
              Text("Tipo de alcancía").font(.headline)
              Spacer()
              Picker("Tipo de alcancía", selection: $filter) {
                ForEach(BankFilter.allCases, id: \.self) { option in
                  Text(option.rawValue).tag(option)
                }
              }
              .labelsHidden()
            }
            .padding(16)
            .background(.white, in: RoundedRectangle(cornerRadius: 18))
            if filter != .shared, let legacyDestination {
              NavigationLink("Alcancía vinculada anteriormente", destination: legacyDestination)
            }
            let filtered = banks.filter { $0.id != ownerID && filter.includes($0) }
            LazyVGrid(
              columns: Array(repeating: GridItem(.flexible()), count: isWideTablet ? 2 : 1),
              spacing: 16
            ) {
              ForEach(filtered) { bank in
                bankLink(bank)
              }
            }
            if filter != .all && filtered.isEmpty && (filter == .shared || legacyDestination == nil) {
              Text(filter == .shared ? "Todavía no hay alcancías compartidas."
                : "Todavía no hay alcancías de miembros.")
                .foregroundStyle(.secondary)
            }
            if state.snapshot.banks.isEmpty, legacyDestination == nil, !state.busy {
              Text("Todavía no hay alcancías disponibles.").foregroundStyle(.secondary)
            }
            if catalog.family.isOwner {
              AddPiggyBankMenu(
                createTitle: "Crear alcancía compartida",
                canCreate: !state.snapshot.members.isEmpty && canWrite(),
                create: { creating = true }, invite: { inviting = true })
              InvitationStatusLink {
                FamilyInvitationStatusView(
                  store: catalog.store, family: catalog.family, isActive: isActive)
              }
            }
          }
          if state.busy && state.snapshot.banks.isEmpty {
            ProgressView("Consultando iCloud…")
          }
        }
        .frame(maxWidth: isWideTablet ? 1000 : 600, alignment: .leading)
        .padding(20)
      }
      .background(Palette.background.ignoresSafeArea())
      .foregroundStyle(Palette.ink)
      .navigationBarTitleDisplayMode(.inline)
      .navigationTitle("Alcancías")
      .task { await refresh() }
      .refreshable {
        if let manualRefresh { await manualRefresh() }
        else { await refresh() }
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

    private func bankLink(_ bank: FamilyBank) -> some View {
      NavigationLink {
        FamilyBankDetail(
          bankID: bank.id, catalog: catalog, state: state, isActive: isActive, canWrite: canWrite,
          refresh: refresh)
      } label: {
        FamilyBankVisualCard(
          bank: bank, photo: state.snapshot.memberPhotos?[bank.id] ?? state.snapshot.sharedPhotos?[bank.id],
          isOwnerBank: state.snapshot.ownerBankID == bank.id)
      }
    }

    private func refresh() async {
      await state.refresh(catalog, isActive: isActive)
    }
  }

  struct FamilyBankHomeActions: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canAccess: () -> Bool
    let legacy: MovementWorkspace

    var legacyContribution: ((UUID, String, String, Date) async throws -> Void)? = nil

    var body: some View {
      let canChooseBank = catalog.family.isOwner || state.snapshot.contributionGrant != nil
      let wide = UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
        && !dynamicTypeSize.isAccessibilitySize
      let layout = wide ? AnyLayout(HStackLayout(spacing: 16)) : AnyLayout(VStackLayout(spacing: 20))
      layout {
        if canChooseBank {
          let deposits = destinations(for: .deposit)
          if catalog.family.isOwner || !deposits.isEmpty {
            NavigationLink {
              AddMoneyView(destinations: deposits)
            } label: {
              MovementActionLabel.deposit
            }
            .navigationLinkIndicatorVisibility(.hidden)
            .disabled(deposits.isEmpty || !canAccess())
          }
          let expenses = destinations(for: .expense)
          if catalog.family.isOwner || !expenses.isEmpty {
            NavigationLink {
              RegisterExpenseView(destinations: expenses)
            } label: {
              MovementActionLabel.expense
            }
            .navigationLinkIndicatorVisibility(.hidden)
            .disabled(expenses.isEmpty || !canAccess())
          }
        } else if legacy.personalBankAvailable
                    && !state.snapshot.banks.contains(where: { $0.personalOwner != nil }) {
          NavigationLink {
            RegisterExpenseView(member: .xavier)
          } label: {
            MovementActionLabel.expense
          }
          .navigationLinkIndicatorVisibility(.hidden)
        }
      }
    }

    private func destinations(for kind: MovementWorkspace.Kind) -> [MovementBankDestination] {
      let banks = state.snapshot.banks
      let ordered = catalog.family.isOwner ? banks
        : banks.filter { $0.personalOwner != nil } + banks.filter { $0.personalOwner == nil }
      var result = ordered.map { bank in
        MovementBankDestination(
          id: bank.id, name: bank.displayName, weeklyAllowance: bank.weeklyAllowance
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
        if catalog.family.isOwner {
          result.append(MovementBankDestination(id: "legacy-personal", name: "Alcancía vinculada") {
            id, units, concept, date in
            try legacy.save(id, "Xavier", kind, units, concept, date)
          })
        } else {
          let index = ordered.firstIndex { $0.personalOwner == nil } ?? ordered.endIndex
          let name = index == 0 ? "Mi alcancía" : "Alcancía vinculada"
          if kind == .expense {
            result.insert(.init(id: "legacy-personal", name: name) { id, units, concept, date in
              try legacy.save(id, "Xavier", kind, units, concept, date)
            }, at: index)
          } else if let legacyContribution {
            result.insert(.init(id: "legacy-personal", name: name, save: legacyContribution), at: index)
          }
        }
      }
      return result
    }
  }

  struct FamilyBankHomeCards: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isWideTablet: Bool {
      UIDevice.current.userInterfaceIdiom == .pad && horizontalSizeClass == .regular
        && !dynamicTypeSize.isAccessibilitySize
    }
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let isActive: () -> Bool
    let canWrite: () -> Bool
    @State private var inviting = false

    static func shouldShowInvitation(isOwner: Bool, hasMembers: Bool, hasOwnerBank: Bool) -> Bool {
      isOwner && !hasMembers && hasOwnerBank
    }

    var body: some View {
      Group {
        if isActive() {
        let banks = state.snapshot.banks
        if state.busy && banks.isEmpty {
          ProgressView("Consultando alcancías…")
        }
        let ordered = catalog.family.isOwner
          ? state.administratorBanks.filter {
            state.snapshot.ownerBankID == nil || $0.id == state.snapshot.ownerBankID || $0.balance != 0
          }
          : banks.filter { $0.personalOwner != nil } + banks.filter { $0.personalOwner == nil }
        let showInvitation = Self.shouldShowInvitation(
          isOwner: catalog.family.isOwner, hasMembers: !state.snapshot.members.isEmpty,
          hasOwnerBank: ordered.contains { $0.id == state.snapshot.ownerBankID })
        if ordered.count == 1, let bank = ordered.first, !showInvitation {
          bankLink(bank)
        } else if !ordered.isEmpty {
          ScrollViewReader { proxy in
            ScrollView(.horizontal) {
              HStack(spacing: 12) {
                if showInvitation {
                  Button { inviting = true } label: {
                    VStack(spacing: 10) {
                      Image(systemName: "plus.circle.fill").font(.largeTitle)
                      Text("Invitar a otra persona").font(.headline)
                        .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 144)
                    .background(Color.blue, in: RoundedRectangle(cornerRadius: 24))
                  }
                  .buttonStyle(.plain)
                  .containerRelativeFrame(.horizontal) { width, _ in width * (isWideTablet ? 0.25 : 0.588) }
                  .id("inviteMemberCard")
                }
                ForEach(ordered) { bank in
                  bankLink(bank)
                    .containerRelativeFrame(.horizontal) { width, _ in width * (isWideTablet ? 0.34 : 0.84) }
                }
              }
              .scrollTargetLayout()
            }
            .scrollTargetBehavior(.viewAligned)
            .accessibilityLabel("Alcancías de la familia")
            .scrollIndicators(.hidden)
            .onAppear {
              if showInvitation { proxy.scrollTo("inviteMemberCard", anchor: .leading) }
            }
          }
          Text("Desliza para ver más alcancías")
            .font(.footnote).foregroundStyle(.secondary)
        }
        if !catalog.family.isOwner && state.snapshot.contributionGrant == nil {
          ForEach(ordered.filter { $0.personalOwner != nil }) { bank in
            NavigationLink {
              RegisterExpenseView(bankName: bank.displayName, bankID: bank.id) { id, amount, concept, date in
                try state.record(id: id, in: bank, units: amount, concept: concept, date: date,
                                 expense: true, isActive: canWrite)
                state.synchronizeSavedMovement(catalog, isActive: isActive)
              }
            } label: {
              MovementActionLabel.expense
            }
            .buttonStyle(.plain)
            .navigationLinkIndicatorVisibility(.hidden)
          }
        }
      }
      }
      .sheet(isPresented: $inviting) {
        FamilyInvitationEmailView(store: catalog.store, membership: catalog.family) {
          inviting = false
        }
      }
    }

    private func bankLink(_ bank: FamilyBank) -> some View {
      NavigationLink {
        FamilyBankDetail(bankID: bank.id, catalog: catalog, state: state, isActive: isActive, canWrite: canWrite) {
          await state.refresh(catalog, isActive: isActive)
        }
      } label: {
        if !catalog.family.isOwner {
          MemberBankBalanceCard(bank: bank, photo: state.snapshot.sharedPhotos?[bank.id])
        } else {
          FamilyBankVisualCard(
            bank: bank, photo: state.snapshot.memberPhotos?[bank.id] ?? state.snapshot.sharedPhotos?[bank.id],
            isOwnerBank: state.snapshot.ownerBankID == bank.id)
        }
      }
      .buttonStyle(.plain)
    }
  }

  struct MemberBankBalanceCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let bank: FamilyBank
    let photo: Data?

    private var shared: Bool { bank.personalOwner == nil }

    var body: some View {
      let stacked = dynamicTypeSize.isAccessibilitySize
      let layout = stacked
        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
        : AnyLayout(HStackLayout(spacing: 12))
      layout {
        VStack(alignment: .leading, spacing: 8) {
          let title = Text(shared ? bank.displayName : "Dinero que tienes")
            .font(.headline)
            .minimumScaleFactor(0.75)
          if stacked {
            title
          } else {
            title.lineLimit(2, reservesSpace: true)
          }
          Text(MovementWorkspace.amount(bank.balance, currency: bank.currency))
            .font(.largeTitle.bold())
            .lineLimit(1)
            .minimumScaleFactor(0.35)
            .layoutPriority(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        Group {
          if shared {
            SharedPiggyBankAvatar(symbol: bank.symbol ?? "sun.max.fill", photo: photo, size: 62)
          } else {
            Image("Mascot").resizable().scaledToFit()
          }
        }
        .frame(width: 72, height: 72)
        .accessibilityHidden(true)
      }
      .padding(18)
      .frame(maxWidth: .infinity, minHeight: 144, alignment: .leading)
      .background(shared ? Color.white : Palette.mint, in: RoundedRectangle(cornerRadius: 24))
      .overlay(alignment: .topTrailing) {
        if shared { SharedPiggyBankBadge().padding(8) }
      }
    }
  }

  struct FamilyBankVisualCard: View {
    @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
    let bank: FamilyBank
    let photo: Data?
    let isOwnerBank: Bool

    var body: some View {
      if bank.personalOwner == nil {
        SharedPiggyBankCard(
          name: bank.displayName, balance: MovementWorkspace.amount(bank.balance, currency: bank.currency),
          symbol: bank.symbol ?? "sun.max.fill", photo: photo)
      } else {
        PiggyBankCard(
          name: bank.displayName, imageName: "Avatar",
          balance: MovementWorkspace.amount(bank.balance, currency: bank.currency),
          symbol: "star.fill", customAvatar: AnyView(portrait))
      }
    }
    @ViewBuilder
    private var portrait: some View {
      if isOwnerBank, let profilePhotoStorageKey {
        ProfileAvatar(storageKey: profilePhotoStorageKey, defaultAsset: "Avatar")
      } else if let photo, let image = UIImage(data: photo) {
        Image(uiImage: image).resizable().scaledToFill()
      } else {
        Image(systemName: "person.crop.circle.fill")
          .resizable().scaledToFit().padding(10).foregroundStyle(Palette.ink)
      }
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
        .toolbar { Button("Cerrar") { dismiss() } }
    }
  }

  private struct FamilyBankDetail: View {
    @Environment(\.dismiss) private var dismiss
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
      Form {
        if let movementReceiptBanner { movementReceiptBanner(bank.id) }
        Section {
          HStack {
            VStack(alignment: .leading, spacing: 5) {
              Text(bank.displayName).font(.title2.bold())
              Text("Disponible").font(.subheadline).foregroundStyle(.secondary)
              Text(MovementWorkspace.amount(bank.balance, currency: bank.currency))
                .font(.title.bold()).foregroundStyle(.green)
            }
            Spacer()
            if bank.personalOwner == nil {
              sharedAvatar(for: bank)
                .overlay(alignment: .topTrailing) { SharedPiggyBankBadge() }
            }
          }
        }
        PiggyBankGoalsSection(
          bank: bank.id, editable: catalog.family.isOwner || bank.personalOwner != nil)
        if catalog.family.isOwner {
          Section("Mesada semanal") {
            Button {
              editingAllowance = true
            } label: {
              if let allowance = bank.weeklyAllowance {
                let amount = MovementWorkspace.amount(allowance.amount, currency: bank.currency)
                LabeledContent("Cambiar mesada", value: "\(amount) · \(AllowanceEditor.weekdayName(allowance.weekday))")
              } else {
                Label("Configurar mesada", systemImage: "calendar")
              }
            }
            .disabled(!canWrite())
          }
        }
        let canDeposit = catalog.family.isOwner || state.snapshot.contributionGrant != nil
        if canDeposit || bank.personalOwner != nil {
          Section("Acciones") {
            if canDeposit {
              NavigationLink {
                AddMoneyView(
                  bankName: bank.displayName, bankID: bank.id, weeklyAllowance: bank.weeklyAllowance
                ) { id, units, concept, date in
                  try await record(id, units: units, concept: concept, date: date, in: bank)
                }
              } label: {
                MovementActionLabel.deposit
              }
              .buttonStyle(.plain)
              .navigationLinkIndicatorVisibility(.hidden)
              .listRowBackground(Color.clear)
            }
            NavigationLink {
              RegisterExpenseView(bankName: bank.displayName, bankID: bank.id) { id, units, concept, date in
                try await record(id, units: units, concept: concept, date: date, in: bank,
                                 expense: true)
              }
            } label: {
              MovementActionLabel.expense
            }
            .buttonStyle(.plain)
            .navigationLinkIndicatorVisibility(.hidden)
            .listRowBackground(Color.clear)
          }
        }
        NavigationLink {
          FamilyHistoryView(bankID: bank.id, readOnly: !catalog.family.isOwner)
        } label: {
          Label("Ver historial completo", systemImage: "clock.arrow.circlepath")
        }
        if catalog.family.isOwner && bank.personalOwner == nil {
          SharedBankAccessEditor(
            bankID: bank.id, catalog: catalog,
            canEdit: { canWrite() && !removing && !state.showingCachedBanks },
            onSaved: { dismiss() })
          Section {
            Button("Eliminar alcancía compartida", role: .destructive) {
              confirmingRemoval = true
            }
            .disabled(removing || state.busy || !canWrite()
                      || state.pending.contains { $0.bankID == bankID })
            if state.pending.contains(where: { $0.bankID == bankID }) {
              Text("Sincroniza los cambios pendientes antes de eliminarla.")
                .foregroundStyle(.secondary)
            }
          }
        }
      }
      .scrollContentBackground(.hidden)
      .background(Palette.background.ignoresSafeArea())
      .tint(Palette.ink)
      .navigationTitle(bank.displayName)
      .navigationBarTitleDisplayMode(.inline)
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
    private func sharedAvatar(for bank: FamilyBank) -> some View {
      let avatar = SharedPiggyBankAvatar(
        symbol: bank.symbol ?? "sun.max.fill", photo: state.snapshot.sharedPhotos?[bank.id], size: 68)
      if catalog.family.isOwner {
        Button { editingPhoto = true } label: {
          avatar.overlay(alignment: .bottomTrailing) { AvatarCameraBadge() }
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Cambiar foto de la alcancía")
        .disabled(!canWrite() || removing || state.showingCachedBanks)
      } else {
        avatar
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
      Section("Quién tiene acceso") {
        if let access {
          if access.members.isEmpty {
            Text("Todavía no hay miembros confirmados.")
              .foregroundStyle(.secondary)
          }
          ForEach(access.members) { member in
            Toggle(member.name, isOn: Binding(
              get: { selected.contains(member.id) },
              set: { enabled in
                if enabled { selected.insert(member.id) } else { selected.remove(member.id) }
              }))
              .disabled(busy || !canEdit())
          }
          if !access.members.isEmpty {
            Button(access.selected == selected ? "Volver a publicar accesos" : "Guardar accesos") {
              Task { await save(previous: access.selected) }
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .listRowBackground(Color.clear)
            .disabled(busy || !canEdit() || (access.selected.isEmpty && selected.isEmpty))
          }
        }
        if busy {
          ProgressView("Consultando iCloud…")
        } else if access == nil {
          Button("Comprobar accesos") { Task { await load() } }
            .disabled(!canEdit())
        }
        if let status {
          Text(verbatim: AppLanguage.text(status)).font(.footnote).foregroundStyle(.secondary)
        }
      }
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
      Form {
        Toggle("Activar mesada", isOn: $enabled)
        if enabled {
          TextField("Monto semanal (\(currency))", text: $amount)
            .keyboardType(.numberPad)
          Picker("Día de entrega", selection: $weekday) {
            ForEach(1...7, id: \.self) { day in
              Text(Self.weekdayName(day)).tag(day)
            }
          }
          Text("El miembro recibirá un recordatorio a las 9:00 a. m. si tiene los avisos activados.")
            .font(.footnote).foregroundStyle(.secondary)
        }
        if let error { Text(verbatim: AppLanguage.text(error)).foregroundStyle(.secondary) }
      }
      .navigationTitle("Mesada semanal")
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Cancelar") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Guardar") {
            do {
              try save(allowance)
              dismiss()
            } catch {
              self.error = error.localizedDescription
            }
          }
          .disabled(enabled && allowance == nil)
        }
      }
    }
  }
#endif
