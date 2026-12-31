#if DEBUG || FAMILY_ICLOUD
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
      DreamPage(
        title: Text(catalog.family.isOwner ? "Nombres de alcancías" : "Mi alcancía"),
        subtitle: nil
      ) {
        VStack(alignment: .leading, spacing: 4) {
          if state.snapshot.banks.isEmpty {
            DreamCaption("La alcancía aparecerá cuando iCloud confirme el acceso.")
          }
          ForEach(state.snapshot.banks) { bank in
            NavigationLink {
              editor(for: bank)
            } label: {
              DreamRow(title: Text(verbatim: bank.displayName)) {
                DreamTile(
                  systemImage: bank.personalOwner == nil ? "person.2.fill" : "tag.fill",
                  color: bank.personalOwner == nil ? .lilac : .blue)
              } trailing: {
                DreamChevron()
              }
            }
            .buttonStyle(DreamPressStyle())
          }
        }
        .dreamCard(padding: 14)
      } secondary: {
        DreamCaption("El nombre de la alcancía se puede cambiar sin modificar el del integrante.")
      }
      .navigationTitle(catalog.family.isOwner ? "Nombres de alcancías" : "Mi alcancía")
    }
  }

  struct FamilyBankNameEditor: View {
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
      DreamPage(
        title: Text("Cambiar nombre"), subtitle: nil,
        banner: DreamBanner(
          title: Text(verbatim: bank.displayName), detail: Text("Cambiar nombre"), art: .pig,
          tabletOnly: true)
      ) {
        VStack(alignment: .leading, spacing: 8) {
          DreamFieldLabel(title: "Nombre de la alcancía")
          TextField("Nombre de la alcancía", text: $name)
            .formKeyboard(capitalization: .words, initialFocus: canEdit())
            .disabled(saving)
            .onChange(of: name) { _, _ in requestID = UUID() }
            .dreamField()
          DreamCaption(verbatim: AppLanguage.format(
            "Puedes usar hasta %lld caracteres.", FamilyBank.maximumNameLength))
        }
        .dreamCard()
      } secondary: {
        Button {
          Task { await save() }
        } label: {
          DreamButtonLabel(
            saving ? "Guardando…" : "Guardar nombre", systemImage: "checkmark.circle.fill",
            tone: .blue)
        }
        .buttonStyle(DreamPressStyle())
        .disabled(
          saving || !canEdit()
            || FamilyBank.validatedName(name) == nil || name == bank.displayName)
        if let issue { DreamCaption(verbatim: AppLanguage.text(issue)) }
      }
      .navigationTitle("Cambiar nombre")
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
