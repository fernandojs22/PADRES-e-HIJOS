#if DEBUG
  import SwiftUI

  struct FamilyBankNamesView: View {
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canEdit: () -> Bool
    let isActive: () -> Bool

    var body: some View {
      if !catalog.family.isOwner, let bank = state.snapshot.banks.first(where: {
        $0.personalOwner != nil
      }) {
        editor(for: bank)
      } else {
        bankList
      }
    }

    private func editor(for bank: FamilyBank) -> some View {
      FamilyBankNameEditor(
        bank: bank, catalog: catalog, state: state, canEdit: canEdit, isActive: isActive)
    }

    private var bankList: some View {
      Form {
        Section {
          if state.snapshot.banks.isEmpty {
            Text("La alcancía aparecerá cuando iCloud confirme el acceso.")
              .foregroundStyle(.secondary)
          }
          ForEach(state.snapshot.banks) { bank in
            NavigationLink {
              editor(for: bank)
            } label: {
              Label(bank.displayName, systemImage: bank.personalOwner == nil ? "person.2" : "tag")
            }
          }
        } footer: {
          Text("El nombre de la alcancía se puede cambiar sin modificar el del integrante.")
        }
      }
      .scrollContentBackground(.hidden)
      .background(Palette.background.ignoresSafeArea())
      .tint(Palette.ink)
      .navigationTitle(catalog.family.isOwner ? "Nombres de alcancías" : "Mi alcancía")
      .navigationBarTitleDisplayMode(.inline)
    }
  }

  private struct FamilyBankNameEditor: View {
    @Environment(\.dismiss) private var dismiss
    let bank: FamilyBank
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canEdit: () -> Bool
    let isActive: () -> Bool
    @State private var name: String
    @State private var requestID = UUID()
    @State private var saving = false
    @State private var sent = false
    @State private var issue: String?

    init(
      bank: FamilyBank, catalog: FamilyBankCatalog, state: FamilyBankCatalogState,
      canEdit: @escaping () -> Bool, isActive: @escaping () -> Bool
    ) {
      self.bank = bank
      self.catalog = catalog
      self.state = state
      self.canEdit = canEdit
      self.isActive = isActive
      _name = State(initialValue: bank.displayName)
    }

    var body: some View {
      Form {
        Section {
          TextField("Nombre de la alcancía", text: $name)
            .textInputAutocapitalization(.words)
            .disabled(saving)
            .onChange(of: name) { _, _ in requestID = UUID() }
        } footer: {
          Text("Puedes usar hasta \(FamilyBank.maximumNameLength) caracteres.")
        }
        Section {
          Button {
            Task { await save() }
          } label: {
            Label(saving ? "Guardando…" : "Guardar nombre", systemImage: "checkmark.circle.fill")
              .frame(maxWidth: .infinity)
          }
          .disabled(
            saving || !canEdit() || state.busy || state.showingCachedBanks
              || FamilyBank.validatedName(name) == nil || name == bank.displayName)
          if state.showingCachedBanks {
            Text("Espera a que iCloud compruebe el acceso para cambiar el nombre.")
              .font(.footnote).foregroundStyle(.secondary)
          }
          if let issue { Text(issue).font(.footnote).foregroundStyle(.secondary) }
        }
      }
      .scrollContentBackground(.hidden)
      .background(Palette.background.ignoresSafeArea())
      .tint(Palette.ink)
      .navigationTitle("Cambiar nombre")
      .navigationBarTitleDisplayMode(.inline)
      .alert("Solicitud enviada", isPresented: $sent) {
        Button("Entendido") { dismiss() }
      } message: {
        Text("Verás el nuevo nombre cuando la app del administrador confirme el cambio.")
      }
    }

    @MainActor
    private func save() async {
      saving = true
      issue = nil
      defer { saving = false }
      do {
        guard canEdit() else { throw FamilyBank.Failure.invalidAccess }
        let confirmed = try await state.rename(
          id: requestID, bankID: bank.id, name: name, catalog: catalog, isActive: isActive)
        if confirmed {
          dismiss()
        } else {
          sent = true
        }
      } catch {
        issue = error.localizedDescription
      }
    }
  }
#endif
