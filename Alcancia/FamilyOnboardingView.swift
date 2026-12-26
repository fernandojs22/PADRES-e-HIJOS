#if DEBUG || FAMILY_ICLOUD
  import SwiftUI

  struct FamilyOnboardingProfile: Codable {
    enum Gender: String, Codable, CaseIterable {
      case feminine
      case masculine
      case unspecified

      func title(isOwner: Bool) -> String {
        switch self {
        case .feminine: return isOwner ? "Mujer" : "Chica"
        case .masculine: return isOwner ? "Hombre" : "Chico"
        case .unspecified: return "Prefiero no decirlo"
        }
      }

      func avatars(isOwner: Bool) -> [String] {
        switch self {
        case .feminine: return isOwner ? ["👩🏻", "👱🏼‍♀️", "👩🏽", "👩🏿"] : ["👧🏻", "👱🏼‍♀️", "👧🏽", "👧🏿"]
        case .masculine: return isOwner ? ["👨🏻", "👱🏼‍♂️", "👨🏽", "👨🏿"] : ["👦🏻", "👱🏼‍♂️", "👦🏽", "👦🏿"]
        case .unspecified: return isOwner ? ["🧑🏻", "🧑🏼", "🧑🏽", "🧑🏿"] : ["🧒🏻", "🧒🏼", "🧒🏽", "🧒🏿"]
        }
      }
    }

    let nickname: String
    var gender: Gender
    var birthDate: Date?
    let avatar: String
    var pendingNickname: UUID? = nil

    static func photoKey(account: String, family: FamilySharingStore.Membership) -> String {
      let role = family.isOwner ? "administrator" : "member"
      return "\(role).avatar.\(account).\(family.familyID)"
    }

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
      let artwork = Text(avatar)
        .font(.system(size: 100))
        .frame(width: 152, height: 152)
        .background(Color(red: 0.95, green: 0.91, blue: 0.99))
      let renderer = ImageRenderer(content: artwork)
      renderer.scale = 2
      guard let data = renderer.uiImage?.jpegData(compressionQuality: 0.85) else {
        throw CocoaError(.fileWriteUnknown)
      }
      UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: key + ".updatedAt")
      UserDefaults.standard.set(data, forKey: key)
    }

    private static func file(for key: String) -> URL {
      URL.applicationSupportDirectory.appending(path: "Onboarding-\(key).json")
    }
  }

  struct FamilyProfileFields: View {
    @Environment(\.dismiss) private var dismiss
    let key: String
    let isOwner: Bool
    let onGreetingSaved: (String) -> Void
    @State private var greeting: String
    @State private var profile: FamilyOnboardingProfile
    @State private var error: String?

    init(
      key: String, nickname: String, isOwner: Bool, greeting: String,
      onGreetingSaved: @escaping (String) -> Void
    ) {
      self.key = key
      self.isOwner = isOwner
      self.onGreetingSaved = onGreetingSaved
      _greeting = State(initialValue: greeting)
      _profile = State(initialValue: FamilyOnboardingProfile.load(at: key) ?? .init(
        nickname: nickname, gender: .unspecified, birthDate: nil, avatar: ""))
    }

    var body: some View {
      if isOwner {
        TextField("Nombre para el saludo", text: $greeting)
          .textContentType(.givenName)
          .textInputAutocapitalization(.words)
          .onChange(of: greeting) { _, value in greeting = String(value.prefix(40)) }
      }
      Picker("Género", selection: $profile.gender) {
        ForEach([FamilyOnboardingProfile.Gender.masculine, .feminine], id: \.self) {
          Text($0.title(isOwner: isOwner)).tag($0)
        }
      }
      .pickerStyle(.segmented)
      OptionalBirthDateField(date: $profile.birthDate)
      Button("Aplicar cambios", systemImage: "checkmark.circle.fill", action: save)
        .buttonStyle(PrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
      if let error { Text(error).foregroundStyle(.secondary) }
    }

    private func save() {
      do {
        try profile.save(at: key)
        error = nil
        if isOwner { onGreetingSaved(greeting.trimmingCharacters(in: .whitespacesAndNewlines)) }
        dismiss()
      } catch {
        self.error = "No se pudieron guardar los datos de tu perfil."
      }
    }
  }

  struct FamilyOnboardingView: View {
    let isOwner: Bool
    let finish: (String?, FamilyOnboardingProfile) async throws -> Void
    @State private var familyName = ""
    @State private var nickname = ""
    @State private var gender = FamilyOnboardingProfile.Gender.masculine
    @State private var birthDate: Date?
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
          OptionalBirthDateField(date: $birthDate)
        } header: {
          Text("Tu perfil")
        } footer: {
          Text("Tu apodo aparece en tu alcancía. La fecha de nacimiento es opcional y se guarda en este iPhone.")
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
        FamilyAvatarSelectionView(avatars: gender.avatars(isOwner: isOwner)) { avatar in
          guard let validatedNickname = FamilyBank.validatedName(nickname) else {
            throw FamilyBank.Failure.invalidName
          }
          try await finish(
            FamilyBank.validatedName(familyName),
            .init(nickname: validatedNickname, gender: gender,
                  birthDate: birthDate, avatar: avatar))
        }
      }
    }
  }

  private struct OptionalBirthDateField: View {
    @Binding var date: Date?
    @State private var showingPicker = false
    @State private var selected = Calendar.current.startOfDay(for: .now)

    var body: some View {
      LabeledContent("Fecha de nacimiento") {
        Button(date.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "Opcional") {
          selected = date ?? Calendar.current.startOfDay(for: .now)
          showingPicker.toggle()
        }
      }
      if showingPicker {
        DatePicker("Fecha de nacimiento", selection: $selected, in: ...Date.now,
                   displayedComponents: .date)
          .datePickerStyle(.wheel)
          .labelsHidden()
        Button("Listo") {
          date = selected
          showingPicker = false
        }
        if date != nil {
          Button("Quitar fecha", role: .destructive) {
            date = nil
            showingPicker = false
          }
        }
      }
    }
  }

  private struct FamilyAvatarSelectionView: View {
    let avatars: [String]
    let finish: (String) async throws -> Void
    @State private var selected: String?
    @State private var saving = false
    @State private var error: String?

    var body: some View {
      Form {
        Section("Elige un avatar") {
          LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
            ForEach(Array(avatars.enumerated()), id: \.offset) { index, avatar in
              Button {
                selected = avatar
              } label: {
                VStack(spacing: 4) {
                  Text(avatar).font(.system(size: 44)).accessibilityHidden(true)
                  Text("Avatar \(index + 1)").font(.subheadline)
                }
                .frame(maxWidth: .infinity, minHeight: 84)
                .background(selected == avatar ? Palette.mint : Palette.background,
                            in: RoundedRectangle(cornerRadius: 16))
              }
              .buttonStyle(.plain)
              .accessibilityAddTraits(selected == avatar ? .isSelected : [])
            }
          }
          .padding(.vertical, 8)
        }
        Button {
          guard let selected, !saving else { return }
          saving = true
          Task {
            defer { saving = false }
            do {
              try await finish(selected)
            } catch {
              self.error = error.localizedDescription
            }
          }
        } label: {
          Label(saving ? "Preparando…" : "¡A ahorrar en familia!", systemImage: "star.fill")
        }
        .buttonStyle(PrimaryActionButtonStyle())
        .listRowBackground(Color.clear)
        .disabled(selected == nil || saving)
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
