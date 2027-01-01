// Modo sencillo del administrador: pantalla anterior al diseño infantil.
#if DEBUG || FAMILY_ICLOUD
import PhotosUI
import SwiftUI

  struct ClassicFamilyProfileFields: View {
    @Environment(\.dismiss) private var dismiss
    let key: String
    let isOwner: Bool
    let onGreetingSaved: (String) -> Void
    @State private var greeting: String
    @State private var gender: FamilyOnboardingProfile.Gender?
    @State private var birthDate: Date?
    @State private var birthEdited = false
    @State private var error: String?

    init(
      key: String, isOwner: Bool, greeting: String,
      onGreetingSaved: @escaping (String) -> Void
    ) {
      self.key = key
      self.isOwner = isOwner
      self.onGreetingSaved = onGreetingSaved
      _greeting = State(initialValue: greeting)
      _birthDate = State(initialValue: FamilyOnboardingProfile.load(at: key)?.birthDate)
    }

    var body: some View {
      if isOwner {
        TextField("Nombre para el saludo", text: $greeting)
          .textContentType(.givenName)
          .formKeyboard(capitalization: .words)
          .onChange(of: greeting) { _, value in greeting = String(value.prefix(40)) }
      }
      Picker("Género", selection: Binding(
        get: { gender ?? FamilyOnboardingProfile.load(at: key)?.gender ?? .unspecified },
        set: { gender = $0 }
      )) {
        ForEach([FamilyOnboardingProfile.Gender.masculine, .feminine], id: \.self) {
          Text($0.title(isOwner: isOwner)).tag($0)
        }
      }
      .pickerStyle(.segmented)
      ClassicBirthYearField(date: Binding(
          get: { birthDate },
          set: {
            birthDate = $0
            birthEdited = true
          }))
        .onChange(of: FamilyOnboardingProfile.load(at: key)?.birthDate) { _, restored in
          if !birthEdited { birthDate = restored }
        }
      Button("Aplicar cambios", systemImage: "checkmark.circle.fill", action: save)
        .buttonStyle(ClassicPrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
      if let error { Text(verbatim: AppLanguage.text(error)).foregroundStyle(.secondary) }
    }

    private func save() {
      do {
        try FamilyPreferenceSync.shared.saveProfile(
          at: key, gender: gender, birthDate: birthEdited ? birthDate : nil)
        if isOwner { try FamilyPreferenceSync.shared.saveGreeting(greeting.trimmingCharacters(in: .whitespacesAndNewlines), at: key) }
        error = nil
        if isOwner { onGreetingSaved(greeting.trimmingCharacters(in: .whitespacesAndNewlines)) }
        dismiss()
      } catch {
        self.error = "No se pudieron guardar los datos de tu perfil."
      }
    }
  }

  struct ClassicBirthYearField: View {
    @Binding var date: Date?
    @State private var showingPicker = false
    @State private var selectedYear = Calendar.current.component(.year, from: .now)

    private var calendar: Calendar {
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = TimeZone(secondsFromGMT: 0)!
      return calendar
    }

    static var currentYearDate: Date {
      var calendar = Calendar(identifier: .gregorian)
      calendar.timeZone = TimeZone(secondsFromGMT: 0)!
      let year = Calendar.current.component(.year, from: .now)
      return calendar.date(from: DateComponents(year: year, month: 1, day: 1, hour: 12))!
    }

    var body: some View {
      LabeledContent("Año de nacimiento") {
        Button(String(calendar.component(.year, from: date ?? Self.currentYearDate))) {
          FormKeyboard.dismiss()
          selectedYear = date.map { calendar.component(.year, from: $0) }
            ?? Calendar.current.component(.year, from: .now)
          showingPicker.toggle()
        }
      }
      if showingPicker {
        Picker("Año de nacimiento", selection: Binding(
          get: { selectedYear },
          set: { year in
            selectedYear = year
            date = calendar.date(from: DateComponents(year: year, month: 1, day: 1, hour: 12))
          }
        )) {
          ForEach(
            (1900...Calendar.current.component(.year, from: .now)).reversed(), id: \.self
          ) { year in
            Text(String(year)).tag(year)
          }
        }
        .pickerStyle(.wheel)
        .labelsHidden()
        Button("Listo") {
          date = calendar.date(from: DateComponents(year: selectedYear, month: 1, day: 1, hour: 12))
          showingPicker = false
        }
      }
    }
  }

  private struct ClassicFamilyAvatarSelectionView: View {
    let avatars: [String]
    let isOwner: Bool
    let finish: (String, Data?) async throws -> Void
    @State private var selected: String?
    @State private var selectedPhoto: Data?
    @State private var photoItem: PhotosPickerItem?
    @State private var saving = false
    @State private var loadingPhoto = false
    @State private var error: String?

    var body: some View {
      Form {
        Section("Elige un avatar") {
          LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            ForEach(Array(avatars.enumerated()), id: \.offset) { index, avatar in
              Button {
                photoItem = nil
                selected = avatar
                selectedPhoto = nil
              } label: {
                Image(avatar).resizable().scaledToFit()
                  .frame(width: 80, height: 80).clipShape(Circle()).accessibilityHidden(true)
                .frame(maxWidth: .infinity, minHeight: 84)
                .background(selected == avatar ? ClassicPalette.mint : ClassicPalette.background,
                            in: RoundedRectangle(cornerRadius: 16))
              }
              .buttonStyle(.plain)
              .accessibilityLabel(Text("Avatar \(index + 1)"))
              .accessibilityAddTraits(selected == avatar ? .isSelected : [])
            }
          }
          .padding(.vertical, 8)
          PhotosPicker(selection: $photoItem, matching: .images) {
            Label("Elegir una foto de la fototeca", systemImage: "photo")
          }
          if let selectedPhoto, let image = UIImage(data: selectedPhoto) {
            Image(uiImage: image).resizable().scaledToFill()
              .frame(width: 80, height: 80).clipShape(Circle())
            Text("Foto seleccionada")
          }
        }
        Button {
          guard !saving, selected != nil || selectedPhoto != nil else { return }
          saving = true
          Task {
            defer { saving = false }
            do {
              try await finish(selected ?? "", selectedPhoto)
            } catch {
              self.error = error.localizedDescription
            }
          }
        } label: {
          Label(saving ? "Preparando…" : "¡A ahorrar en familia!", systemImage: "star.fill")
        }
        .buttonStyle(ClassicPrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled((selected == nil && selectedPhoto == nil) || saving || loadingPhoto)
      }
      .overlay {
        if saving {
          FamilyActionProgress(isOwner ? "Creando tu familia…" : "Preparando tu acceso…")
        }
      }
      .navigationBarBackButtonHidden(saving)
      .task(id: photoItem) {
        guard let photoItem else { return }
        loadingPhoto = true
        defer { loadingPhoto = false }
        do {
          guard let data = try await photoItem.loadTransferable(type: Data.self),
            let thumbnail = ProfileImageThumbnail.make(from: data)
          else { error = "Puedes elegir otra imagen."; return }
          try Task.checkCancellation()
          selectedPhoto = thumbnail
          selected = nil
        } catch is CancellationError {
        } catch { self.error = error.localizedDescription }
      }
      .scrollContentBackground(.hidden)
      .background(ClassicPalette.background.ignoresSafeArea())
      .classicTint()
      .disabled(saving)
      .navigationTitle("Tu avatar")
      .navigationBarTitleDisplayMode(.inline)
      .alert("No pudimos guardar tu perfil", isPresented: Binding(
        get: { error != nil }, set: { if !$0 { error = nil } })
      ) {
        Button("Entendido", role: .cancel) {}
      } message: {
        Text(error ?? "")
      }
    }
  }
#endif
