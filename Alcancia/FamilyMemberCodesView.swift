#if DEBUG
  import SwiftUI

  struct FamilyMemberCodesView: View {
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    @State private var members: [FamilySharingStore.ConfirmedMember] = []
    @State private var isLoading = true
    @State private var loadFailed = false

    var body: some View {
      Form {
        Section {
          if isLoading {
            ProgressView("Buscando miembros…")
          } else if loadFailed {
            Button("Volver a buscar miembros") {
              Task { await load() }
            }
          } else if members.isEmpty {
            Text("Todavía no hay miembros confirmados.")
          } else {
            ForEach(members) { member in
              NavigationLink(member.name) {
                FamilyMemberCodeView(store: store, family: family, member: member)
              }
            }
          }
        } footer: {
          Text("El PIN de cada miembro protege el cierre de su sesión.")
        }
      }
      .navigationTitle("Miembros y códigos")
      .task { await load() }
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

  private struct FamilyMemberCodeView: View {
    @Environment(\.dismiss) private var dismiss
    let store: FamilySharingStore
    let family: FamilySharingStore.Membership
    let member: FamilySharingStore.ConfirmedMember

    @State private var enabled: Bool?
    @State private var isWorking = true
    @State private var pin = ""
    @State private var confirmation = ""
    @State private var showingDisable = false
    @State private var status: String?
    @State private var cotitular: Bool?

    var body: some View {
      Form {
        if let cotitular {
          Section {
            Toggle("Cotitular", isOn: Binding(get: { cotitular }, set: { value in
              Task { await updateCotitular(value) }
            }))
          } footer: {
            Text("Puede poner dinero en su alcancía y registrar depósitos y gastos en las compartidas a las que tiene acceso.")
          }
        }
        Section {
          if let enabled {
            LabeledContent("Protección", value: enabled ? "Activada" : "Desactivada")
            SecureField("PIN de 4 dígitos", text: $pin)
              .keyboardType(.numberPad)
            SecureField("Repite el PIN", text: $confirmation)
              .keyboardType(.numberPad)
            if !confirmation.isEmpty && confirmation != pin {
              Text("Los códigos deben coincidir.")
                .foregroundStyle(.secondary)
            }
            Button(enabled ? "Cambiar PIN" : "Activar PIN") {
              Task { await save(pin) }
            }
            .buttonStyle(PrimaryActionButtonStyle())
            .listRowBackground(Color.clear)
            .disabled(!MemberExitPIN.isValid(pin) || pin != confirmation)
            if enabled {
              Button("Desactivar PIN", role: .destructive) { showingDisable = true }
            }
          } else if !isWorking {
            Button("Volver a comprobar") {
              Task { await load() }
            }
          }
        } footer: {
          Text("Cuando el miembro intente cerrar sesión, tendrá que ingresar este código.")
        }
        if isWorking {
          ProgressView("Comprobando con iCloud…")
        }
        if let status {
          Section { Text(status) }
        }
      }
      .disabled(isWorking)
      .navigationTitle(member.name)
      .task { await load() }
      .alert("¿Desactivar el PIN?", isPresented: $showingDisable) {
        Button("Cancelar", role: .cancel) {}
        Button("Desactivar", role: .destructive) {
          Task { await save(nil) }
        }
      } message: {
        Text("El miembro podrá cerrar su sesión sin el código.")
      }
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
