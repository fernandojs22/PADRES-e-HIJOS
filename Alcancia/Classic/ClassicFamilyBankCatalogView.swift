// Modo sencillo del administrador: pantalla anterior al diseño infantil.
#if DEBUG || FAMILY_ICLOUD
import BackgroundTasks
import CloudKit
import Observation
import SwiftUI
import UIKit

  struct ClassicFamilyBankCatalogView: View {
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
            .background(ClassicPalette.surface, in: RoundedRectangle(cornerRadius: 18))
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
              ClassicAddPiggyBankMenu(
                createTitle: "Crear alcancía compartida",
                canCreate: !state.snapshot.members.isEmpty && canWrite(),
                create: { creating = true }, invite: { inviting = true })
              ClassicInvitationStatusLink {
                ClassicFamilyInvitationStatusView(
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
      .background(ClassicPalette.background.ignoresSafeArea())
      .foregroundStyle(ClassicPalette.ink)
      .navigationBarTitleDisplayMode(.inline)
      .navigationTitle("Alcancías")
      .task { await refresh() }
      .refreshable {
        if let manualRefresh { await manualRefresh() }
        else { await refresh() }
      }
      .sheet(isPresented: $creating) {
        NavigationStack {
          ClassicFamilyBankCreation(state: state, canWrite: canWrite, refresh: refresh)
        }
      }
      .sheet(isPresented: $inviting) {
        ClassicFamilyInvitationEmailView(store: catalog.store, membership: catalog.family) {
          inviting = false
        }
      }

    }

    private func bankLink(_ bank: FamilyBank) -> some View {
      NavigationLink {
        ClassicFamilyBankDetail(
          bankID: bank.id, catalog: catalog, state: state, isActive: isActive, canWrite: canWrite,
          refresh: refresh)
      } label: {
        ClassicFamilyBankVisualCard(
          bank: bank, photo: state.snapshot.memberPhotos?[bank.id] ?? state.snapshot.sharedPhotos?[bank.id],
          isOwnerBank: state.snapshot.ownerBankID == bank.id)
      }
    }

    private func refresh() async {
      await state.refresh(catalog, isActive: isActive)
    }
  }

  struct ClassicFamilyBankHomeActions: View {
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
              ClassicAddMoneyView(destinations: deposits)
            } label: {
              ClassicMovementActionLabel.deposit
            }
            .navigationLinkIndicatorVisibility(.hidden)
            .disabled(deposits.isEmpty || !canAccess())
          }
          let expenses = destinations(for: .expense)
          if catalog.family.isOwner || !expenses.isEmpty {
            NavigationLink {
              ClassicRegisterExpenseView(destinations: expenses)
            } label: {
              ClassicMovementActionLabel.expense
            }
            .navigationLinkIndicatorVisibility(.hidden)
            .disabled(expenses.isEmpty || !canAccess())
          }
        } else if legacy.personalBankAvailable
                    && !state.snapshot.banks.contains(where: { $0.personalOwner != nil }) {
          NavigationLink {
            ClassicRegisterExpenseView(member: .xavier)
          } label: {
            ClassicMovementActionLabel.expense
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

  struct ClassicFamilyBankHomeCards: View {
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
                    .containerRelativeFrame(.horizontal) { width, _ in width * (isWideTablet ? (width < 800 ? 0.49 : 0.34) : 0.84) }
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
              ClassicRegisterExpenseView(bankName: bank.displayName, bankID: bank.id) { id, amount, concept, date in
                try state.record(id: id, in: bank, units: amount, concept: concept, date: date,
                                 expense: true, isActive: canWrite)
                state.synchronizeSavedMovement(catalog, isActive: isActive)
              }
            } label: {
              ClassicMovementActionLabel.expense
            }
            .buttonStyle(.plain)
            .navigationLinkIndicatorVisibility(.hidden)
          }
        }
      }
      }
      .sheet(isPresented: $inviting) {
        ClassicFamilyInvitationEmailView(store: catalog.store, membership: catalog.family) {
          inviting = false
        }
      }
    }

    private func bankLink(_ bank: FamilyBank) -> some View {
      NavigationLink {
        ClassicFamilyBankDetail(bankID: bank.id, catalog: catalog, state: state, isActive: isActive, canWrite: canWrite) {
          await state.refresh(catalog, isActive: isActive)
        }
      } label: {
        if !catalog.family.isOwner {
          ClassicMemberBankBalanceCard(bank: bank, photo: state.snapshot.sharedPhotos?[bank.id])
        } else {
          ClassicFamilyBankVisualCard(
            bank: bank, photo: state.snapshot.memberPhotos?[bank.id] ?? state.snapshot.sharedPhotos?[bank.id],
            isOwnerBank: state.snapshot.ownerBankID == bank.id)
        }
      }
      .buttonStyle(.plain)
    }
  }

  struct ClassicMemberBankBalanceCard: View {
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
            ClassicSharedPiggyBankAvatar(symbol: bank.symbol ?? "sun.max.fill", photo: photo, size: 62)
          } else {
            Image("Mascot").resizable().scaledToFit()
          }
        }
        .frame(width: 72, height: 72)
        .accessibilityHidden(true)
      }
      .padding(18)
      .frame(maxWidth: .infinity, minHeight: 144, alignment: .leading)
      .background(shared ? ClassicPalette.surface : ClassicPalette.mint, in: RoundedRectangle(cornerRadius: 24))
      .overlay(alignment: .topTrailing) {
        if shared { ClassicSharedPiggyBankBadge().padding(8) }
      }
    }
  }

  struct ClassicFamilyBankVisualCard: View {
    @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
    let bank: FamilyBank
    let photo: Data?
    let isOwnerBank: Bool

    var body: some View {
      if bank.personalOwner == nil {
        ClassicSharedPiggyBankCard(
          name: bank.displayName, balance: MovementWorkspace.amount(bank.balance, currency: bank.currency),
          symbol: bank.symbol ?? "sun.max.fill", photo: photo)
      } else {
        ClassicPiggyBankCard(
          name: bank.displayName, imageName: "Avatar",
          balance: MovementWorkspace.amount(bank.balance, currency: bank.currency),
          symbol: "star.fill", customAvatar: AnyView(portrait))
      }
    }
    @ViewBuilder
    private var portrait: some View {
      if isOwnerBank, let profilePhotoStorageKey {
        ClassicProfileAvatar(storageKey: profilePhotoStorageKey, defaultAsset: "Avatar")
      } else if let photo, let image = UIImage(data: photo) {
        Image(uiImage: image).resizable().scaledToFill()
      } else {
        Image(systemName: "person.crop.circle.fill")
          .resizable().scaledToFit().padding(10).foregroundStyle(ClassicPalette.ink)
      }
    }

  }

  private struct ClassicFamilyBankCreation: View {
    @Environment(\.dismiss) private var dismiss
    let state: FamilyBankCatalogState
    let canWrite: () -> Bool
    let refresh: () async -> Void

    var body: some View {
      let members = state.snapshot.members
      let options = members.map {
        ClassicCreatePiggyBankView.SharedCreation.Member(id: $0.id.recordName, name: $0.name)
      }
      let creation = ClassicCreatePiggyBankView.SharedCreation(members: options) {
        id, name, currency, symbol, amount, selected in
        let recipients = members.filter { selected.contains($0.id.recordName) }
        try state.createShared(id: id, name: name, currency: currency, symbol: symbol,
                               amount: amount, members: recipients, isActive: canWrite)
        Task { await refresh() }
      }
      ClassicCreatePiggyBankView(sharedCreation: creation, onFinish: { dismiss() })
        .toolbar { Button("Cerrar") { dismiss() } }
    }
  }

  private struct ClassicFamilyBankDetail: View {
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
                .overlay(alignment: .topTrailing) { ClassicSharedPiggyBankBadge() }
            }
          }
        }
        ClassicPiggyBankGoalsSection(
          bank: bank.id, editable: catalog.family.isOwner || bank.personalOwner != nil)
        if catalog.family.isOwner {
          Section("Mesada semanal") {
            Button {
              editingAllowance = true
            } label: {
              if let allowance = bank.weeklyAllowance {
                let amount = MovementWorkspace.amount(allowance.amount, currency: bank.currency)
                LabeledContent("Cambiar mesada", value: "\(amount) · \(ClassicAllowanceEditor.weekdayName(allowance.weekday))")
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
                ClassicAddMoneyView(
                  bankName: bank.displayName, bankID: bank.id, weeklyAllowance: bank.weeklyAllowance
                ) { id, units, concept, date in
                  try await record(id, units: units, concept: concept, date: date, in: bank)
                }
              } label: {
                ClassicMovementActionLabel.deposit
              }
              .buttonStyle(.plain)
              .navigationLinkIndicatorVisibility(.hidden)
              .listRowBackground(Color.clear)
            }
            NavigationLink {
              ClassicRegisterExpenseView(bankName: bank.displayName, bankID: bank.id) { id, units, concept, date in
                try await record(id, units: units, concept: concept, date: date, in: bank,
                                 expense: true)
              }
            } label: {
              ClassicMovementActionLabel.expense
            }
            .buttonStyle(.plain)
            .navigationLinkIndicatorVisibility(.hidden)
            .listRowBackground(Color.clear)
          }
        }
        NavigationLink {
          ClassicFamilyHistoryView(bankID: bank.id, readOnly: !catalog.family.isOwner)
        } label: {
          Label("Ver historial completo", systemImage: "clock.arrow.circlepath")
        }
        if catalog.family.isOwner && bank.personalOwner == nil {
          ClassicSharedBankAccessEditor(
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
      .background(ClassicPalette.background.ignoresSafeArea())
      .classicTint()
      .navigationTitle(bank.displayName)
      .navigationBarTitleDisplayMode(.inline)
      .refreshable { await refresh() }
      .sheet(isPresented: $editingPhoto, onDismiss: {
        guard photoSaved else { return }
        photoSaved = false
        dismiss()
        returnToRoleHome?()
      }) {
        ClassicSharedBankPhotoEditor(
          symbol: bank.symbol ?? "sun.max.fill", current: state.snapshot.sharedPhotos?[bank.id]
        ) { data in
          try await state.saveSharedPhoto(data, bankID: bank.id, catalog: catalog, isActive: canWrite)
          photoSaved = true
          editingPhoto = false
        }
      }
      .sheet(isPresented: $editingAllowance) {
        NavigationStack {
          ClassicAllowanceEditor(allowance: bank.weeklyAllowance, currency: bank.currency) { allowance in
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
      let avatar = ClassicSharedPiggyBankAvatar(
        symbol: bank.symbol ?? "sun.max.fill", photo: state.snapshot.sharedPhotos?[bank.id], size: 68)
      if catalog.family.isOwner {
        Button { editingPhoto = true } label: {
          avatar.overlay(alignment: .bottomTrailing) { ClassicAvatarCameraBadge() }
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

  private struct ClassicSharedBankPhotoEditor: View {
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
            ClassicAvatarPhotoPicker(accessibilityTitle: "Elegir de la fototeca", size: 100) {
              ClassicSharedPiggyBankAvatar(symbol: symbol, photo: draft ?? current, size: 100)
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
            .buttonStyle(ClassicPrimaryActionButtonStyle())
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

  private struct ClassicSharedBankAccessEditor: View {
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
            .buttonStyle(ClassicPrimaryActionButtonStyle())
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

  private struct ClassicAllowanceEditor: View {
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
            .formKeyboard(.numberPad, initialFocus: true)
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
