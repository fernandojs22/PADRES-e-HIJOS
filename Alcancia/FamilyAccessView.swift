#if DEBUG
  import CloudKit
  import SwiftData
  import SwiftUI

  struct FamilySessionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("lastConfirmedFamily") private var lastConfirmedFamily = ""
    @AppStorage("lastConfirmedFamilyIdentity") private var lastConfirmedFamilyIdentity = Data()
    @AppStorage("lastConfirmedFamilyZone") private var lastConfirmedFamilyZone = Data()
    @State private var store = FamilySharingStore.shared
    @State private var selectedFamily: FamilySharingStore.Membership?
    @State private var selectedAccount: String?
    @State private var selectedLedger: Result<ModelContainer, Error>?
    @State private var sessionNeedsCheck = true
    @State private var sessionCheckRunning = true
    @State private var sessionCheckID = UUID()
    @State private var expenseTrial: ExpenseSharingTrial.InvitationScope?
    @State private var exitRequest: FamilySharingStore.Membership?
    @State private var localSessionAvailable = false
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

    private var availableInvitation: Binding<FamilySharingStore.Invitation?> {
      Binding {
        protectsSession || selectedFamily?.isOwner == false ? nil : store.invitation
      } set: { invitation in
        if selectedFamily?.isOwner != false { store.invitation = invitation }
      }
    }

    var body: some View {
      Group {
        if let memberSetup, let account = store.accountLedgerKey {
          NavigationStack {
            FamilyOnboardingView(isOwner: false) { _, profile in
              try completeMemberSetup(profile, family: memberSetup, account: account)
            }
            .toolbar {
              ToolbarItem(placement: .cancellationAction) {
                Button("Volver") { self.memberSetup = nil }
              }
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
        } else if let selectedFamily, let selectedLedger, expenseTrial == nil {
          confirmedHome(for: selectedFamily, ledger: selectedLedger)
            .opacity(canUseSession ? 1 : 0)
            .allowsHitTesting(canUseSession)
            .accessibilityHidden(!canUseSession)
            .overlay {
              if !canUseSession { sessionCheckStatus }
            }
        } else {
          NavigationStack {
            if let expenseTrial {
              ExpenseSharingTrialView(store: store, invitedFamilyID: expenseTrial.familyID)
                .toolbar {
                  ToolbarItem(placement: .cancellationAction) {
                    Button("Volver") { self.expenseTrial = nil }
                  }
                }
            } else if sessionNeedsCheck {
              sessionCheckStatus
                .navigationTitle("Recuperar acceso")
            } else {
              WelcomePreviewView(sharing: store, onFamilySelected: open)
              }
          }
        }
      }
      .id(selectedFamily?.id)
      .sheet(item: availableInvitation) { invitation in
        if let scope = ExpenseSharingTrial.InvitationScope(
          zoneName: invitation.metadata.share.recordID.zoneID.zoneName)
        {
          ExpenseTrialInvitationView(trial: scope.trial, invitation: invitation, store: store) {
            expenseTrial = scope
          }
        } else {
          FamilyInvitationView(store: store, invitation: invitation, onFamilySelected: startMemberSetup)
        }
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
          lastConfirmedFamilyIdentity = Data()
          exitRequest = nil
          memberSetup = nil
          store.invalidateAccount()
          if lastConfirmedFamily.isEmpty {
            expenseTrial = nil
          } else {
            requestSessionCheck()
          }
          await store.registerBackgroundUpdates()
        }
      }
      .onReceive(NotificationCenter.default.publisher(for: .NSUbiquityIdentityDidChange)) { _ in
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
        store.accountLedgerKey == nil || store.accountLedgerKey == account,
        matchesSavedICloudIdentity(),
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

    private func matchesSavedICloudIdentity() -> Bool {
      guard !lastConfirmedFamilyIdentity.isEmpty,
        let token = FileManager.default.ubiquityIdentityToken as? NSObject,
        let saved = try? NSKeyedUnarchiver.unarchivedObject(
          ofClasses: [token.classForCoder], from: lastConfirmedFamilyIdentity)
      else { return false }
      return token.isEqual(saved)
    }

    private var sessionCheckStatus: some View {
      VStack(spacing: 14) {
        if sessionCheckRunning {
          ProgressView("Comprobando tu acceso a iCloud")
        } else {
          Text("Conéctate a internet para preparar el acceso sin conexión en este iPhone.")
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
      return LocalMovementWorkspaceView(
        role: role, onExit: requestExit,
        profile: { settings in
          AnyView(
            ProfileExampleView(
              role: role,
              familyManagement: {
                AnyView(FamilyProfileView(store: store, membership: family, onExit: requestExit))
              },
              sessionSettings: settings, onExit: requestExit))
        },
        familyStore: ledger,
        family: family, store: store, accountKey: account,
        canAccess: {
          !protectsSession && !store.isBusy && !store.ledgerAccessNeedsCheck
            && store.accountLedgerKey == account
            && selectedFamily == family && store.memberships.contains(family)
        },
        canDisplay: {
          canUseSession && selectedFamily == family && selectedAccount == account
        },
        isSelected: {
          !protectsSession && store.accountLedgerKey == account && selectedFamily == family
        })
        .environment(
          \.profilePhotoStorageKey, account.map {
            FamilyOnboardingProfile.photoKey(account: $0, family: family)
          })
    }

    private func requestExit() {
      guard !protectsSession else { return }
      if let selectedFamily, !selectedFamily.isOwner {
        exitRequest = selectedFamily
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
      sessionNeedsCheck = false
      sessionCheckRunning = false
      selectedFamily = nil
      selectedAccount = nil
      selectedLedger = nil
      expenseTrial = nil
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
        case .pending:
          sessionCheckRunning = false
          guard scenePhase == .active else { return }
          try? await Task.sleep(for: .seconds(8))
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
      lastConfirmedFamily = FamilySessionSelection(
        familyID: family.familyID, isOwner: family.isOwner, accountKey: accountKey).storedValue
      lastConfirmedFamilyZone = (try? JSONEncoder().encode(SavedZone(
        name: family.id.zoneName, owner: family.id.ownerName, givenName: family.ownerGivenName,
        familyName: family.familyName, ownerNickname: family.ownerNickname))) ?? Data()
      if let token = FileManager.default.ubiquityIdentityToken {
        lastConfirmedFamilyIdentity = (try? NSKeyedArchiver.archivedData(
          withRootObject: token, requiringSecureCoding: true)) ?? Data()
      } else {
        lastConfirmedFamilyIdentity = Data()
      }
    }
  }

  private func familyAccessLabel(for family: FamilySharingStore.Membership) -> some View {
    let reference = String(family.familyID.uuidString.prefix(8))
    let name = family.familyName ?? family.ownerDisplayName?.trimmingCharacters(in: .whitespacesAndNewlines)
    return Label {
      VStack(alignment: .leading, spacing: 3) {
        Text(family.isOwner ? "Mi familia · Administrador" : "Familia invitada · Miembro")
        Text(name.flatMap { $0.isEmpty ? nil : $0 }.map { "\($0) · \(reference)" } ?? reference)
          .font(.caption)
          .foregroundStyle(.secondary)
      }
    } icon: {
      Image(systemName: family.isOwner ? "person.badge.key" : "person.2")
    }
  }

  struct FamilyAccessView: View {
    enum Mode {
      case administrator
      case invitation
      case recovery

      var title: String {
        switch self {
        case .administrator: return "Comenzar"
        case .invitation: return "Tengo una invitación"
        case .recovery: return "Recuperar acceso"
        }
      }

      func includes(_ family: FamilySharingStore.Membership) -> Bool {
        switch self {
        case .administrator: return family.isOwner
        case .invitation: return !family.isOwner
        case .recovery: return true
        }
      }
    }

    let store: FamilySharingStore
    let mode: Mode
    let onFamilySelected: (FamilySharingStore.Membership) -> Void
    @State private var checkedAccess = false

    private var eligibleFamilies: [FamilySharingStore.Membership] {
      store.memberships.filter(mode.includes)
    }

    private var createFamilyTitle: String {
      store.ownFamilyIsArchived ? "Crear otra familia" : "Crear familia"
    }

    var body: some View {
      Form {
        Section {
          switch mode {
          case .administrator:
            if store.ownFamilyIsArchived {
              Text("Tu familia anterior está archivada. Puedes crear otra con esta cuenta.")
            } else if eligibleFamilies.isEmpty {
              Text(
                "Crea una familia en iCloud. Podrás invitar a alguien desde tu iPhone.")
            }
            if eligibleFamilies.isEmpty {
              NavigationLink(createFamilyTitle) {
                FamilyOnboardingView(isOwner: true, finish: createFamily)
              }
              .task {
                if store.accountLedgerKey == nil { await store.refresh() }
              }
            }
          case .invitation:
            Text("Abre el enlace privado que te enviaron en Mensajes o Mail en este iPhone.")
            Text("Si ya aceptaste la invitación, puedes volver a comprobar tu acceso aquí.")
              .foregroundStyle(.secondary)
          case .recovery:
            Text(
              "Usa la misma cuenta de iCloud con la que creaste tu familia o aceptaste la invitación."
            )
          }
          Button("Comprobar mi acceso") {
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
                onFamilySelected(family)
              }
            }
          }
        }
        .disabled(store.isBusy)

        if mode == .invitation, eligibleFamilies.count == 1, let family = eligibleFamilies.first {
          NavigationLink("Acceso a gastos") {
            ExpenseSharingTrialView(store: store, family: family)
          }
        }

        Section("Estado de iCloud") {
          if store.isBusy {
            ProgressView("Esperando a iCloud")
          } else if mode == .recovery && !checkedAccess {
            Text("Comprueba tu cuenta de iCloud para ver las familias disponibles.")
          } else if mode == .invitation && eligibleFamilies.isEmpty && !store.memberships.isEmpty {
            Text("Esta cuenta todavía no tiene una familia invitada.")
          } else {
            Text(store.status)
          }
        }

        if !store.isBusy && !eligibleFamilies.isEmpty && (mode != .recovery || checkedAccess) {
          Section(mode == .recovery ? "Elige tu familia" : "Familias") {
            ForEach(eligibleFamilies) { membership in
              Button {
                onFamilySelected(membership)
              } label: {
                familyAccessLabel(for: membership)
              }
            }
          }
        }
      }
      .navigationTitle(mode.title)
      .navigationBarTitleDisplayMode(.inline)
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
      try profile.saveAvatar(at: key)
      onFamilySelected(family)
    }
  }

  private struct FamilyProfileView: View {
    let store: FamilySharingStore
    let membership: FamilySharingStore.Membership
    let onExit: () -> Void
    @State private var pendingCancellation: FamilySharingStore.PendingInvitation?
    @State private var confirmingCancellation = false
    @State private var showingInvitationForm = false
    @State private var confirmingClose = false
    @State private var showingClosed = false

    private var isConfirmed: Bool {
      !store.isBusy && store.memberships.contains(membership)
    }

    private var isClosing: Bool {
      membership.isOwner && store.closingFamilyID == membership.familyID
    }

    var body: some View {
      Form {
        Section("Mi acceso") {
          if isConfirmed {
            LabeledContent("Rol", value: membership.isOwner ? "Administrador" : "Miembro")
            LabeledContent("Familia", value: membership.familyName ?? "Familia")
            if !membership.isOwner {
              Label("Solo lectura", systemImage: "eye")
            }
          } else {
            Text(store.isBusy ? "Comprobando acceso…" : "Acceso sin confirmar.")
          }
        }
        memberManagement
        if isConfirmed && !isClosing {
          Section("Verificación de permisos") {
            NavigationLink("Acceso a gastos") {
              ExpenseSharingTrialView(store: store, family: membership)
            }
          }
        }
        if membership.isOwner && (isConfirmed || (isClosing && !store.isBusy)) {
          Section("Administrar familia") {
            if isClosing {
              Button("Completar cierre", role: .destructive) {
                Task { showingClosed = await store.closeFamily(membership) }
              }
            } else {
              Button("Cerrar familia", role: .destructive) {
                confirmingClose = true
              }
            }
          }
        }
        Section("Estado de iCloud") {
          if store.isBusy {
            ProgressView("Esperando a iCloud")
          } else {
            Text(store.status)
          }
          Button("Volver a comprobar") {
            Task { await store.refresh() }
          }
          .disabled(store.isBusy)
        }
        Section {
          Button("Volver a la bienvenida", action: onExit)
        }
      }
      .navigationTitle(membership.isOwner ? "Mi familia" : "Familia invitada")
      .navigationBarTitleDisplayMode(.inline)
      .sheet(isPresented: $showingInvitationForm) {
        FamilyInvitationEmailView(store: store, membership: membership) {
          showingInvitationForm = false
        }
      }
      .alert("¿Cerrar tu familia?", isPresented: $confirmingClose) {
        Button("Volver", role: .cancel) {}
        Button("Cerrar familia", role: .destructive) {
          Task { showingClosed = await store.closeFamily(membership) }
        }
      } message: {
        Text(
          "Se archivará tu familia propia y se retirará el acceso a la familia y a sus alcancías. "
            + "Podrás seguir entrando a las familias que te hayan invitado."
        )
      }
      .alert("Familia cerrada", isPresented: $showingClosed) {
        Button("Entendido", action: onExit)
      }
      .alert(
        "¿Cancelar esta invitación?", isPresented: $confirmingCancellation,
        presenting: pendingCancellation
      ) { invitation in
        Button("Volver", role: .cancel) {}
        Button("Cancelar invitación", role: .destructive) {
          Task { await store.cancelPendingInvitation(invitation, in: membership) }
        }
      } message: { invitation in
        if let recipient = invitation.recipient {
          Text("iCloud retirará la invitación pendiente de \(recipient).")
        } else {
          Text("iCloud retirará la invitación pendiente.")
        }
      }

    }

    @ViewBuilder
    private var memberManagement: some View {
      if isConfirmed && membership.isOwner && !isClosing {
        Section {
          NavigationLink {
            FamilyMemberCodesView(store: store, family: membership)
          } label: {
            Label("Miembros y códigos", systemImage: "lock")
          }
        }
        Section("Invitaciones") {
          Button("Invitar a una persona") { showingInvitationForm = true }
          if let summary = store.invitationSummary {
            invitationStatus(summary)
          }
          Text("Invita con su correo de iCloud. El acceso es privado y de solo lectura.")
            .foregroundStyle(.secondary)
        }
      }
    }

    @ViewBuilder
    private func invitationStatus(_ summary: FamilySharingStore.InvitationSummary) -> some View {
      switch summary {
      case .empty:
        Text("No hay participantes en la invitación.").foregroundStyle(.secondary)
      case .participants(let pending, let accepted, let removed, let unknown):
        LabeledContent("Pendientes", value: pending.count.formatted())
        ForEach(pending) { invitation in
          VStack(alignment: .leading, spacing: 6) {
            Text(invitation.title)
            if invitation.recipient == nil {
              Text("iCloud todavía no informa quién recibirá esta invitación.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            if invitation.recipient != nil || pending.count == 1 || invitation.isOneTimeLink {
              Button("Cancelar invitación", role: .destructive) {
                pendingCancellation = invitation
                confirmingCancellation = true
              }
              .accessibilityHint(invitation.title)
            }
          }
        }
        LabeledContent("Aceptadas", value: accepted.formatted())
        if removed > 0 {
          LabeledContent("Retiradas", value: removed.formatted())
        }
        if unknown > 0 {
          LabeledContent("Estado sin confirmar", value: unknown.formatted())
        }
      case .unavailable:
        Text("No pudimos consultar las invitaciones.").foregroundStyle(.secondary)
      }
    }


  }

  struct FamilyInvitationView: View {
    let store: FamilySharingStore
    let invitation: FamilySharingStore.Invitation
    let onFamilySelected: (FamilySharingStore.Membership) -> Void

    var body: some View {
      NavigationStack {
        Form {
          Section {
            Text("Únete a esta familia para usar los accesos que te habilitaron.")
            Button("Unirme a la familia") {
              Task {
                await store.accept(invitation)
                if let family = store.confirmedMembership(for: invitation) {
                  store.invitation = nil
                  onFamilySelected(family)
                }
              }
            }
            .disabled(store.isBusy)
            if store.isBusy {
              ProgressView("Esperando a iCloud")
            } else {
              Text(store.status)
            }
          }
        }
        .navigationTitle("Invitación privada")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .cancellationAction) {
            Button("Cerrar") { store.invitation = nil }
              .disabled(store.isBusy)
          }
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
