#if DEBUG
  import CloudKit
  import SwiftData
  import SwiftUI

  struct FamilySessionView: View {
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("lastConfirmedFamily") private var lastConfirmedFamily = ""
    @AppStorage("lastConfirmedFamilyIdentity") private var lastConfirmedFamilyIdentity = Data()
    @State private var store = FamilySharingStore.shared
    @State private var selectedFamily: FamilySharingStore.Membership?
    @State private var selectedAccount: String?
    @State private var selectedLedger: Result<ModelContainer, Error>?
    @State private var sessionNeedsCheck = true
    @State private var sessionCheckRunning = true
    @State private var sessionCheckID = UUID()
    @State private var expenseTrial: ExpenseSharingTrial.InvitationScope?
    @State private var exitRequest: FamilySharingStore.Membership?
    @State private var savedHome: (selection: FamilySessionSelection, banks: [FamilyBank])?

    private var selectedAccessNeedsCheck: Bool {
      guard let selectedFamily, !store.isBusy else { return false }
      return store.accountLedgerKey != selectedAccount
        || !store.memberships.contains(selectedFamily)
    }

    private var protectsSession: Bool { sessionNeedsCheck || selectedAccessNeedsCheck }

    private var availableInvitation: Binding<FamilySharingStore.Invitation?> {
      Binding {
        protectsSession || selectedFamily?.isOwner == false ? nil : store.invitation
      } set: { invitation in
        if selectedFamily?.isOwner != false { store.invitation = invitation }
      }
    }

    var body: some View {
      Group {
        if protectsSession, let savedHome {
          savedFamilyHome(banks: savedHome.banks, isOwner: savedHome.selection.isOwner)
        } else if let selectedFamily, let selectedLedger, expenseTrial == nil {
          confirmedHome(for: selectedFamily, ledger: selectedLedger)
            .opacity(protectsSession ? 0 : 1)
            .allowsHitTesting(!protectsSession)
            .accessibilityHidden(protectsSession)
            .overlay {
              if protectsSession { sessionCheckStatus }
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
                .toolbar {
                  ToolbarItem(placement: .bottomBar) {
                    NavigationLink("Ver demostración") { RoleSelectionView() }
                  }
                }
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
          FamilyInvitationView(store: store, invitation: invitation, onFamilySelected: open)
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
        restoreSavedHome()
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
          savedHome = nil
          lastConfirmedFamilyIdentity = Data()
          exitRequest = nil
          if lastConfirmedFamily.isEmpty {
            expenseTrial = nil
            store.invalidateAccount()
          } else {
            requestSessionCheck()
          }
          await store.registerBackgroundUpdates()
        }
      }
      .onReceive(NotificationCenter.default.publisher(for: .NSUbiquityIdentityDidChange)) { _ in
        restoreSavedHome()
        if savedHome == nil { requestSessionCheck() }
      }
      .onChange(of: selectedAccessNeedsCheck) { _, needsCheck in
        if needsCheck, !sessionNeedsCheck { requestSessionCheck() }
      }
      .onChange(of: scenePhase) { _, phase in
        guard phase == .active else { return }
        restoreSavedHome()
        Task { await store.registerBackgroundUpdates() }
        if sessionNeedsCheck {
          if !sessionCheckRunning { requestSessionCheck() }
        } else if selectedFamily != nil {
          Task { await store.refresh(includingLedger: true) }
        }
      }
    }

    private func restoreSavedHome() {
      savedHome = nil
      guard let selection = FamilySessionSelection(storedValue: lastConfirmedFamily),
        let accountKey = selection.accountKey,
        store.accountLedgerKey == nil || store.accountLedgerKey == accountKey,
        matchesSavedICloudIdentity()
      else { return }
      let cache = FamilyBankCache(
        accountKey: accountKey, familyID: selection.familyID, isOwner: selection.isOwner)
      guard let banks = cache.load(), !banks.isEmpty else { return }
      savedHome = (selection, banks)
    }

    private func matchesSavedICloudIdentity() -> Bool {
      guard !lastConfirmedFamilyIdentity.isEmpty,
        let token = FileManager.default.ubiquityIdentityToken as? NSObject,
        let saved = try? NSKeyedUnarchiver.unarchivedObject(
          ofClasses: [token.classForCoder], from: lastConfirmedFamilyIdentity)
      else { return false }
      return token.isEqual(saved)
    }

    private func savedFamilyHome(banks: [FamilyBank], isOwner: Bool) -> some View {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Text(isOwner ? "Tus alcancías" : "Mi alcancía")
            .font(.largeTitle.bold())
            .accessibilityAddTraits(.isHeader)
          Label("Últimos datos guardados", systemImage: "clock.arrow.circlepath")
            .font(.subheadline)
          Text("Podrás hacer cambios cuando iCloud confirme tu acceso.")
            .foregroundStyle(.secondary)
          ForEach(banks) { bank in
            if isOwner {
              FamilyBankVisualCard(bank: bank, photo: nil, isOwnerBank: false)
            } else {
              MemberBankBalanceCard(bank: bank)
              ForEach(Array(bank.movements.suffix(5).reversed())) { movement in
                MovementRow(
                  symbol: movement.amount > 0 ? "banknote" : "cart",
                  title: movement.concept, detail: bank.displayName,
                  amount: MovementWorkspace.amount(movement.amount, currency: bank.currency),
                  credit: movement.amount > 0)
              }
            }
          }
          Button("Comprobar ahora", action: requestSessionCheck)
        }
        .frame(maxWidth: 600, alignment: .leading)
        .padding(20)
      }
      .foregroundStyle(Palette.ink)
      .background(Palette.background.ignoresSafeArea())
    }

    private var sessionCheckStatus: some View {
      VStack(spacing: 14) {
        if sessionCheckRunning {
          ProgressView("Comprobando tu acceso a iCloud")
        } else {
          Text("Conéctate a internet para comprobar tu acceso. Aún no hay una copia disponible para esta sesión.")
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
        family: family, store: store,
        canAccess: {
          !protectsSession && !store.isBusy && !store.ledgerAccessNeedsCheck
            && store.accountLedgerKey == account
            && selectedFamily == family && store.memberships.contains(family)
        },
        canDisplay: {
          !protectsSession && store.accountLedgerKey == account && selectedFamily == family
            && store.memberships.contains(family)
        },
        isSelected: {
          !protectsSession && store.accountLedgerKey == account && selectedFamily == family
        })
        .environment(
          \.profilePhotoStorageKey, account.map {
            let role = family.isOwner ? "administrator" : "member"
            return "\(role).avatar.\($0).\(family.familyID)"
          })
    }

    private func requestExit() {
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
      savedHome = nil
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
            remember(family, accountKey: accountKey)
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

    private func open(_ family: FamilySharingStore.Membership) {
      guard selectedFamily == nil || selectedFamily?.isOwner == true || selectedFamily == family,
        !store.isBusy, store.memberships.contains(family),
        let accountKey = store.accountLedgerKey
      else { return }
      selectedLedger = LocalMovementLedger.familyContainer(
        accountKey: accountKey, familyID: family.familyID)
      remember(family, accountKey: accountKey)
      selectedAccount = accountKey
      selectedFamily = family
    }

    private func remember(_ family: FamilySharingStore.Membership, accountKey: String) {
      lastConfirmedFamily = FamilySessionSelection(
        familyID: family.familyID, isOwner: family.isOwner, accountKey: accountKey).storedValue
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
    let name = family.ownerDisplayName?.trimmingCharacters(in: .whitespacesAndNewlines)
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
    @State private var confirmingCreation = false
    @State private var checkedAccess = false

    private var eligibleFamilies: [FamilySharingStore.Membership] {
      store.memberships.filter(mode.includes)
    }

    private var createFamilyTitle: String {
      store.ownFamilyIsArchived ? "Crear otra familia de prueba" : "Crear familia de prueba"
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
                "Crea una familia de prueba en iCloud. Podrás invitar a alguien desde tu iPhone.")
            }
            if eligibleFamilies.isEmpty {
              Button(createFamilyTitle) {
                confirmingCreation = true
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
          NavigationLink("Prueba de gastos") {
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
          Section(mode == .recovery ? "Elige tu familia" : "Familias de prueba") {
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
      .alert("¿Crear una familia propia?", isPresented: $confirmingCreation) {
        Button("Volver", role: .cancel) {}
        Button(createFamilyTitle) {
          Task {
            await store.createFamily()
            if let family = eligibleFamilies.first {
              onFamilySelected(family)
            }
          }
        }
      } message: {
        Text("Tu familia nueva empieza vacía. Conservas tu acceso a las familias que te invitaron.")
      }
    }
  }

  private struct FamilyProfileView: View {
    let store: FamilySharingStore
    let membership: FamilySharingStore.Membership
    let onExit: () -> Void
    @State private var showingSharing = false
    @State private var shareFailed = false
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
            LabeledContent("Familia", value: "Familia de prueba")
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
            NavigationLink("Prueba de gastos") {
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
              Button("Cerrar familia de prueba", role: .destructive) {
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
      .alert("¿Cerrar tu familia de prueba?", isPresented: $confirmingClose) {
        Button("Volver", role: .cancel) {}
        Button("Cerrar familia", role: .destructive) {
          Task { showingClosed = await store.closeFamily(membership) }
        }
      } message: {
        Text(
          "Se archivará tu familia propia y se retirará el acceso a la familia y a la prueba. "
            + "Podrás seguir entrando a las familias que te hayan invitado."
        )
      }
      .alert("Familia de prueba cerrada", isPresented: $showingClosed) {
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
      .sheet(
        isPresented: $showingSharing,
        onDismiss: {
          Task { await store.finishSharing(failed: shareFailed) }
        },
        content: {
          if let share = store.share {
            CloudShareController(share: share, container: store.container) {
              shareFailed = true
              showingSharing = false
            }
          }
        }
      )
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
          Button("Ver o retirar invitaciones") { openSharing() }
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
            if invitation.isOneTimeLink {
              Button("Gestionar enlace en Apple") { openSharing() }
              Text("En el panel de Apple, elige «Eliminar enlaces compartidos no usados».")
                .font(.footnote)
                .foregroundStyle(.secondary)
            } else if invitation.recipient != nil || pending.count == 1 {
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

    private func openSharing() {
      Task {
        shareFailed = false
        await store.prepareShareManagement(for: membership)
        showingSharing = store.share != nil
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
            Text("Únete a esta familia de prueba para usar los accesos que te habilitaron.")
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
