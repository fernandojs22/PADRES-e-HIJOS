#if DEBUG
  import CloudKit
  import Observation
  import SwiftUI
  import UIKit

  @MainActor
  @Observable
  final class FamilyBankCatalogState {
    private(set) var snapshot = FamilyBankCatalog.Snapshot()
    private(set) var busy = false
    private(set) var showingCachedBanks = false
    private var cache: FamilyBankCache?
    private var generation = 0
    var issue: String?

    func restoreCache(_ cache: FamilyBankCache) {
      guard self.cache == nil else { return }
      self.cache = cache
      guard snapshot.banks.isEmpty, let saved = cache.contents(), !saved.banks.isEmpty
      else { return }
      snapshot = .init(
        banks: saved.banks, memberPhotos: saved.memberPhotos, ownerBankID: saved.ownerBankID)
      showingCachedBanks = true
    }

    func addConfirmed(_ bank: FamilyBank) {
      generation += 1
      let banks = snapshot.banks.filter { $0.id != bank.id } + [bank]
      let sorted = banks.sorted {
        $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending
      }
      showConfirmed(.init(banks: sorted, members: snapshot.members))
    }

    func clearCache() {
      generation += 1
      cache?.clear()
      snapshot = .init()
      showingCachedBanks = false
    }

    func rename(
      id: UUID, bankID: String, name: String, catalog: FamilyBankCatalog, isActive: () -> Bool
    ) async throws -> Bool {
      guard !busy, !showingCachedBanks, isActive() else { throw FamilyBank.Failure.invalidAccess }
      busy = true
      defer { busy = false }
      guard let bank = try await catalog.rename(id: id, bankID: bankID, name: name)
      else { return false }
      if isActive() { applyRenamedBank(bank) }
      return true
    }

    private func applyRenamedBank(_ bank: FamilyBank) {
      guard let index = snapshot.banks.firstIndex(where: { $0.id == bank.id })
      else { return }
      snapshot.banks[index].alias = bank.alias
      snapshot.banks.sort {
        $0.displayName.localizedStandardCompare($1.displayName) == .orderedAscending
      }
      if !showingCachedBanks { storeCurrentCache() }
    }

    func remove(
      _ member: FamilySharingStore.ConfirmedMember, from catalog: FamilyBankCatalog,
      isActive: () -> Bool
    ) async {
      guard !busy, isActive() else { return }
      busy = true
      do {
        try await catalog.store.removeBankMember(member, in: catalog.family)
      } catch {
        busy = false
        issue = error.localizedDescription
        return
      }
      busy = false
      await refresh(catalog, isActive: isActive)
    }

    func refresh(_ catalog: FamilyBankCatalog, isActive: () -> Bool) async {
      guard !busy, isActive() else { return }
      busy = true
      defer { busy = false }
      let startedGeneration = generation
      do {
        let updated = try await catalog.load { readable in
          guard isActive(), generation == startedGeneration else { return }
          showConfirmed(readable)
        } showPersonal: { bank in
          guard isActive(), generation == startedGeneration else { return }
          showConfirmed(.init(banks: [bank] + snapshot.banks.filter { $0.personalOwner == nil }))
        }
        guard isActive(), generation == startedGeneration else { return }
        showConfirmed(updated)
        issue = nil
      } catch {
        guard isActive(), generation == startedGeneration, !Task.isCancelled else { return }
        let cloudCode = (error as? CKError)?.code
        if FamilyLedgerSync.isConnectionError(error) || cloudCode == .serviceUnavailable
          || cloudCode == .requestRateLimited || cloudCode == .zoneBusy
        {
          let available = cache?.banksForOfflineDisplay(snapshot.banks) ?? []
          snapshot = .init(
            banks: available, memberPhotos: snapshot.memberPhotos, ownerBankID: snapshot.ownerBankID)
          showingCachedBanks = !available.isEmpty
        } else if !catalog.family.isOwner {
          clearCache()
        }
        issue = error.localizedDescription
      }
    }

    private func showConfirmed(_ value: FamilyBankCatalog.Snapshot) {
      var updated = value
      let personalIDs = Set(value.banks.filter { $0.personalOwner != nil }.map(\.id))
      updated.memberPhotos = (value.memberPhotos ?? snapshot.memberPhotos ?? [:])
        .filter { personalIDs.contains($0.key) }
      updated.ownerBankID = value.ownerBankID ?? snapshot.ownerBankID
      updated.portraitStatus = value.portraitStatus ?? snapshot.portraitStatus
      let changed = snapshot.banks != updated.banks || snapshot.memberPhotos != updated.memberPhotos
        || snapshot.ownerBankID != updated.ownerBankID || snapshot.portraitStatus != updated.portraitStatus
      if changed || snapshot.members != updated.members {
        snapshot = updated
      }
      if changed || showingCachedBanks { storeCurrentCache() }
      showingCachedBanks = false
    }

    private func storeCurrentCache() {
      cache?.save(
        snapshot.banks, memberPhotos: snapshot.memberPhotos ?? [:],
        ownerBankID: snapshot.ownerBankID)
    }

  }

  struct FamilyBankCatalogView: View {
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let isActive: () -> Bool
    var legacyDestination: (() -> AnyView)?
    @State private var memberToRemove: FamilySharingStore.ConfirmedMember?
    @State private var creating = false
    @State private var inviting = false

    var body: some View {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text("Tus alcancías").font(.largeTitle.bold()).accessibilityAddTraits(.isHeader)
          Text("Aquí puedes ver las alcancías de tu familia y cuánto tienen disponible.")
            .font(.subheadline).foregroundStyle(.secondary)
          if isActive() {
            if let legacyDestination {
              NavigationLink("Alcancía vinculada anteriormente", destination: legacyDestination)
            }
            ForEach(state.snapshot.banks) { bank in
              NavigationLink {
                FamilyBankDetail(
                  bankID: bank.id, catalog: catalog, state: state, isActive: isActive,
                  refresh: refresh)
              } label: {
                FamilyBankVisualCard(
                  bank: bank, photo: state.snapshot.memberPhotos?[bank.id],
                  isOwnerBank: state.snapshot.ownerBankID == bank.id)
              }
            }
            if state.snapshot.banks.isEmpty, legacyDestination == nil, !state.busy {
              Text("Todavía no hay alcancías disponibles.").foregroundStyle(.secondary)
            }
            if catalog.family.isOwner {
              AddPiggyBankMenu(
                createTitle: "Crear alcancía compartida",
                canCreate: !state.snapshot.members.isEmpty && !state.showingCachedBanks,
                create: { creating = true }, invite: { inviting = true })
              Section("Miembros confirmados") {
                ForEach(state.snapshot.members) { member in
                  Button(role: .destructive) {
                    memberToRemove = member
                  } label: {
                    Label("Retirar a \(member.name)", systemImage: "person.crop.circle.badge.minus")
                  }
                  .disabled(state.busy)
                }
              }
              .cardStyle()
            }
          }
          if state.showingCachedBanks {
            Label("Últimos datos guardados", systemImage: "clock.arrow.circlepath")
              .font(.footnote).foregroundStyle(.secondary)
          } else if state.busy && state.snapshot.banks.isEmpty {
            ProgressView("Consultando iCloud…")
          }
          if let issue = state.issue { Text(issue).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: 600, alignment: .leading)
        .padding(20)
      }
      .background(Palette.background.ignoresSafeArea())
      .foregroundStyle(Palette.ink)
      .navigationBarTitleDisplayMode(.inline)
      .navigationTitle("Alcancías")
      .task { await refresh() }
      .refreshable { await refresh() }
      .sheet(isPresented: $creating) {
        NavigationStack {
          FamilyBankCreation(catalog: catalog, members: state.snapshot.members) { bank in
            if isActive() { state.addConfirmed(bank) }
          }
        }
      }
      .sheet(isPresented: $inviting) {
        FamilyInvitationEmailView(store: catalog.store, membership: catalog.family) {
          inviting = false
        }
      }
      .alert(
        "¿Retirar a este miembro?",
        isPresented: Binding(get: { memberToRemove != nil }, set: { if !$0 { memberToRemove = nil } }),
        presenting: memberToRemove
      ) { member in
        Button("Cancelar", role: .cancel) {}
        Button("Retirar miembro", role: .destructive) {
          Task {
            await state.remove(member, from: catalog, isActive: isActive)
          }
        }
      } message: { member in
        Text(
          "\(member.name) perderá el acceso a su alcancía y a las compartidas de esta familia. "
            + "Su alcancía personal se retirará de la familia."
        )
      }
    }

    private func refresh() async {
      await state.refresh(catalog, isActive: isActive)
    }
  }

  struct FamilyBankRecentActivity: View {
    let state: FamilyBankCatalogState
    let administrator: Bool
    let canDisplay: () -> Bool

    var body: some View {
      if canDisplay() {
        let banks = state.snapshot.banks.filter { administrator || $0.personalOwner != nil }
        let recent = banks.flatMap { bank in
          bank.movements.reversed().map { (bank, $0) }
        }.sorted { ($0.1.date ?? .distantPast) > ($1.1.date ?? .distantPast) }
          .prefix(3)
        if !recent.isEmpty {
          VStack(spacing: 0) {
            ForEach(Array(recent), id: \.1.id) { bank, movement in
              MovementRow(
                symbol: movement.amount > 0 ? "banknote" : "cart",
                title: movement.concept, detail: bank.displayName,
                amount: MovementWorkspace.amount(movement.amount, currency: bank.currency),
                credit: movement.amount > 0)
            }
          }
          .cardStyle()
        }
      }
    }
  }

  struct FamilyBankHomeActions: View {
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canAccess: () -> Bool
    let legacy: MovementWorkspace

    var body: some View {
      let deposits = destinations(for: .deposit)
      let expenses = destinations(for: .expense)
      NavigationLink {
        AddMoneyView(destinations: deposits)
      } label: {
        action("Poner dinero", icon: "plus", color: Palette.ink)
      }
      .disabled(deposits.isEmpty || !canAccess())
      NavigationLink {
        RegisterExpenseView(destinations: expenses)
      } label: {
        action("Anotar un gasto", icon: "pencil", color: Palette.coral)
      }
      .disabled(expenses.isEmpty || !canAccess())
    }

    private func destinations(for kind: MovementWorkspace.Kind) -> [MovementBankDestination] {
      var result = state.snapshot.banks.map { bank in
        MovementBankDestination(id: bank.id, name: bank.displayName) { id, units, concept, date in
          guard canAccess(), let amount = LocalMovementLedger.minorUnits(from: units)
          else { throw FamilyBankCatalog.Failure.invalidAccess }
          let updated = try await catalog.addMovement(
            id: id, to: bank, amount: kind == .expense ? -amount : amount,
            concept: concept.trimmingCharacters(in: .whitespacesAndNewlines), date: date)
          if canAccess() { state.addConfirmed(updated) }
          Task { await state.refresh(catalog, isActive: canAccess) }
        }
      }
      if legacy.personalBankAvailable {
        result.append(MovementBankDestination(id: "legacy-personal", name: "Alcancía vinculada") {
          id, units, concept, date in
          try legacy.save(id, "Xavier", kind, units, concept, date)
        })
      }
      return result
    }

    private func action(_ title: String, icon: String, color: Color) -> some View {
      Label(title, systemImage: icon)
        .font(.headline)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(18)
        .background(color, in: RoundedRectangle(cornerRadius: 18))
    }
  }

  struct FamilyBankHomeCards: View {
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let isActive: () -> Bool

    var body: some View {
      if isActive() {
        let banks = state.snapshot.banks
        if state.showingCachedBanks {
          Label("Últimos datos guardados", systemImage: "clock.arrow.circlepath")
            .font(.footnote).foregroundStyle(.secondary)
        } else if state.busy && banks.isEmpty {
          ProgressView("Consultando alcancías…")
        } else if banks.isEmpty, let issue = state.issue {
          Text(issue).font(.footnote).foregroundStyle(.secondary)
        }
        if catalog.family.isOwner {
          ScrollView(.horizontal) {
            HStack(spacing: 12) {
              ForEach(banks) { bank in
                bankLink(bank)
                  .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
              }
            }
            .scrollTargetLayout()
          }
          .scrollTargetBehavior(.viewAligned)
          .accessibilityLabel("Alcancías de la familia")
          .scrollIndicators(.hidden)
          if banks.count > 1 {
            Text("Desliza para ver más alcancías")
              .font(.footnote).foregroundStyle(.secondary)
          }
        } else {
          ForEach(banks.filter { $0.personalOwner != nil }) { bank in
            MemberBankBalanceCard(bank: bank)
            NavigationLink {
              RegisterExpenseView(bankName: bank.displayName, awaitsConfirmation: true) { id, amount, concept, date in
                try await catalog.submitExpense(
                  id: id, bank: bank, units: amount, concept: concept, date: date)
              }
            } label: {
              Label("Anotar un gasto", systemImage: "pencil")
                .font(.headline).foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(18)
                .background(Palette.coral,
                            in: RoundedRectangle(cornerRadius: 18))
            }
            .buttonStyle(.plain)
            .disabled(state.showingCachedBanks)
          }
          let shared = banks.filter { $0.personalOwner == nil }
          if !shared.isEmpty {
            Text("Otras alcancías").font(.title2.bold()).accessibilityAddTraits(.isHeader)
            ForEach(shared, content: bankLink)
          }
        }
      }
    }

    private func bankLink(_ bank: FamilyBank) -> some View {
      NavigationLink {
        FamilyBankDetail(bankID: bank.id, catalog: catalog, state: state, isActive: isActive) {
          await state.refresh(catalog, isActive: isActive)
        }
      } label: {
        FamilyBankVisualCard(
          bank: bank, photo: state.snapshot.memberPhotos?[bank.id],
          isOwnerBank: state.snapshot.ownerBankID == bank.id)
      }
      .buttonStyle(.plain)
    }
  }

  struct MemberBankBalanceCard: View {
    let bank: FamilyBank

    var body: some View {
      HStack {
        VStack(alignment: .leading, spacing: 8) {
          Text("Dinero que tienes").font(.headline)
          Text(MovementWorkspace.amount(bank.balance, currency: bank.currency))
            .font(.largeTitle.bold()).minimumScaleFactor(0.7)
        }
        Spacer(minLength: 0)
        Image("Mascot").resizable().scaledToFit().frame(width: 120, height: 120)
          .accessibilityHidden(true)
      }
      .padding(20).frame(maxWidth: .infinity, alignment: .leading)
      .background(Palette.mint,
                  in: RoundedRectangle(cornerRadius: 24))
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
          symbol: bank.symbol ?? "sun.max.fill")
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
    let catalog: FamilyBankCatalog
    let members: [FamilySharingStore.ConfirmedMember]
    let onCreated: (FamilyBank) -> Void

    var body: some View {
      let options = members.map {
        CreatePiggyBankView.SharedCreation.Member(id: $0.id.recordName, name: $0.name)
      }
      let creation = CreatePiggyBankView.SharedCreation(members: options) {
        id, name, currency, symbol, amount, selected in
        let recipients = Set(members.map(\.id).filter { selected.contains($0.recordName) })
        let bank = try await catalog.createShared(
          id: id, name: name, currency: currency, symbol: symbol, amount: amount,
          recipients: recipients)
        onCreated(bank)
      }
      CreatePiggyBankView(sharedCreation: creation, onFinish: { dismiss() })
        .toolbar { Button("Cerrar") { dismiss() } }
    }
  }

  private struct FamilyBankDetail: View {
    let bankID: String
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let isActive: () -> Bool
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
        Section {
          HStack {
            VStack(alignment: .leading, spacing: 5) {
              Text(bank.displayName).font(.title2.bold())
              Text("Disponible").font(.subheadline).foregroundStyle(.secondary)
              Text(MovementWorkspace.amount(bank.balance, currency: bank.currency))
                .font(.title.bold()).foregroundStyle(.green)
            }
            Spacer()
            if bank.personalOwner == nil { SharedPiggyBankBadge() }
          }
        }
        PiggyBankGoalsSection(
          bank: bank.id, editable: catalog.family.isOwner || bank.personalOwner != nil,
          bankName: bank.displayName)
        if catalog.family.isOwner {
          Section("Acciones") {
            NavigationLink("Poner dinero") {
              AddMoneyView(bankName: bank.displayName) { id, units, concept, date in
                try await record(id, units: units, concept: concept, date: date, in: bank)
              }
            }
            NavigationLink("Anotar un gasto") {
              RegisterExpenseView(bankName: bank.displayName) { id, units, concept, date in
                try await record(id, units: units, concept: concept, date: date, in: bank,
                                 expense: true)
              }
            }
          }
          .disabled(state.showingCachedBanks)
        } else if bank.personalOwner != nil {
          Section("Acciones") {
            NavigationLink("Anotar un gasto") {
              RegisterExpenseView(bankName: bank.displayName, awaitsConfirmation: true) {
                id, units, concept, date in
                try await catalog.submitExpense(
                  id: id, bank: bank, units: units, concept: concept, date: date)
                Task { await refresh() }
              }
            }
          }
          .disabled(state.showingCachedBanks)
        }
        Section("Movimientos") {
          ForEach(bank.movements.reversed()) { movement in
            LabeledContent(movement.concept, value:
              MovementWorkspace.amount(movement.amount, currency: bank.currency))
          }
        }
        NavigationLink {
          if !catalog.family.isOwner && bank.personalOwner != nil {
            PersonalHistoryView()
          } else {
            FamilyHistoryView(bankID: bank.id, readOnly: !catalog.family.isOwner)
          }
        } label: {
          Label("Ver historial completo", systemImage: "clock.arrow.circlepath")
        }
      }
      .scrollContentBackground(.hidden)
      .background(Palette.background.ignoresSafeArea())
      .tint(Palette.ink)
      .navigationTitle(bank.displayName)
      .navigationBarTitleDisplayMode(.inline)
      .refreshable { await refresh() }
    }

    private func record(
      _ id: UUID, units: String, concept: String, date: Date, in bank: FamilyBank,
      expense: Bool = false
    ) async throws {
      guard let amount = LocalMovementLedger.minorUnits(from: units)
      else { throw FamilyBankCatalog.Failure.invalidBank }
      let updated = try await catalog.addMovement(
        id: id, to: bank, amount: expense ? -amount : amount,
        concept: concept.trimmingCharacters(in: .whitespacesAndNewlines), date: date)
      if isActive() { state.addConfirmed(updated) }
      Task { await refresh() }
    }
  }
#endif
