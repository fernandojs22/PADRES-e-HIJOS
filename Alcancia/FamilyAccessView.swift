#if DEBUG || FAMILY_ICLOUD
  import CloudKit
  import SwiftData
  import SwiftUI

  struct FamilySessionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("lastConfirmedFamily") private var lastConfirmedFamily = ""
    @AppStorage(AdministratorDesignMode.simpleKey) private var administratorSimpleMode = false
    @AppStorage("lastConfirmedFamilyIdentity") private var lastConfirmedFamilyIdentity = Data()
    @AppStorage("lastConfirmedFamilyZone") private var lastConfirmedFamilyZone = Data()
    @State private var store = FamilySharingStore.shared
    @State private var selectedFamily: FamilySharingStore.Membership?
    @State private var selectedAccount: String?
    @State private var selectedLedger: Result<ModelContainer, Error>?
    @State private var sessionNeedsCheck = true
    @State private var sessionCheckRunning = true
    @State private var sessionCheckID = UUID()
    #if DEBUG
      @State private var expenseTrial: ExpenseSharingTrial.InvitationScope?
    #endif
    @State private var exitRequest: FamilySharingStore.Membership?
    @State private var localSessionAvailable = false
    @State private var checkedLocalAccount: String?
    @State private var memberSetup: FamilySharingStore.Membership?

    private struct SavedZone: Codable {
      let name: String
      let owner: String
      var givenName: String? = nil
      var familyName: String? = nil
      var ownerNickname: String? = nil
    }

    private var selectedAccessNeedsCheck: Bool {
      guard let selectedFamily, !store.isBusy else { return false }
      return store.accountLedgerKey != selectedAccount
        || !store.memberships.contains(selectedFamily)
    }

    private var protectsSession: Bool { sessionNeedsCheck || selectedAccessNeedsCheck }

    private var canUseSession: Bool { !protectsSession || localSessionAvailable }

    private var preferenceSession: FamilySessionSelection? {
      guard scenePhase == .active, !protectsSession, let family = selectedFamily,
        let account = selectedAccount, store.accountLedgerKey == account
      else { return nil }
      return .init(familyID: family.familyID, isOwner: family.isOwner, accountKey: account)
    }

    private var availableInvitation: Binding<FamilySharingStore.Invitation?> {
      Binding {
        protectsSession || selectedFamily?.isOwner == false ? nil : store.invitation
      } set: { invitation in
        if selectedFamily?.isOwner != false { store.invitation = invitation }
      }
    }

    private var showingExpenseTrial: Bool {
      #if DEBUG
        expenseTrial != nil
      #else
        false
      #endif
    }

    @ViewBuilder
    private var welcomeEntry: some View {
      if sessionNeedsCheck {
        sessionCheckStatus
          .navigationTitle("Recuperar acceso")
      } else {
        WelcomePreviewView(sharing: store, onFamilySelected: open)
      }
    }

    var body: some View {
      Group {
        if let memberSetup, let account = store.accountLedgerKey {
          NavigationStack {
            FamilyOnboardingView(isOwner: false, cancel: { self.memberSetup = nil }) { _, profile in
              try completeMemberSetup(profile, family: memberSetup, account: account)
            }
          }
          .task(id: memberSetup.id) {
            let catalog = FamilyBankCatalog(
              store: store, family: memberSetup, expectedAccountKey: account)
            let state = FamilyBankCatalogState()
            state.restoreCache(.init(accountKey: account, familyID: memberSetup.familyID, isOwner: false))
            await state.refresh(catalog) {
              self.memberSetup == memberSetup && store.accountLedgerKey == account
            }
          }
        } else if let selectedFamily, let selectedLedger, !showingExpenseTrial {
          Group {
            if selectedFamily.isOwner {
              // Sin acceso conserva la familia recordada. La compra se ofrece
              // al pulsar «Comenzar como administrador».
              AdministratorPurchaseGate(noAccess: {
                AnyView(NavigationStack {
                  WelcomePreviewView(sharing: store, onFamilySelected: open)
                })
              }) {
                confirmedHome(for: selectedFamily, ledger: selectedLedger)
              }
            } else {
              confirmedHome(for: selectedFamily, ledger: selectedLedger)
            }
          }
          .opacity(canUseSession ? 1 : 0)
          .allowsHitTesting(canUseSession)
          .accessibilityHidden(!canUseSession)
          .overlay {
            if !canUseSession { sessionCheckStatus }
          }
        } else {
          NavigationStack {
            #if DEBUG
              if let expenseTrial {
                ExpenseSharingTrialView(store: store, invitedFamilyID: expenseTrial.familyID)
                  .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                      Button("Volver") { self.expenseTrial = nil }
                    }
                  }
              } else {
                welcomeEntry
              }
            #else
              welcomeEntry
            #endif
          }
        }
      }
      .id(selectedFamily?.id)
      .sheet(item: availableInvitation) { invitation in
        #if DEBUG
          if let scope = ExpenseSharingTrial.InvitationScope(
            zoneName: invitation.metadata.share.recordID.zoneID.zoneName)
          {
            ExpenseTrialInvitationView(trial: scope.trial, invitation: invitation, store: store) {
              expenseTrial = scope
            }
          } else {
            FamilyInvitationView(store: store, invitation: invitation, onFamilySelected: startMemberSetup)
          }
        #else
          FamilyInvitationView(store: store, invitation: invitation, onFamilySelected: startMemberSetup)
        #endif
      }
      .sheet(item: $exitRequest) { family in
        if let account = store.accountLedgerKey {
          MemberExitPINView(
            attempts: MemberExitPINAttempts(key: "exitPIN.\(account).\(family.familyID.uuidString)"),
            readPolicy: { try await store.memberExitPolicy(for: family) }
          ) {
            guard selectedFamily == family, store.accountLedgerKey == account else { return }
            returnToWelcome()
          }
        }
      }
      .task(id: preferenceSession) {
        guard let session = preferenceSession, let family = selectedFamily,
          let account = session.accountKey
        else { return }
        while !Task.isCancelled && preferenceSession == session {
          await FamilyPreferenceSync.shared.synchronize(store: store, family: family, account: account) {
            !Task.isCancelled && preferenceSession == session && !store.ledgerAccessNeedsCheck
              && store.memberships.contains(family)
          }
          try? await Task.sleep(for: .seconds(20))
        }
      }
      .task(id: sessionCheckID) {
        restoreLocalSession()
        await verifyRememberedSession()
      }
      .task {
        await store.registerBackgroundUpdates()
      }
      .task(id: store.deferredExpensePending && scenePhase == .active) {
        while store.deferredExpensePending && scenePhase == .active && !Task.isCancelled {
          try? await Task.sleep(for: .seconds(8))
          guard !Task.isCancelled else { return }
          await store.refresh()
        }
      }
      .onReceive(NotificationCenter.default.publisher(for: .CKAccountChanged)) { _ in
        Task { @MainActor in
          localSessionAvailable = false
          checkedLocalAccount = nil
          exitRequest = nil
          memberSetup = nil
          store.invalidateAccount()
          #if DEBUG
            if lastConfirmedFamily.isEmpty { expenseTrial = nil }
          #endif
          if !lastConfirmedFamily.isEmpty {
            requestSessionCheck()
            restoreLocalSession()
          }
          await store.registerBackgroundUpdates()
        }
      }
      .onReceive(NotificationCenter.default.publisher(for: .NSUbiquityIdentityDidChange)) { _ in
        checkedLocalAccount = nil
        restoreLocalSession()
        if !localSessionAvailable { requestSessionCheck() }
      }
      .onChange(of: selectedAccessNeedsCheck) { _, needsCheck in
        if needsCheck, !sessionNeedsCheck { requestSessionCheck() }
      }
      .onChange(of: scenePhase) { _, phase in
        guard phase == .active else { return }
        restoreLocalSession()
        Task { await store.registerBackgroundUpdates() }
        if sessionNeedsCheck {
          if !sessionCheckRunning { requestSessionCheck() }
        } else if selectedFamily != nil {
          Task { await store.refresh(includingLedger: true) }
        }
      }
    }

    private func restoreLocalSession() {
      localSessionAvailable = false
      guard let selection = FamilySessionSelection(storedValue: lastConfirmedFamily),
        let account = selection.accountKey,
        selection.canRestoreLocally(
          currentAccountKey: store.accountLedgerKey, checkedAccountKey: checkedLocalAccount,
          deviceIdentityMatches: savedICloudIdentityMatches),
        let zone = try? JSONDecoder().decode(SavedZone.self, from: lastConfirmedFamilyZone)
      else { return }
      let id = CKRecordZone.ID(zoneName: zone.name, ownerName: zone.owner)
      if selectedFamily == nil {
        selectedLedger = LocalMovementLedger.familyContainer(
          accountKey: account, familyID: selection.familyID)
        selectedAccount = account
        selectedFamily = .init(id: id, familyID: selection.familyID, isOwner: selection.isOwner,
                               ownerGivenName: zone.givenName, familyName: zone.familyName,
                               ownerNickname: zone.ownerNickname)
      }
      localSessionAvailable = selectedFamily?.id == id && selectedAccount == account
    }

    private var savedICloudIdentityMatches: Bool? {
      guard let token = FileManager.default.ubiquityIdentityToken as? NSObject,
        !lastConfirmedFamilyIdentity.isEmpty
      else { return nil }
      guard let saved = try? NSKeyedUnarchiver.unarchivedObject(
        ofClasses: [token.classForCoder], from: lastConfirmedFamilyIdentity)
      else { return false }
      return token.isEqual(saved)
    }

    private var sessionCheckStatus: some View {
      VStack(spacing: 14) {
        if sessionCheckRunning {
          ProgressView("Comprobando tu acceso a iCloud")
        } else {
          Text("iCloud todavía no pudo comprobar tu acceso. La app volverá a intentarlo.")
          Button("Reintentar", action: requestSessionCheck)
        }
      }
      .multilineTextAlignment(.center)
      .padding(24)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Palette.background.ignoresSafeArea())
      .foregroundStyle(Palette.ink)
    }

    private func confirmedHome(
      for family: FamilySharingStore.Membership, ledger: Result<ModelContainer, Error>
    ) -> some View {
      let role: AppRole = family.isOwner ? .administrator : .member
      let account = selectedAccount
      let canAccess = {
        !protectsSession && !store.isBusy && !store.ledgerAccessNeedsCheck
          && store.accountLedgerKey == account
          && selectedFamily == family && store.memberships.contains(family)
      }
      let canDisplay = {
        canUseSession && selectedFamily == family && selectedAccount == account
      }
      let isSelected = {
        !protectsSession && store.accountLedgerKey == account && selectedFamily == family
      }
      return Group {
        if role == .administrator && administratorSimpleMode {
          ClassicLocalMovementWorkspaceView(
            role: role, onExit: requestExit, familyStore: ledger, family: family, store: store,
            accountKey: account, canAccess: canAccess, canDisplay: canDisplay,
            isSelected: isSelected)
        } else {
          LocalMovementWorkspaceView(
            role: role, onExit: requestExit, familyStore: ledger, family: family, store: store,
            accountKey: account, canAccess: canAccess, canDisplay: canDisplay,
            isSelected: isSelected)
        }
      }
        .environment(\.familyQuickAmounts, account.flatMap { account in
          canDisplay() ? store.quickAmounts(for: family, account: account) : nil
        } ?? .defaults)
        .environment(
          \.profilePhotoStorageKey, account.map {
            FamilyOnboardingProfile.photoKey(account: $0, family: family)
          })
    }

    private func requestExit() {
      if let selectedFamily, !selectedFamily.isOwner {
        guard !protectsSession else { return }
        if store.consumePreparedMemberExit(for: selectedFamily, accountKey: selectedAccount) {
          returnToWelcome()
        } else {
          exitRequest = selectedFamily
        }
      } else {
        returnToWelcome()
      }
    }

    private func returnToWelcome() {
      if selectedFamily?.isOwner != false { store.invitation = nil }
      exitRequest = nil
      lastConfirmedFamily = ""
      lastConfirmedFamilyIdentity = Data()
      lastConfirmedFamilyZone = Data()
      localSessionAvailable = false
      checkedLocalAccount = nil
      sessionNeedsCheck = false
      sessionCheckRunning = false
      sessionCheckID = UUID()
      selectedFamily = nil
      selectedAccount = nil
      selectedLedger = nil
      #if DEBUG
        expenseTrial = nil
      #endif
    }

    private func requestSessionCheck() {
      guard !lastConfirmedFamily.isEmpty else { return }
      sessionNeedsCheck = true
      sessionCheckRunning = true
      sessionCheckID = UUID()
    }

    private func verifyRememberedSession() async {
      guard let selection = FamilySessionSelection(storedValue: lastConfirmedFamily) else {
        sessionNeedsCheck = false
        sessionCheckRunning = false
        return
      }

      let requestID = sessionCheckID
      let savedValue = lastConfirmedFamily
      defer {
        if sessionCheckID == requestID { sessionCheckRunning = false }
      }
      var retryDelay = 2
      while !Task.isCancelled, lastConfirmedFamily == savedValue {
        let verification = await store.verifyRememberedSession(selection)
        guard !Task.isCancelled, lastConfirmedFamily == savedValue,
          sessionCheckID == requestID
        else { return }

        switch verification {
        case .confirmed(let accountKey):
          guard let family = store.memberships.first(where: {
            selection.matches(familyID: $0.familyID, isOwner: $0.isOwner)
          }) else {
            FamilyBankCache(
              accountKey: accountKey, familyID: selection.familyID, isOwner: selection.isOwner)
              .clear()
            returnToWelcome()
            return
          }
          if selectedFamily == family, selectedAccount == accountKey {
            selectedFamily = family
            remember(family, accountKey: accountKey)
            restoreLocalSession()
          } else {
            open(family)
          }
          sessionNeedsCheck = selectedFamily != family || selectedAccount != accountKey
          return
        case .ended:
          returnToWelcome()
          return
        case .pending(let verifiedAccountKey):
          checkedLocalAccount = verifiedAccountKey
          restoreLocalSession()
          sessionCheckRunning = false
          guard scenePhase == .active else { return }
          try? await Task.sleep(for: .seconds(retryDelay))
          retryDelay = min(retryDelay * 2, 8)
        }
      }
    }

    private func startMemberSetup(_ family: FamilySharingStore.Membership) {
      guard !family.isOwner, let account = store.accountLedgerKey,
        store.memberships.contains(family)
      else { return }
      let key = FamilyOnboardingProfile.photoKey(account: account, family: family)
      UserDefaults.standard.set(true, forKey: key + ".needsSetup")
      memberSetup = family
    }

    private func completeMemberSetup(
      _ draft: FamilyOnboardingProfile, family: FamilySharingStore.Membership, account: String
    ) throws {
      guard store.accountLedgerKey == account, store.memberships.contains(family), !store.isBusy
      else { throw FamilyBank.Failure.invalidAccess }
      let key = FamilyOnboardingProfile.photoKey(account: account, family: family)
      var profile = draft
      profile.pendingNickname = UUID()
      try profile.save(at: key)
      try FamilyPreferenceSync.shared.saveProfile(
        at: key, gender: profile.gender, birthDate: profile.birthDate)
      try profile.saveAvatar(at: key)
      UserDefaults.standard.removeObject(forKey: key + ".needsSetup")
      memberSetup = nil
      open(family)
    }

    private func open(_ family: FamilySharingStore.Membership) {
      guard selectedFamily == nil || selectedFamily?.isOwner == true || selectedFamily == family,
        !store.isBusy, store.memberships.contains(family),
        let accountKey = store.accountLedgerKey
      else { return }
      let key = FamilyOnboardingProfile.photoKey(account: accountKey, family: family)
      if !family.isOwner, UserDefaults.standard.bool(forKey: key + ".needsSetup") {
        memberSetup = family
        return
      }
      selectedLedger = LocalMovementLedger.familyContainer(
        accountKey: accountKey, familyID: family.familyID)
      remember(family, accountKey: accountKey)
      selectedAccount = accountKey
      selectedFamily = family
      restoreLocalSession()
    }

    private func remember(_ family: FamilySharingStore.Membership, accountKey: String) {
      let previous = FamilySessionSelection(storedValue: lastConfirmedFamily)
      checkedLocalAccount = accountKey
      lastConfirmedFamily = FamilySessionSelection(
        familyID: family.familyID, isOwner: family.isOwner, accountKey: accountKey).storedValue
      lastConfirmedFamilyZone = (try? JSONEncoder().encode(SavedZone(
        name: family.id.zoneName, owner: family.id.ownerName, givenName: family.ownerGivenName,
        familyName: family.familyName, ownerNickname: family.ownerNickname))) ?? Data()
      if let token = FileManager.default.ubiquityIdentityToken,
        let archived = try? NSKeyedArchiver.archivedData(
          withRootObject: token, requiringSecureCoding: true)
      {
        lastConfirmedFamilyIdentity = archived
      } else if previous?.accountKey != accountKey {
        lastConfirmedFamilyIdentity = Data()
      }
    }
  }

  private func familyAccessLabel(for family: FamilySharingStore.Membership) -> some View {
    let reference = String(family.familyID.uuidString.prefix(8))
    let name = family.familyName ?? family.ownerDisplayName?.trimmingCharacters(in: .whitespacesAndNewlines)
    return DreamRow(
      title: Text(verbatim: name.flatMap { $0.isEmpty ? nil : $0 } ?? AppLanguage.text("Familia")),
      detail: Text(verbatim: "\(AppLanguage.text(family.isOwner ? "Administrador" : "Miembro")) · \(reference)")
    ) {
      DreamTile(
        systemImage: family.isOwner ? "person.fill" : "person.2.fill",
        color: family.isOwner ? .blue : .lilac)
    }
  }

  struct FamilyAccessView: View {
    enum Mode {
      case administrator
      case recovery

      var title: String {
        switch self {
        case .administrator: return "Comenzar"
        case .recovery: return "Recuperar acceso"
        }
      }

      func includes(_ family: FamilySharingStore.Membership) -> Bool {
        switch self {
        case .administrator: return family.isOwner
        case .recovery: return true
        }
      }
    }

    let store: FamilySharingStore
    let mode: Mode
    let onFamilySelected: (FamilySharingStore.Membership) -> Void
    @State private var checkedAccess = false
    @State private var startedAutomaticCheck = false
    @State private var ownerAwaitingAccess: FamilySharingStore.Membership?

    private var eligibleFamilies: [FamilySharingStore.Membership] {
      store.memberships.filter(mode.includes)
    }

    private var createFamilyTitle: String {
      store.ownFamilyIsArchived ? "Crear otra familia" : "Crear familia"
    }

    /// Familia que puede abrirse sin preguntar: solo si iCloud confirmó el acceso
    /// y la cuenta es dueña de exactamente una.
    static func automaticFamily(
      in memberships: [FamilySharingStore.Membership], isConfirmed: Bool
    ) -> FamilySharingStore.Membership? {
      let owned = memberships.filter(\.isOwner)
      return isConfirmed && owned.count == 1 ? owned.first : nil
    }

    private func waitForStore() async {
      while store.isBusy, !Task.isCancelled {
        try? await Task.sleep(for: .milliseconds(250))
      }
    }

    private func openOwnFamilyIfConfirmed() async {
      guard mode == .administrator, !startedAutomaticCheck else { return }
      startedAutomaticCheck = true
      await waitForStore()
      guard !Task.isCancelled else { return }
      // Salir de la pantalla no debe interrumpir la consulta a iCloud a medias.
      await Task { await store.refresh() }.value
      await waitForStore()
      guard !Task.isCancelled,
        let family = Self.automaticFamily(
          in: store.memberships,
          isConfirmed: store.accountLedgerKey != nil && !store.ledgerAccessNeedsCheck)
      else { return }
      onFamilySelected(family)
    }

    /// El administrador sin compra pasa primero por la pantalla de compra.
    private func select(_ family: FamilySharingStore.Membership) {
      if family.isOwner && !AdministratorPurchaseStore.shared.hasAccess {
        ownerAwaitingAccess = family
      } else {
        onFamilySelected(family)
      }
    }

    private func openAfterPurchase(_ family: FamilySharingStore.Membership) async {
      await waitForStore()
      guard !Task.isCancelled else { return }
      if store.memberships.contains(family) { onFamilySelected(family) }
      ownerAwaitingAccess = nil
    }

    var body: some View {
      DreamEntryPage(
        title: Text(verbatim: AppLanguage.text(mode.title)),
        subtitle: mode == .recovery ? Text("Volvamos a encontrar tus alcancías.") : nil
      ) { height in
        DreamChest(width: min(height * 0.62, 340))
      } content: {
        VStack(alignment: .leading, spacing: 4) {
          switch mode {
          case .administrator:
            if store.ownFamilyIsArchived {
              DreamRow(title: Text("Tu familia anterior está archivada. Puedes crear otra con esta cuenta.")) {
                DreamTile(systemImage: "archivebox.fill", color: .sun)
              }
            } else if eligibleFamilies.isEmpty {
              DreamRow(title: Text("Crea una familia en iCloud. Podrás invitar a alguien desde tu iPhone.")) {
                DreamTile(systemImage: "person.2.fill", color: .lilac)
              }
            } else {
              DreamRow(title: Text("Tu familia está lista.")) {
                DreamTile(systemImage: "person.2.fill", color: .lilac)
              }
            }
          case .recovery:
            DreamRow(title: Text("Usa la misma cuenta de iCloud con la que creaste tu familia o aceptaste la invitación.")) {
              DreamTile(systemImage: "person.fill", color: .blue)
            }
          }
        }
        .dreamCard(padding: 12)

        if mode == .administrator && eligibleFamilies.isEmpty {
          NavigationLink {
            FamilyOnboardingView(isOwner: true, finish: createFamily)
          } label: {
            DreamButtonLabel(LocalizedStringKey(createFamilyTitle), systemImage: "plus.circle.fill")
          }
          .buttonStyle(DreamPressStyle())
          .disabled(store.isBusy)
        }

        Button {
          Task {
            await store.refresh()
            if mode == .recovery && store.memberships.isEmpty {
              try? await Task.sleep(for: .seconds(1))
              guard !Task.isCancelled else { return }
              await store.refresh()
            }
            guard !store.isBusy else { return }
            checkedAccess = true
            if eligibleFamilies.count == 1, let family = eligibleFamilies.first {
              select(family)
            }
          }
        } label: {
          DreamButtonLabel(
            "Comprobar mi acceso", systemImage: "icloud.fill",
            tone: mode == .recovery ? .ink : .soft)
        }
        .buttonStyle(DreamPressStyle())
        .disabled(store.isBusy)

        DreamStatusCard(
          title: Text("Estado de iCloud"),
          detail: store.isBusy
            ? Text("Esperando a iCloud")
            : (mode == .recovery && !checkedAccess
              ? Text("Comprueba tu cuenta de iCloud para ver las familias disponibles.")
              : Text(verbatim: AppLanguage.text(store.status))),
          working: store.isBusy)

        if !store.isBusy && !eligibleFamilies.isEmpty && (mode != .recovery || checkedAccess) {
          VStack(alignment: .leading, spacing: 4) {
            DreamFieldLabel(title: mode == .recovery ? "Elige tu familia" : "Familias")
            ForEach(eligibleFamilies) { membership in
              Button {
                select(membership)
              } label: {
                HStack {
                  familyAccessLabel(for: membership)
                  Spacer(minLength: 8)
                  DreamChevron()
                }
                .frame(minHeight: 48)
                .contentShape(Rectangle())
              }
              .buttonStyle(DreamPressStyle())
            }
          }
          .dreamCard(padding: 14)
        }
      }
      .navigationTitle(mode.title)
      .task { await openOwnFamilyIfConfirmed() }
      .navigationDestination(
        isPresented: Binding {
          ownerAwaitingAccess != nil
        } set: { isPresented in
          if !isPresented { ownerAwaitingAccess = nil }
        }
      ) {
        if let family = ownerAwaitingAccess {
          AdministratorPurchaseGate {
            ProgressView().task { await openAfterPurchase(family) }
          }
        }
      }
    }

    private func createFamily(_ name: String?, _ profile: FamilyOnboardingProfile) async throws {
      guard let name, !store.isBusy else { throw FamilyBank.Failure.invalidAccess }
      if store.accountLedgerKey == nil { await store.refresh() }
      guard let account = store.accountLedgerKey else { throw FamilyBank.Failure.invalidAccess }
      await store.createFamily(name: name, nickname: profile.nickname)
      guard let family = eligibleFamilies.first, store.accountLedgerKey == account
      else { throw FamilyBank.Failure.invalidAccess }
      let key = FamilyOnboardingProfile.photoKey(account: account, family: family)
      try profile.save(at: key)
      try FamilyPreferenceSync.shared.saveProfile(
        at: key, gender: profile.gender, birthDate: profile.birthDate)
      try profile.saveAvatar(at: key)
      UserDefaults.standard.set(profile.nickname, forKey: "administrator.greeting.\(account)")
      UserDefaults.standard.set(profile.nickname, forKey: key + ".greeting")
      try FamilyPreferenceSync.shared.saveGreeting(profile.nickname, at: key)
      if let photo = UserDefaults.standard.data(forKey: key) {
        try FamilyPreferenceSync.shared.savePortrait(photo, animal: UserDefaults.standard.string(forKey: FamilyOnboardingProfile.animalKey(for: key)) ?? "", at: key)
      }
      let catalog = FamilyBankCatalog(store: store, family: family, expectedAccountKey: account)
      let preload = FamilyBankCatalogState()
      preload.restoreCache(.init(accountKey: account, familyID: family.familyID, isOwner: true))
      await preload.refresh(catalog) {
        store.accountLedgerKey == account && store.memberships.contains(family)
      }
      guard store.accountLedgerKey == account, store.memberships.contains(family)
      else { throw FamilyBank.Failure.invalidAccess }
      onFamilySelected(family)
    }
  }

  struct FamilyProfileView: View {
    let store: FamilySharingStore
    let membership: FamilySharingStore.Membership
    let onExit: () -> Void
    let manageMembers: () -> AnyView
    @State private var confirmingClose = false
    @State private var showingClosed = false
    @State private var closing = false

    private var isConfirmed: Bool {
      !store.isBusy && store.memberships.contains(membership)
    }

    private var isClosing: Bool {
      membership.isOwner && store.closingFamilyID == membership.familyID
    }

    var body: some View {
      DreamPage(
        title: Text(membership.isOwner ? "Mi familia" : "Familia invitada"),
        subtitle: Text("Tu familia en iCloud"), backEnabled: !closing,
        banner: isConfirmed
          ? DreamBanner(
            title: Text(verbatim: membership.familyName ?? AppLanguage.text("Tu familia")),
            detail: Text(membership.isOwner ? "Eres el administrador." : "Eres miembro."),
            art: .characters([.asset("AnimalMiembroChico1"), .asset("AnimalAdminHombre1")]))
          : nil
      ) {
        VStack(alignment: .leading, spacing: 4) {
          DreamFieldLabel(title: "Mi acceso")
          if isConfirmed {
            DreamRow(
              title: Text(membership.isOwner ? "Administrador" : "Miembro"), detail: Text("Rol")
            ) { DreamTile(systemImage: "person.fill", color: .blue) }
            if !membership.isOwner {
              DreamDivider()
              DreamRow(title: Text("Solo lectura")) {
                DreamTile(systemImage: "eye", color: .teal)
              }
            }
          } else {
            Text(store.isBusy ? "Comprobando acceso…" : "Acceso sin confirmar.").dreamFont(15.5)
          }
        }
        .dreamCard(padding: 12)
        memberManagement
      } secondary: {
        VStack(spacing: 10) {
          DreamRow(
            title: Text("Estado de iCloud"),
            detail: store.isBusy
              ? Text("Esperando a iCloud") : Text(verbatim: AppLanguage.text(store.status))
          ) {
            if store.isBusy {
              ProgressView().frame(width: 42, height: 42)
            } else {
              DreamTile(systemImage: "icloud.fill", color: .teal)
            }
          }
          Button {
            Task { await store.refresh() }
          } label: {
            DreamButtonLabel("Volver a comprobar", systemImage: "arrow.clockwise", tone: .soft)
          }
          .buttonStyle(DreamPressStyle())
          .disabled(store.isBusy)
        }
        .dreamCard(padding: 12)
        if membership.isOwner && (isConfirmed || (isClosing && !store.isBusy)) {
          if isClosing {
            Button(role: .destructive) {
              Task { await closeFamily() }
            } label: {
              DreamButtonLabel("Completar cierre", systemImage: "trash", tone: .destructive)
            }
            .buttonStyle(DreamPressStyle())
          } else {
            Button(role: .destructive) {
              confirmingClose = true
            } label: {
              DreamButtonLabel("Cerrar familia", systemImage: "trash", tone: .destructive)
            }
            .buttonStyle(DreamPressStyle())
          }
        }
      }
      .navigationTitle(membership.isOwner ? "Mi familia" : "Familia invitada")
      .navigationBarBackButtonHidden(closing)
      .overlay { if closing { FamilyActionProgress("Cerrando tu familia…") } }
      .alert("¿Cerrar tu familia?", isPresented: $confirmingClose) {
        Button("Volver", role: .cancel) {}
        Button("Cerrar familia", role: .destructive) {
          Task { await closeFamily() }
        }
      } message: {
        Text("Se archivará tu familia propia y se retirará el acceso a la familia y a sus alcancías. Podrás seguir entrando a las familias que te hayan invitado.")
      }
      .alert("Familia cerrada", isPresented: $showingClosed) {
        Button("Entendido", action: onExit)
      }
    }

    private func closeFamily() async {
      guard !closing else { return }
      closing = true
      defer { closing = false }
      let succeeded = await store.closeFamily(membership)
      AppLanguage.resetAfterClosingFamily(succeeded: succeeded)
      showingClosed = succeeded
    }

    @ViewBuilder
    private var memberManagement: some View {
      if isConfirmed && membership.isOwner && !isClosing {
          NavigationLink {
            manageMembers()
          } label: {
            DreamRow(
              title: Text("Miembros y alcancías"), detail: Text("Nombres, permisos y PIN")
            ) {
              DreamTile(systemImage: "person.2.fill", color: .lilac)
            } trailing: {
              DreamChevron()
            }
            .dreamCard(padding: 12)
          }
          .buttonStyle(DreamPressStyle())
      }
    }
  }

  struct FamilyInvitationLookupView: View {
    let store: FamilySharingStore
    @State private var input = ""
    @State private var searching = false
    @State private var message: String?

    var body: some View {
      DreamEntryPage(
        title: Text("Tengo una invitación"), subtitle: Text("Pega el código que te enviaron.")
      ) { height in
        HStack(alignment: .bottom, spacing: 8) {
          DreamCharacter(avatar: .asset("AnimalMiembroChico1"), size: min(height * 0.7, 300))
          DreamPicture(symbol: "💌", size: min(height * 0.34, 130))
        }
        .padding(.bottom, -height * 0.05)
      } content: {
        VStack(alignment: .leading, spacing: 12) {
          DreamFieldLabel(title: "Código o enlace de iCloud")
          TextField("Código o enlace de iCloud", text: $input)
            .formKeyboard(.URL, capitalization: .never, initialFocus: !searching)
            .autocorrectionDisabled()
            .disabled(searching)
            .dreamField(height: 70)
          Button {
            Task { await findInvitation() }
          } label: {
            DreamButtonLabel(
              searching ? "Buscando…" : "Buscar invitación", systemImage: "envelope.open.fill")
          }
          .buttonStyle(DreamPressStyle())
          .disabled(searching || store.isBusy || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
          if let message {
            Text(verbatim: AppLanguage.text(message)).dreamFont(15, .bold)
              .foregroundStyle(Palette.muted)
          }
        }
        .dreamCard()
        DreamCaption("Pega el código o el enlace que te enviaron. También puedes abrir el enlace desde Mensajes.")
      }
      .navigationTitle("Tengo una invitación")
    }

    private func findInvitation() async {
      guard !searching else { return }
      guard let url = FamilyInvitationAddress.url(from: input) else {
        message = "Revisa el código o pega el enlace completo de iCloud."
        return
      }
      searching = true
      message = nil
      defer { searching = false }
      do {
        try await store.findInvitation(at: url)
      } catch {
        message = "No se encontró una invitación disponible. Revisa el código y la cuenta de iCloud que recibió la invitación."
      }
    }
  }

  struct FamilyInvitationView: View {
    let store: FamilySharingStore
    let invitation: FamilySharingStore.Invitation
    let onFamilySelected: (FamilySharingStore.Membership) -> Void

    var body: some View {
      NavigationStack {
        DreamEntryPage(
          title: Text("Invitación privada"), subtitle: Text("¡Te están esperando!"),
          leading: .none
        ) { height in
          HStack(alignment: .bottom, spacing: 0) {
            DreamChest(width: min(height * 0.42, 220))
            DreamCharacter(avatar: .asset("AnimalMiembroChico1"), size: min(height * 0.66, 280))
          }
          .padding(.bottom, -height * 0.05)
        } content: {
          VStack(spacing: 12) {
            if let title = invitation.metadata.share[CKShare.SystemFieldKey.title] as? String,
              title != "Cofre de Sueños", !title.isEmpty
            {
              Text(title).dreamFont(22, .heavy, relativeTo: .title2)
            }
            if let owner = invitation.metadata.ownerIdentity.nameComponents?.formatted(), !owner.isEmpty {
              Text("Invitación de \(owner)").dreamFont(15.5, .bold)
                .foregroundStyle(Palette.muted)
            }
            Text("Únete a esta familia para usar los accesos que te habilitaron.")
              .dreamFont(16.5, .bold)
              .multilineTextAlignment(.center)
            Button {
              Task {
                await store.accept(invitation)
                if let family = store.confirmedMembership(for: invitation) {
                  store.invitation = nil
                  onFamilySelected(family)
                }
              }
            } label: {
              DreamButtonLabel(
                "Unirme a la familia", systemImage: "checkmark.circle.fill", tone: .blue)
            }
            .buttonStyle(DreamPressStyle())
            .disabled(store.isBusy)
          }
          .frame(maxWidth: .infinity)
          .dreamCard(padding: 18)
          DreamStatusCard(
            title: Text("Estado de iCloud"),
            detail: store.isBusy
              ? Text("Esperando a iCloud") : Text(verbatim: AppLanguage.text(store.status)),
            working: store.isBusy)
          Button { store.invitation = nil } label: {
            DreamButtonLabel("Cerrar", tone: .white)
          }
          .buttonStyle(DreamPressStyle())
          .disabled(store.isBusy)
        }
      }
      .interactiveDismissDisabled(store.isBusy)
      .task(id: store.memberExpensePending) {
        while store.memberExpensePending && !Task.isCancelled {
          try? await Task.sleep(for: .seconds(8))
          guard !Task.isCancelled else { return }
          await store.accept(invitation)
          if let family = store.confirmedMembership(for: invitation) {
            store.invitation = nil
            onFamilySelected(family)
          }
        }
      }
    }
  }
#endif
