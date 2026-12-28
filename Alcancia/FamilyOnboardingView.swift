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

    static func load(at key: String) -> Self? {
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
          .background(Color(red: 0.95, green: 0.91, blue: 0.99))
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
    let gender: FamilyOnboardingProfile.Gender
    let onGreetingSaved: (String) -> Void
    @State private var greeting: String
    @State private var profile: FamilyOnboardingProfile
    @State private var status: String?

    init(
      key: String, nickname: String, isOwner: Bool, greeting: String,
      gender: FamilyOnboardingProfile.Gender, onGreetingSaved: @escaping (String) -> Void
    ) {
      self.key = key
      self.isOwner = isOwner
      self.gender = gender
      self.onGreetingSaved = onGreetingSaved
      _greeting = State(initialValue: greeting)
      _profile = State(initialValue: FamilyOnboardingProfile.load(at: key) ?? .init(
        nickname: nickname, gender: .unspecified, birthDate: nil, avatar: ""))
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
              .textInputAutocapitalization(.words)
              .submitLabel(.done)
              .accessibilityLabel("Nombre para el saludo")
              .onChange(of: greeting) { _, value in greeting = String(value.prefix(40)) }
          }
          .dreamField()
        }
        VStack(spacing: 8) { BirthYearField(date: $profile.birthDate) }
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
    }

    private func save() {
      do {
        if profile.birthDate == nil { profile.birthDate = BirthYearField.currentYearDate }
        profile.gender = gender
        try profile.save(at: key)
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
    let finish: (String?, FamilyOnboardingProfile) async throws -> Void
    @State private var familyName = ""
    @State private var nickname = ""
    @State private var gender = FamilyOnboardingProfile.Gender.masculine
    @State private var birthDate: Date? = BirthYearField.currentYearDate
    @State private var showingAvatars = false

    var body: some View {
      Form {
        Section {
          if isOwner {
            TextField("Nombre de la familia", text: $familyName)
              .textInputAutocapitalization(.words)
          }
          TextField("Nombre corto o apodo", text: $nickname)
            .textInputAutocapitalization(.words)
          Picker("Género", selection: $gender) {
            ForEach([FamilyOnboardingProfile.Gender.masculine, .feminine], id: \.self) { option in
              Text(option.title(isOwner: isOwner)).tag(option)
            }
          }
          .pickerStyle(.segmented)
          BirthYearField(date: $birthDate)
        } header: {
          Text("Tu perfil")
        } footer: {
          Text("Tu apodo aparece en la alcancía. El año de nacimiento se guarda en este iPhone.")
        }
        Button { showingAvatars = true } label: {
          Label("Continuar", systemImage: "arrow.right")
        }
          .buttonStyle(PrimaryActionButtonStyle())
          .listRowBackground(Color.clear)
          .disabled(FamilyBank.validatedName(nickname) == nil
                    || (isOwner && FamilyBank.validatedName(familyName) == nil))
      }
      .scrollContentBackground(.hidden)
      .background(Palette.background.ignoresSafeArea())
      .tint(Palette.ink)
      .navigationTitle("Prepara tu perfil")
      .navigationBarTitleDisplayMode(.inline)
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
                .background(selected == avatar ? Palette.mint : Palette.background,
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
        .buttonStyle(PrimaryActionButtonStyle())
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
      .background(Palette.background.ignoresSafeArea())
      .tint(Palette.ink)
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
