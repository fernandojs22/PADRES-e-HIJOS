// Modo sencillo del administrador: pantalla anterior al diseño infantil.
#if DEBUG || FAMILY_ICLOUD
import SwiftUI

  struct ClassicFamilyBankNamesView: View {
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
      ClassicFamilyBankNameEditor(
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
      .background(ClassicPalette.background.ignoresSafeArea())
      .classicTint()
      .navigationTitle(catalog.family.isOwner ? "Nombres de alcancías" : "Mi alcancía")
      .navigationBarTitleDisplayMode(.inline)
    }
  }

  struct ClassicFamilyBankNameEditor: View {
    @Environment(\.dismiss) private var dismiss
    let bank: FamilyBank
    let catalog: FamilyBankCatalog
    let state: FamilyBankCatalogState
    let canEdit: () -> Bool
    let isActive: () -> Bool
    @State private var name: String
    @State private var requestID = UUID()
    @State private var saving = false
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
            .formKeyboard(capitalization: .words, initialFocus: canEdit())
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
          .buttonStyle(ClassicPrimaryActionButtonStyle())
          .listRowBackground(Color.clear)
          .disabled(
            saving || !canEdit()
              || FamilyBank.validatedName(name) == nil || name == bank.displayName)
          if let issue { Text(verbatim: AppLanguage.text(issue)).font(.footnote).foregroundStyle(.secondary) }
        }
      }
      .scrollContentBackground(.hidden)
      .background(ClassicPalette.background.ignoresSafeArea())
      .classicTint()
      .navigationTitle("Cambiar nombre")
      .navigationBarTitleDisplayMode(.inline)

    }

    @MainActor
    private func save() async {
      saving = true
      issue = nil
      defer { saving = false }
      do {
        guard canEdit() else { throw FamilyBank.Failure.invalidAccess }
        try state.enqueue(.init(id: requestID, bankID: bank.id, action: .rename(name)),
                          isActive: canEdit)
        Task { await state.refresh(catalog, isActive: isActive) }
        dismiss()
      } catch {
        issue = error.localizedDescription
      }
    }
  }
#endif
