#if DEBUG || FAMILY_ICLOUD
  import PhotosUI
  import SwiftUI

  struct FamilyOnboardingProfile: Codable {
    enum Gender: String, Codable, CaseIterable {
      case feminine
      case masculine
      case unspecified

      func title(isOwner: Bool) -> String {
        switch self {
        case .feminine: return AppLanguage.text(isOwner ? "Mujer" : "Chica")
        case .masculine: return AppLanguage.text(isOwner ? "Hombre" : "Chico")
        case .unspecified: return AppLanguage.text("Prefiero no decirlo")
        }
      }

      func avatars(isOwner: Bool) -> [String] {
        let prefix: String
        switch self {
        case .feminine: prefix = isOwner ? "AnimalAdminMujer" : "AnimalMiembroChica"
        case .masculine, .unspecified: prefix = isOwner ? "AnimalAdminHombre" : "AnimalMiembroChico"
        }
        return (1...6).map { "\(prefix)\($0)" }
      }
    }

    let nickname: String
    var gender: Gender
    var birthDate: Date?
    let avatar: String
    var pendingNickname: UUID? = nil
    var avatarPhoto: Data? = nil

    static func photoKey(account: String, family: FamilySharingStore.Membership) -> String {
      let role = family.isOwner ? "administrator" : "member"
      return "\(role).avatar.\(account).\(family.familyID)"
    }

    /// Recuerda qué avatar ilustrado se eligió, para marcarlo en Mi perfil.
    static func animalKey(for photoKey: String) -> String { photoKey + ".animal" }

    @MainActor
    static func load(at key: String) -> Self? {
      FamilyPreferenceSync.shared.profile(at: key, local: loadLocal(at: key))
    }

    static func loadLocal(at key: String) -> Self? {
      guard let data = try? Data(contentsOf: file(for: key)) else { return nil }
      return try? JSONDecoder().decode(Self.self, from: data)
    }

    func save(at key: String) throws {
      let url = Self.file(for: key)
      try FileManager.default.createDirectory(
        at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
      try JSONEncoder().encode(self).write(to: url, options: [.atomic, .completeFileProtection])
    }

    @MainActor
    func saveAvatar(at key: String) throws {
      let data: Data?
      if let avatarPhoto {
        data = avatarPhoto
      } else if let image = UIImage(named: avatar) {
        data = image.jpegData(compressionQuality: 0.85)
      } else if avatar.hasPrefix("Animal") {
        throw CocoaError(.fileReadNoSuchFile)
      } else {
        let artwork = Text(avatar)
          .font(.system(size: 100))
          .frame(width: 152, height: 152)
          .background(Color(light: 0xF2E8FC, dark: 0x2B2350))
        let renderer = ImageRenderer(content: artwork)
        renderer.scale = 2
        data = renderer.uiImage?.jpegData(compressionQuality: 0.85)
      }
      guard let data else { throw CocoaError(.fileWriteUnknown) }
      UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: key + ".updatedAt")
      UserDefaults.standard.set(data, forKey: key)
      UserDefaults.standard.set(
        avatarPhoto == nil ? avatar : "", forKey: Self.animalKey(for: key))
    }

    private static func file(for key: String) -> URL {
      URL.applicationSupportDirectory.appending(path: "Onboarding-\(key).json")
    }
  }

  struct FamilyProfileFields: View {
    @Environment(\.dismiss) private var dismiss
    let key: String
    let isOwner: Bool
    let gender: FamilyOnboardingProfile.Gender?
    let onGreetingSaved: (String) -> Void
    @State private var greeting: String
    @State private var birthDate: Date?
    @State private var birthEdited = false
    @State private var status: String?

    init(
      key: String, isOwner: Bool, greeting: String,
      gender: FamilyOnboardingProfile.Gender?, onGreetingSaved: @escaping (String) -> Void
    ) {
      self.key = key
      self.isOwner = isOwner
      self.gender = gender
      self.onGreetingSaved = onGreetingSaved
      _greeting = State(initialValue: greeting)
      _birthDate = State(initialValue: FamilyOnboardingProfile.load(at: key)?.birthDate)
    }

    var body: some View {
      VStack(spacing: 10) {
        if isOwner {
          HStack {
            Text("Nombre para el saludo").dreamFont(14.5, .semibold, relativeTo: .subheadline)
              .foregroundStyle(Palette.muted)
              .accessibilityHidden(true)
            TextField("Nombre", text: $greeting)
              .multilineTextAlignment(.trailing)
              .textContentType(.givenName)
              .formKeyboard(capitalization: .words)
              .accessibilityLabel("Nombre para el saludo")
              .onChange(of: greeting) { _, value in greeting = String(value.prefix(40)) }
          }
          .dreamField()
        }
        VStack(spacing: 8) { BirthYearField(date: Binding(
          get: { birthDate },
          set: {
            birthDate = $0
            birthEdited = true
          })) }
          .tint(Palette.ink)
          .dreamField()
        Button(action: save) {
          DreamButtonLabel("Aplicar cambios", systemImage: "checkmark.circle.fill")
        }
        .buttonStyle(DreamPressStyle())
        if let status {
          Text(verbatim: AppLanguage.text(status)).dreamFont(14.5, relativeTo: .footnote)
            .foregroundStyle(Palette.muted)
        }
      }
      .onChange(of: FamilyOnboardingProfile.load(at: key)?.birthDate) { _, restored in
        if !birthEdited { birthDate = restored }
      }
    }

    private func save() {
      do {
        try FamilyPreferenceSync.shared.saveProfile(
          at: key, gender: gender, birthDate: birthEdited ? birthDate : nil)
        if isOwner { try FamilyPreferenceSync.shared.saveGreeting(greeting.trimmingCharacters(in: .whitespacesAndNewlines), at: key) }
        status = "Cambios guardados."
        if isOwner { onGreetingSaved(greeting.trimmingCharacters(in: .whitespacesAndNewlines)) }
        dismiss()
      } catch {
        status = "No se pudieron guardar los datos de tu perfil."
      }
    }
  }

  struct FamilyOnboardingView: View {
    let isOwner: Bool
    /// Para volver cuando esta pantalla es la primera de su navegación.
    var cancel: (() -> Void)?
    let finish: (String?, FamilyOnboardingProfile) async throws -> Void
    @State private var familyName = ""
    @State private var nickname = ""
    @State private var gender = FamilyOnboardingProfile.Gender.masculine
    @State private var birthDate: Date? = BirthYearField.currentYearDate
    @State private var showingAvatars = false
    @FocusState private var focusedField: ProfileInput?

    private enum ProfileInput { case familyName, nickname }

    init(
      isOwner: Bool, cancel: (() -> Void)? = nil,
      finish: @escaping (String?, FamilyOnboardingProfile) async throws -> Void
    ) {
      self.isOwner = isOwner
      self.cancel = cancel
      self.finish = finish
    }

    var body: some View {
      DreamPage(
        title: Text("Prepara tu perfil"),
        leading: cancel == nil ? .back : .none,
        banner: DreamBanner(
          title: Text("¡Vamos a conocerte!"), detail: Text("Dinos cómo te llamas."), art: .pig)
      ) {
        VStack(spacing: 10) {
          if isOwner {
            TextField("Nombre de la familia", text: $familyName)
              .focused($focusedField, equals: .familyName)
              .textInputAutocapitalization(.words)
              .submitLabel(.next)
              .onSubmit { focusedField = .nickname }
              .dreamField()
          }
          TextField("Nombre corto o apodo", text: $nickname)
            .focused($focusedField, equals: .nickname)
            .textInputAutocapitalization(.words)
            .submitLabel(.done)
            .onSubmit { focusedField = nil }
            .dreamField()
        }
        .dreamCard(padding: 12)
        DreamCaption("Tu apodo aparece en la alcancía. El género y el año se respaldan en tu iCloud privado.")
      } secondary: {
        VStack(spacing: 10) {
          HStack(spacing: 10) {
            ForEach([FamilyOnboardingProfile.Gender.masculine, .feminine], id: \.self) { option in
              Button { gender = option } label: {
                Text(verbatim: option.title(isOwner: isOwner))
                  .dreamFont(17, .heavy, relativeTo: .headline)
                  .foregroundStyle(gender == option ? .white : Palette.ink)
                  .frame(maxWidth: .infinity, minHeight: 54)
                  .background(
                    gender == option ? Palette.blueFill : Palette.sky,
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous))
              }
              .buttonStyle(DreamPressStyle())
              .accessibilityAddTraits(gender == option ? .isSelected : [])
            }
          }
          .accessibilityElement(children: .contain)
          .accessibilityLabel(Text("Género"))
          VStack(spacing: 8) { BirthYearField(date: $birthDate) }
            .tint(Palette.ink)
            .dreamField()
        }
        .dreamCard(padding: 12)
        Button {
          focusedField = nil
          showingAvatars = true
        } label: {
          DreamButtonLabel("Continuar", systemImage: "arrow.right")
        }
        .buttonStyle(DreamPressStyle())
        .disabled(FamilyBank.validatedName(nickname) == nil
                  || (isOwner && FamilyBank.validatedName(familyName) == nil))
        if let cancel {
          Button(action: cancel) {
            DreamButtonLabel("Volver", systemImage: "chevron.left", tone: .white)
          }
          .buttonStyle(DreamPressStyle())
        }
      }
      .initialFormFocus {
        if focusedField == nil { focusedField = isOwner ? .familyName : .nickname }
      }
      .navigationDestination(isPresented: $showingAvatars) {
        FamilyAvatarSelectionView(avatars: gender.avatars(isOwner: isOwner), isOwner: isOwner) { avatar, photo in
          guard let validatedNickname = FamilyBank.validatedName(nickname) else {
            throw FamilyBank.Failure.invalidName
          }
          try await finish(
            FamilyBank.validatedName(familyName),
            .init(nickname: validatedNickname, gender: gender,
                  birthDate: birthDate, avatar: avatar, avatarPhoto: photo))
        }
      }
    }
  }

  struct BirthYearField: View {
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

  private struct FamilyAvatarSelectionView: View {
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
      DreamPage(
        title: Text("Tu avatar"), backEnabled: !saving,
        banner: DreamBanner(
          title: Text("Elige un avatar"), detail: Text("O usa una foto tuya."), art: .pig)
      ) {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
          ForEach(Array(avatars.enumerated()), id: \.offset) { index, avatar in
            Button {
              photoItem = nil
              selected = avatar
              selectedPhoto = nil
            } label: {
              Image(avatar).resizable().scaledToFit()
                .clipShape(Circle())
                .padding(5)
                .overlay {
                  Circle().strokeBorder(selected == avatar ? Palette.blue : .clear, lineWidth: 5)
                }
                .overlay(alignment: .bottomTrailing) {
                  if selected == avatar {
                    Image(systemName: "checkmark.circle.fill")
                      .font(.system(size: 26, weight: .heavy))
                      .foregroundStyle(.white, Palette.blueFill)
                  }
                }
                .accessibilityHidden(true)
            }
            .buttonStyle(DreamPressStyle())
            .accessibilityLabel(Text("Avatar \(index + 1)"))
            .accessibilityAddTraits(selected == avatar ? .isSelected : [])
          }
        }
        .dreamCard(padding: 14)
      } secondary: {
        PhotosPicker(selection: $photoItem, matching: .images) {
          DreamButtonLabel("Elegir una foto de la fototeca", systemImage: "photo", tone: .white)
        }
        .buttonStyle(DreamPressStyle())
        if let selectedPhoto, let image = UIImage(data: selectedPhoto) {
          DreamRow(title: Text("Foto seleccionada")) {
            Image(uiImage: image).resizable().scaledToFill()
              .frame(width: 64, height: 64).clipShape(Circle())
              .accessibilityHidden(true)
          }
          .dreamCard(padding: 12)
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
          DreamButtonLabel(
            saving ? "Preparando…" : "¡A ahorrar en familia!", systemImage: "star.fill")
        }
        .buttonStyle(DreamPressStyle())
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
      .disabled(saving)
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
