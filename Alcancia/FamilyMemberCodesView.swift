#if DEBUG || FAMILY_ICLOUD
  import SwiftUI

  struct FamilyMemberCodesView: View {
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canEdit: () -> Bool
    let isActive: () -> Bool
    @State private var members: [FamilySharingStore.ConfirmedMember] = []
    @State private var isLoading = true
    @State private var loadFailed = false

    var body: some View {
      DreamPage(
        title: Text("Miembros y alcancías"), subtitle: Text("Tu familia"),
        banner: DreamBanner(
          title: Text("Tu equipo de ahorro"), detail: Text("Toca a alguien para ver sus permisos."),
          art: .characters([.asset("AnimalMiembroChico1"), .asset("AnimalMiembroChica3")]))
      ) {
        VStack(alignment: .leading, spacing: 4) {
          DreamFieldLabel(title: "Miembros")
          if isLoading {
            ProgressView("Buscando miembros…").frame(maxWidth: .infinity, minHeight: 48)
          } else if loadFailed {
            Button {
              Task { await load() }
            } label: {
              DreamButtonLabel(
                "Volver a buscar miembros", systemImage: "arrow.clockwise", tone: .soft)
            }
            .buttonStyle(DreamPressStyle())
          } else if members.isEmpty {
            Text("Todavía no hay miembros confirmados.").dreamFont(15.5)
          } else {
            ForEach(members) { member in
              NavigationLink {
                let key = FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)
                FamilyMemberCodeView(
                  store: store, family: family, member: member, catalog: catalog,
                  state: state, canEdit: canEdit, onRemoved: { Task { await load() } }
                ) {
                  if let bank = state.snapshot.banks.first(where: { $0.personalOwner == key }) {
                    NavigationLink {
                      FamilyBankNameEditor(
                        bank: bank, catalog: catalog, state: state, canEdit: canEdit, isActive: isActive)
                    } label: {
                      HStack(spacing: 8) {
                        Text("Nombre de la alcancía").foregroundStyle(Palette.muted)
                        Spacer(minLength: 8)
                        Text(verbatim: bank.displayName).lineLimit(1)
                        Image(systemName: "pencil").accessibilityHidden(true)
                      }
                      .foregroundStyle(Palette.ink)
                      .dreamField()
                    }
                    .buttonStyle(DreamPressStyle())
                  } else {
                    DreamCaption("La alcancía aparecerá cuando iCloud confirme el acceso.")
                  }
                }
              } label: {
                DreamRow(title: Text(verbatim: member.name)) {
                  DreamAvatar(avatar: avatar(of: member), size: 50)
                } trailing: {
                  DreamChevron()
                }
              }
              .buttonStyle(DreamPressStyle())
            }
          }
        }
        .dreamCard(padding: 14)
        DreamCaption("El PIN de cada miembro protege el cierre de su sesión.")
      } secondary: {
        let otherBanks = state.snapshot.banks.filter {
          $0.personalOwner == nil || $0.id == state.snapshot.ownerBankID
        }
        if !otherBanks.isEmpty {
          VStack(alignment: .leading, spacing: 4) {
            DreamFieldLabel(title: "Mis alcancías y compartidas")
            ForEach(otherBanks) { bank in
              NavigationLink {
                FamilyBankNameEditor(
                  bank: bank, catalog: catalog, state: state, canEdit: canEdit, isActive: isActive)
              } label: {
                DreamRow(
                  title: Text(verbatim: bank.displayName),
                  detail: Text(bank.personalOwner == nil ? "Compartida" : "Personal")
                ) {
                  DreamAvatar(avatar: state.avatar(for: bank, isOwner: true), size: 50)
                } trailing: {
                  DreamChevron()
                }
              }
              .buttonStyle(DreamPressStyle())
            }
          }
          .dreamCard(padding: 14)
        }
      }
      .navigationTitle("Miembros y alcancías")
      .task { await load() }
    }

    private func avatar(of member: FamilySharingStore.ConfirmedMember) -> BankAvatar {
      let key = FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)
      guard let bank = state.snapshot.banks.first(where: { $0.personalOwner == key }) else {
        return .unknown
      }
      return state.avatar(for: bank, isOwner: true)
    }

    private func load() async {
      isLoading = true
      defer { isLoading = false }
      do {
        members = try await store.confirmedMembers(in: family)
        loadFailed = false
      } catch {
        loadFailed = true
      }
    }
  }

  private struct FamilyMemberCodeView<BankName: View>: View {
    @Environment(\.dismiss) private var dismiss
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    let member: FamilySharingStore.ConfirmedMember
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canEdit: () -> Bool
    let onRemoved: () -> Void
    @ViewBuilder let bankName: () -> BankName

    @State private var enabled: Bool?
    @State private var isWorking = true
    @State private var pin = ""
    @State private var confirmation = ""
    @State private var showingRemoval = false
    @State private var removingMember = false
    @State private var showingDisable = false
    @State private var status: String?
    @State private var cotitular: Bool?

    var body: some View {
      DreamPage(
        title: Text(verbatim: member.name), subtitle: Text("Permisos y protección"),
        banner: DreamBanner(
          title: Text(verbatim: member.name), detail: Text("Sus permisos y su PIN."),
          art: .characters([.asset("AnimalMiembroChico1")]), tabletOnly: true)
      ) {
        VStack(alignment: .leading, spacing: 8) { bankName() }.dreamCard()
        if let cotitular {
          VStack(alignment: .leading, spacing: 4) {
            DreamToggleRow(title: Text("Cotitular"), isOn: Binding(get: { cotitular }, set: { value in
              Task { await updateCotitular(value) }
            })) { DreamTile(systemImage: "star.fill", color: .sun) }
            DreamCaption("Puede poner dinero en su alcancía y registrar depósitos y gastos en las compartidas a las que tiene acceso.")
          }
          .dreamCard(padding: 14)
        }
        if isWorking {
          DreamStatusCard(title: Text("Comprobando con iCloud…"), working: true)
        }
        if let status {
          DreamStatusCard(
            title: Text(verbatim: AppLanguage.text(status)), systemImage: "info", color: .sun)
        }
      } secondary: {
        if let enabled {
          VStack(spacing: 10) {
            DreamRow(title: Text("PIN para cerrar sesión")) {
              DreamTile(systemImage: "lock.fill", color: .lilac)
            } trailing: {
              DreamTag(
                title: enabled ? "Activada" : "Desactivada",
                systemImage: enabled ? "checkmark.circle.fill" : nil, background: Palette.mint,
                color: Color(light: 0x0A5C35, dark: 0x86E8B4))
            }
            SecureField("PIN de 4 dígitos", text: $pin)
              .formKeyboard(.numberPad, initialFocus: !isWorking)
              .dreamField()
            SecureField("Repite el PIN", text: $confirmation)
              .formKeyboard(.numberPad)
              .dreamField()
            if !confirmation.isEmpty && confirmation != pin {
              DreamCaption("Los códigos deben coincidir.")
            }
            Button {
              Task { await save(pin) }
            } label: {
              DreamButtonLabel(enabled ? "Cambiar PIN" : "Activar PIN")
            }
            .buttonStyle(DreamPressStyle())
            .disabled(!MemberExitPIN.isValid(pin) || pin != confirmation)
            if enabled {
              Button("Desactivar PIN", role: .destructive) { showingDisable = true }
                .dreamFont(16, .bold)
                .foregroundStyle(Palette.red)
                .frame(minHeight: 44)
            }
            DreamCaption("Cuando el miembro intente cerrar sesión, tendrá que ingresar este código.")
          }
          .dreamCard(padding: 14)
          removeMemberButton
        } else if !isWorking {
          Button {
            Task { await load() }
          } label: {
            DreamButtonLabel("Volver a comprobar", systemImage: "arrow.clockwise", tone: .soft)
          }
          .buttonStyle(DreamPressStyle())
          removeMemberButton
        }
      }
      .disabled(isWorking)
      .navigationTitle(member.name)
      .task { await load() }
      .overlay { if removingMember { FamilyActionProgress("Retirando miembro…") } }
      .confirmationDialog("¿Retirar a este miembro?", isPresented: $showingRemoval) {
        Button("Retirar miembro", role: .destructive) { Task { await removeMember() } }
      } message: {
        Text("Se eliminará la alcancía personal de \(member.name) y perderá acceso a la familia.")
      }
      .alert("¿Desactivar el PIN?", isPresented: $showingDisable) {
        Button("Cancelar", role: .cancel) {}
        Button("Desactivar", role: .destructive) {
          Task { await save(nil) }
        }
      } message: {
        Text("El miembro podrá cerrar su sesión sin el código.")
      }
    }

    private var removeMemberButton: some View {
      Button(role: .destructive) { showingRemoval = true } label: {
        DreamButtonLabel("Retirar a \(member.name)", systemImage: "trash", tone: .destructive)
      }
      .buttonStyle(DreamPressStyle())
        .disabled(!canEdit() || state.pending.contains {
          $0.bankID == FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)
        })
    }

    private func load() async {
      isWorking = true
      status = nil
      defer { isWorking = false }
      do {
        cotitular = try await store.contributionGrant(for: member.id, in: family) != nil
      } catch {
        status = "No pudimos consultar el permiso de cotitular."
      }
      do {
        enabled = try await store.isExitPINEnabled(for: member, in: family)
      } catch {
        status = "No pudimos consultar la protección. Vuelve a intentar."
      }
    }

    private func removeMember() async {
      guard !isWorking, canEdit() else { return }
      isWorking = true
      removingMember = true
      defer {
        isWorking = false
        removingMember = false
      }
      do {
        try await state.remove(member, from: catalog, isActive: canEdit)
        onRemoved()
        dismiss()
      } catch {
        status = error.localizedDescription
      }
    }

    private func updateCotitular(_ enabled: Bool) async {
      guard !isWorking else { return }
      isWorking = true
      defer { isWorking = false }
      do {
        try await store.setCotitular(enabled, for: member, in: family)
        cotitular = enabled
        status = nil
      } catch {
        status = "No pudimos guardar el permiso de cotitular."
      }
    }

    private func save(_ pin: String?) async {
      guard !isWorking else { return }
      isWorking = true
      status = nil
      defer { isWorking = false }
      do {
        try await store.updateExitPIN(pin, for: member, in: family)
        self.pin = ""
        confirmation = ""
        dismiss()
      } catch {
        status = "No pudimos guardar el cambio en iCloud. Vuelve a intentar."
      }
    }
  }
#endif
