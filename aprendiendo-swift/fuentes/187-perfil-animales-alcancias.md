# Perfil, avatares y selección de alcancías

## Cambios solicitados y aplicados

El icono usa el nombre corto Mis sueños. El año de nacimiento se selecciona sin perder compatibilidad con perfiles anteriores. Se usan seis avatares por categoría o una foto personal. Los formularios evitan elegir una alcancía incorrecta. El catálogo inicial de idiomas contiene textos en español; inglés y el selector de idioma quedan pendientes.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                 Proyecto, firma y nombre del icono
Alcancia/                          Pantallas, modelos y recursos
  FamilyOnboardingView.swift       Perfil inicial y año de nacimiento
  MemberProfilePhoto.swift         Foto y avatares de animales
  AddMoneyView.swift               Formulario de depósito
  RegisterExpenseView.swift        Formulario de gasto
  CreateGoalExampleView.swift      Formulario de meta
  MovementDestinationSelection.swift  Selección segura del destino
  Localizable.xcstrings            Catálogo inicial en español
  Assets.xcassets/                 Imágenes de animales optimizadas
AlcanciaTests/                     Pruebas automatizadas
```

## Mapa y explicación de archivos

### FamilyOnboardingView.swift
Ruta: Alcancia/FamilyOnboardingView.swift · style-guides/swift.md: nombres claros y formato
Año de nacimiento, avatares de animales y selección opcional de una foto.

```diff
 #if DEBUG || FAMILY_ICLOUD
+  import PhotosUI
   import SwiftUI
       func avatars(isOwner: Bool) -> [String] {
+        let prefix: String
         switch self {
-        case .feminine: return isOwner ? ["👩🏻", "👱🏼‍♀️", "👩🏽", "👩🏿"] : ["👧🏻", "👱🏼‍♀️", "👧🏽", "👧🏿"]
-        case .masculine: return isOwner ? ["👨🏻", "👱🏼‍♂️", "👨🏽", "👨🏿"] : ["👦🏻", "👱🏼‍♂️", "👦🏽", "👦🏿"]
-        case .unspecified: return isOwner ? ["🧑🏻", "🧑🏼", "🧑🏽", "🧑🏿"] : ["🧒🏻", "🧒🏼", "🧒🏽", "🧒🏿"]
-        }
+        case .feminine: prefix = isOwner ? "AnimalAdminMujer" : "AnimalMiembroChica"
+        case .masculine, .unspecified: prefix = isOwner ? "AnimalAdminHombre" : "AnimalMiembroChico"
+        }
+        return (1...6).map { "\(prefix)\($0)" }
       }
     var pendingNickname: UUID? = nil
+    var avatarPhoto: Data? = nil
 
     func saveAvatar(at key: String) throws {
-      let artwork = Text(avatar)
-        .font(.system(size: 100))
-        .frame(width: 152, height: 152)
-        .background(Color(red: 0.95, green: 0.91, blue: 0.99))
-      let renderer = ImageRenderer(content: artwork)
-      renderer.scale = 2
-      guard let data = renderer.uiImage?.jpegData(compressionQuality: 0.85) else {
-        throw CocoaError(.fileWriteUnknown)
-      }
+      let data: Data?
+      if let avatarPhoto {
+        data = avatarPhoto
+      } else if let image = UIImage(named: avatar) {
+        data = image.jpegData(compressionQuality: 0.85)
+      } else if avatar.hasPrefix("Animal") {
+        throw CocoaError(.fileReadNoSuchFile)
+      } else {
+        let artwork = Text(avatar)
+          .font(.system(size: 100))
+          .frame(width: 152, height: 152)
+          .background(Color(red: 0.95, green: 0.91, blue: 0.99))
+        let renderer = ImageRenderer(content: artwork)
+        renderer.scale = 2
+        data = renderer.uiImage?.jpegData(compressionQuality: 0.85)
+      }
+      guard let data else { throw CocoaError(.fileWriteUnknown) }
       UserDefaults.standard.set(Date.now.timeIntervalSince1970, forKey: key + ".updatedAt")
         } footer: {
-          Text("Tu apodo aparece en tu alcancía. La fecha de nacimiento es opcional y se guarda en este iPhone.")
+          Text("Tu apodo aparece en la alcancía. El año es opcional y se guarda en este iPhone.")
         }
       .navigationDestination(isPresented: $showingAvatars) {
-        FamilyAvatarSelectionView(avatars: gender.avatars(isOwner: isOwner)) { avatar in
+        FamilyAvatarSelectionView(avatars: gender.avatars(isOwner: isOwner)) { avatar, photo in
           guard let validatedNickname = FamilyBank.validatedName(nickname) else {
             .init(nickname: validatedNickname, gender: gender,
-                  birthDate: birthDate, avatar: avatar))
+                  birthDate: birthDate, avatar: avatar, avatarPhoto: photo))
         }
     @State private var showingPicker = false
-    @State private var selected = Calendar.current.startOfDay(for: .now)
+    @State private var selectedYear = Calendar.current.component(.year, from: .now)
+
+    private var calendar: Calendar {
+      var calendar = Calendar(identifier: .gregorian)
+      calendar.timeZone = TimeZone(secondsFromGMT: 0)!
+      return calendar
+    }
 
     var body: some View {
-      LabeledContent("Fecha de nacimiento") {
-        Button(date.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "Opcional") {
-          selected = date ?? Calendar.current.startOfDay(for: .now)
+      LabeledContent("Año de nacimiento") {
+        Button(date.map { String(calendar.component(.year, from: $0)) } ?? "Opcional") {
+          selectedYear = date.map { calendar.component(.year, from: $0) }
+            ?? Calendar.current.component(.year, from: .now)
           showingPicker.toggle()
       if showingPicker {
-        DatePicker("Fecha de nacimiento", selection: $selected, in: ...Date.now,
-                   displayedComponents: .date)
-          .datePickerStyle(.wheel)
-          .labelsHidden()
+        Picker("Año de nacimiento", selection: $selectedYear) {
+          ForEach(
+            (1900...Calendar.current.component(.year, from: .now)).reversed(), id: \.self
+          ) { year in
+            Text(String(year)).tag(year)
+          }
+        }
+        .pickerStyle(.wheel)
+        .labelsHidden()
         Button("Listo") {
-          date = selected
+          date = calendar.date(from: DateComponents(year: selectedYear, month: 1, day: 1, hour: 12))
           showingPicker = false
         if date != nil {
-          Button("Quitar fecha", role: .destructive) {
+          Button("Quitar año", role: .destructive) {
             date = nil
     let avatars: [String]
-    let finish: (String) async throws -> Void
+    let finish: (String, Data?) async throws -> Void
     @State private var selected: String?
+    @State private var selectedPhoto: Data?
+    @State private var photoItem: PhotosPickerItem?
     @State private var saving = false
+    @State private var loadingPhoto = false
     @State private var error: String?
               Button {
+                photoItem = nil
                 selected = avatar
+                selectedPhoto = nil
               } label: {
                 VStack(spacing: 4) {
-                  Text(avatar).font(.system(size: 44)).accessibilityHidden(true)
+                  Image(avatar).resizable().scaledToFit()
+                    .frame(width: 80, height: 80).clipShape(Circle()).accessibilityHidden(true)
                   Text("Avatar \(index + 1)").font(.subheadline)
           .padding(.vertical, 8)
+          PhotosPicker(selection: $photoItem, matching: .images) {
+            Label("Elegir una foto de la fototeca", systemImage: "photo")
+          }
+          if let selectedPhoto, let image = UIImage(data: selectedPhoto) {
+            Image(uiImage: image).resizable().scaledToFill()
+              .frame(width: 80, height: 80).clipShape(Circle())
+            Text("Foto seleccionada")
+          }
         }
         Button {
-          guard let selected, !saving else { return }
+          guard !saving, selected != nil || selectedPhoto != nil else { return }
           saving = true
             do {
-              try await finish(selected)
+              try await finish(selected ?? "", selectedPhoto)
             } catch {
         .listRowBackground(Color.clear)
-        .disabled(selected == nil || saving)
+        .disabled((selected == nil && selectedPhoto == nil) || saving || loadingPhoto)
+      }
+      .task(id: photoItem) {
+        guard let photoItem else { return }
+        loadingPhoto = true
+        defer { loadingPhoto = false }
+        do {
+          guard let data = try await photoItem.loadTransferable(type: Data.self),
+            let thumbnail = ProfileImageThumbnail.make(from: data)
+          else { error = "Puedes elegir otra imagen."; return }
+          try Task.checkCancellation()
+          selectedPhoto = thumbnail
+          selected = nil
+        } catch is CancellationError {
+        } catch { self.error = error.localizedDescription }
       }
```

### MemberProfilePhoto.swift
Ruta: Alcancia/MemberProfilePhoto.swift · style-guides/swift.md: nombres claros y formato
Selecciona una foto o un avatar y reutiliza la conversión a miniatura.

```diff
   @AppStorage private var selectedAt: Double
-
   let defaultAsset: String
   private let photoKey: String
+  private let isOwner: Bool
   private let onSaved: () -> Void
-
-  init(storageKey: String, defaultAsset: String, onSaved: @escaping () -> Void = {}) {
+  @State private var showingOptions = false
+  @State private var showingLibrary = false
+  @State private var showingAnimals = false
+  @State private var photoItem: PhotosPickerItem?
+  @State private var failure: String?
+
+  init(
+    storageKey: String, defaultAsset: String, isOwner: Bool,
+    onSaved: @escaping () -> Void = {}
+  ) {
     photoKey = storageKey
+    self.isOwner = isOwner
     self.onSaved = onSaved
   var body: some View {
-    AvatarPhotoPicker(accessibilityTitle: "Cambiar foto de perfil", size: 100) {
+    Button { showingOptions = true } label: {
       ProfileAvatar(storageKey: photoKey, defaultAsset: defaultAsset)
-    } save: { thumbnail in
-      selectedAt = Date.now.timeIntervalSince1970
-      photo = thumbnail
-      onSaved()
-    }
+        .frame(width: 100, height: 100)
+        .background(Color.purple.opacity(0.13), in: Circle())
+        .clipShape(Circle())
+        .overlay(alignment: .bottomTrailing) { AvatarCameraBadge() }
+    }
+    .buttonStyle(.plain)
+    .accessibilityLabel("Cambiar foto de perfil")
+    .confirmationDialog("Cambiar foto de perfil", isPresented: $showingOptions) {
+      Button("Elegir de la fototeca") { showingLibrary = true }
+      Button("Elegir un avatar de animales") { showingAnimals = true }
+      Button("Cancelar", role: .cancel) {}
+    }
+    .photosPicker(isPresented: $showingLibrary, selection: $photoItem, matching: .images)
+    .task(id: photoItem) {
+      guard let photoItem else { return }
+      defer { self.photoItem = nil }
+      do {
+        guard let data = try await photoItem.loadTransferable(type: Data.self),
+          let thumbnail = ProfileImageThumbnail.make(from: data) else {
+          failure = "Puedes elegir otra imagen."
+          return
+        }
+        save(thumbnail)
+      } catch { failure = error.localizedDescription }
+    }
+    .sheet(isPresented: $showingAnimals) {
+      AnimalProfilePicker(
+        isOwner: isOwner,
+        initialGender: FamilyOnboardingProfile.load(at: photoKey)?.gender ?? .unspecified
+      ) { data in
+        showingAnimals = false
+        save(data)
+      }
+    }
+    .alert("No se pudo guardar la foto", isPresented: Binding(
+      get: { failure != nil }, set: { if !$0 { failure = nil } }
+    )) {
+      Button("Entendido", role: .cancel) { failure = nil }
+    } message: { Text(failure ?? "") }
+  }
+
+  private func save(_ data: Data) {
+    selectedAt = Date.now.timeIntervalSince1970
+    photo = data
+    onSaved()
+  }
+}
+
private struct AnimalProfilePicker: View {
  @Environment(\.dismiss) private var dismiss
  let isOwner: Bool
  let save: (Data) -> Void
  @State private var gender: FamilyOnboardingProfile.Gender

  init(
    isOwner: Bool, initialGender: FamilyOnboardingProfile.Gender,
    save: @escaping (Data) -> Void
  ) {
    self.isOwner = isOwner
    self.save = save
    _gender = State(initialValue: initialGender == .unspecified ? .masculine : initialGender)
  }

  var body: some View {
    NavigationStack {
      Form {
        Picker("Avatares", selection: $gender) {
          Text(isOwner ? "Hombre" : "Chico").tag(FamilyOnboardingProfile.Gender.masculine)
          Text(isOwner ? "Mujer" : "Chica").tag(FamilyOnboardingProfile.Gender.feminine)
        }
        .pickerStyle(.segmented)
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
          ForEach(
            Array(gender.avatars(isOwner: isOwner).enumerated()), id: \.offset
          ) { index, name in
            Button {
              guard let data = UIImage(named: name)?.jpegData(compressionQuality: 0.85)
              else { return }
              save(data)
            } label: {
              VStack {
                Image(name).resizable().scaledToFit()
                  .frame(width: 96, height: 96).clipShape(Circle())
                Text("Avatar \(index + 1)")
              }
              .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
          }
        }
      }
      .navigationTitle("Elige un avatar")
      .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } } }
    }
  }
}
+
struct ProfileImageThumbnail {
  static func make(from data: Data) -> Data? {
    guard let source = CGImageSourceCreateWithData(data as CFData, nil),
      let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 512,
      ] as CFDictionary)
    else { return nil }
    return UIImage(cgImage: image).jpegData(compressionQuality: 0.85)
   }
         guard let data = try await item.loadTransferable(type: Data.self),
-          let source = CGImageSourceCreateWithData(data as CFData, nil),
-          let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
-            kCGImageSourceCreateThumbnailFromImageAlways: true,
-            kCGImageSourceCreateThumbnailWithTransform: true,
-            kCGImageSourceThumbnailMaxPixelSize: 512,
-          ] as CFDictionary),
-          let thumbnail = UIImage(cgImage: image).jpegData(compressionQuality: 0.85)
          let thumbnail = ProfileImageThumbnail.make(from: data)
         else {
```

### ProfileExampleView.swift
Ruta: Alcancia/ProfileExampleView.swift · style-guides/swift.md: nombres claros y formato
Conecta la selección de avatar con el rol actual.

```diff
           if let profilePhotoStorageKey {
-            ProfilePhotoPicker(storageKey: profilePhotoStorageKey, defaultAsset: defaultAsset) {
            ProfilePhotoPicker(
              storageKey: profilePhotoStorageKey, defaultAsset: defaultAsset,
              isOwner: role == .administrator
            ) {
               dismiss()
```

### AddMoneyView.swift
Ruta: Alcancia/AddMoneyView.swift · style-guides/swift.md: nombres claros y formato
Exige una alcancía válida al registrar un depósito.

```diff
     self.submit = submit
-    _selectedMember = State(initialValue: destinations.first?.id ?? initialPiggyBank)
    _selectedMember = State(initialValue: MovementDestinationSelection.initialID(
      ids: destinations.map(\.id), fallback: initialPiggyBank))
   }
           Picker("Alcancía", selection: $selectedMember) {
            if destinations.count > 1 { Text("Elige una alcancía").tag("") }
             ForEach(destinations) { destination in
         .listRowBackground(Color.clear)
-        .disabled(saving || showingDetails || !amount.contains { $0 != "0" })
        .disabled(
          saving || showingDetails
            || !MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
            || !amount.contains { $0 != "0" })
         if let saveError {
   private func complete() async {
-    guard !saving, !showingDetails else { return }
    guard !saving, !showingDetails,
      MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
    else { return }
     saving = true
```

### RegisterExpenseView.swift
Ruta: Alcancia/RegisterExpenseView.swift · style-guides/swift.md: nombres claros y formato
Exige una alcancía válida al registrar un gasto.

```diff
     self.submit = submit
-    _selectedMember = State(initialValue: destinations.first?.id ?? initialPiggyBank)
    _selectedMember = State(initialValue: MovementDestinationSelection.initialID(
      ids: destinations.map(\.id), fallback: initialPiggyBank))
   }
           Picker("Alcancía", selection: $selectedMember) {
            if destinations.count > 1 { Text("Elige una alcancía").tag("") }
             ForEach(destinations) { destination in
         .disabled(
-          saving || showingDetails || !amount.contains { $0 != "0" }
          saving || showingDetails
            || !MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
            || !amount.contains { $0 != "0" }
             || expenseDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
   private func complete() async {
-    guard !saving, !showingDetails else { return }
    guard !saving, !showingDetails,
      MovementDestinationSelection.isValid(selectedMember, ids: destinations.map(\.id))
    else { return }
     saving = true
```

### CreateGoalExampleView.swift
Ruta: Alcancia/CreateGoalExampleView.swift · style-guides/swift.md: nombres claros y formato
Selecciona automáticamente la única alcancía disponible.

```diff
     if allowsBankSelection, let workspace {
-      return workspace.availableBanks().first { $0.id == selectedBankID }?.id
      let ids = workspace.availableBanks().map(\.id)
      if let selectedBankID { return ids.contains(selectedBankID) ? selectedBankID : nil }
      return ids.count == 1 ? ids[0] : nil
     }
     return editing?.bankID ?? bankID ?? piggyBankName ?? workspace?.personalBankID
  }

  private var bankPicker: some View {
    Section("Alcancía") {
      Picker("Alcancía", selection: Binding(
        get: { destinationID }, set: { selectedBankID = $0 }
      )) {
        Text("Elige una alcancía").tag(nil as String?)
        ForEach(workspace?.availableBanks() ?? []) { bank in
          Text(bank.name).tag(bank.id as String?)
        }
      }
    }
   }
       }
-      if allowsBankSelection, let workspace {
-        Section("Alcancía") {
-          Picker("Alcancía", selection: $selectedBankID) {
-            Text("Elige una alcancía").tag(nil as String?)
-            ForEach(workspace.availableBanks()) { bank in
-              Text(bank.name).tag(bank.id)
-            }
-          }
-        }
      if allowsBankSelection, workspace != nil {
        bankPicker
       } else if let bankName = editing?.bankName ?? piggyBankName {
```

### AlcanciaTests.swift
Ruta: AlcanciaTests/AlcanciaTests.swift · style-guides/swift.md: nombres claros y formato
Comprueba las opciones, los recursos y la lectura de perfiles anteriores.

```diff
 import XCTest
+import UIKit
 @testable import Alcancia
 
  func testEmptyLegacyBankIsHiddenOnlyWhenOwnerBankIsAlone() {
    XCTAssertFalse(MovementDestinationSelection.includesLegacyBank(
      isReady: true, hasOnlyOwnerBank: true, hasLegacyActivity: false))
    XCTAssertTrue(MovementDestinationSelection.includesLegacyBank(
      isReady: true, hasOnlyOwnerBank: true, hasLegacyActivity: true))
    XCTAssertTrue(MovementDestinationSelection.includesLegacyBank(
      isReady: true, hasOnlyOwnerBank: false, hasLegacyActivity: false))
    XCTAssertFalse(MovementDestinationSelection.includesLegacyBank(
      isReady: false, hasOnlyOwnerBank: false, hasLegacyActivity: true))
  }
+
   func testMovementDestinationSelectsTheOnlyBank() {
     XCTAssertEqual(MovementDestinationSelection.initialID(ids: [], fallback: "demo"), "demo")
+  }
+
  func testAnimalAvatarsExistForAllRolesAndGenders() {
    for owner in [false, true] {
      for gender in [FamilyOnboardingProfile.Gender.masculine, .feminine] {
        let names = gender.avatars(isOwner: owner)
        XCTAssertEqual(names.count, 6)
        for name in names { XCTAssertNotNil(UIImage(named: name), name) }
      }
    }
  }
+
  func testLegacyProfileWithoutPhotoStillDecodes() throws {
    let profile = FamilyOnboardingProfile(
      nickname: "Alex", gender: .unspecified, birthDate: nil, avatar: "👤")
    let encoded = try JSONEncoder().encode(profile)
    var object = try XCTUnwrap(JSONSerialization.jsonObject(with: encoded) as? [String: Any])
    object.removeValue(forKey: "avatarPhoto")
    let legacy = try JSONSerialization.data(withJSONObject: object)
    let restored = try JSONDecoder().decode(FamilyOnboardingProfile.self, from: legacy)
    XCTAssertEqual(restored.nickname, "Alex")
    XCTAssertNil(restored.avatarPhoto)
   }
```

### Compatibilidad con alcancías anteriores
Ruta: Alcancia/LocalMovementWorkspaceView.swift · style-guides/swift.md: nombres claros y funciones concisas
Evita una opción vacía duplicada cuando solo existe la alcancía del administrador; conserva la alcancía anterior si tiene movimientos o metas.

```diff
 
+    private var showsLegacyPersonalBank: Bool {
+      let banks = bankCatalogState.snapshot.banks
+      let onlyOwnerBank = family.isOwner && bankCatalogState.snapshot.members.isEmpty
+        && banks.count == 1 && banks.first?.id == bankCatalogState.snapshot.ownerBankID
+      return MovementDestinationSelection.includesLegacyBank(
+        isReady: canDisplay() && sync.personalReady,
+        hasOnlyOwnerBank: onlyOwnerBank,
+        hasLegacyActivity: !snapshot.entries.isEmpty || !goalSnapshot.goals.isEmpty)
+    }
+
     private var workspace: MovementWorkspace {
       MovementWorkspace(
-        snapshot: snapshot, personalBankAvailable: canDisplay() && sync.personalReady,
+        snapshot: snapshot, personalBankAvailable: showsLegacyPersonalBank,
         save: save, correct: correct, catalogHistory: catalogHistory,
       var banks = catalogBanks()
-      if sync.personalReady {
+      if showsLegacyPersonalBank {
         banks.append(.init(
```

### Selección de destino
Ruta: Alcancia/MovementDestinationSelection.swift · style-guides/swift.md: nombres y funciones concisas
Con una alcancía se selecciona sola. Con varias se exige una elección válida y se rechazan identificadores retirados.

```swift
import Foundation

enum MovementDestinationSelection {
  static func initialID(ids: [String], fallback: String) -> String {
    if ids.count == 1 { return ids[0] }
    return ids.isEmpty ? fallback : ""
  }

  static func includesLegacyBank(
    isReady: Bool, hasOnlyOwnerBank: Bool, hasLegacyActivity: Bool
  ) -> Bool {
    isReady && (!hasOnlyOwnerBank || hasLegacyActivity)
  }

  static func isValid(_ selection: String, ids: [String]) -> Bool {
    ids.isEmpty || ids.contains(selection)
  }
}
```

### Nombre visible
Ruta: Alcancia.xcodeproj/project.pbxproj · configuración Xcode
La versión permanece 1.8.6 y el build pasa al 9. El nombre bajo el icono cambia sin renombrar el producto.

```diff
-INFOPLIST_KEY_CFBundleDisplayName = "Cofre de Sueños";
INFOPLIST_KEY_CFBundleDisplayName = "Mis sueños";
-CURRENT_PROJECT_VERSION = 8;
CURRENT_PROJECT_VERSION = 9;
```

### Catálogo inicial y recursos
Ruta: Alcancia/Localizable.xcstrings · style-guides/json.md: estructura JSON
Xcode extrajo 158 textos iniciales en español. Es necesario revisar y añadir mensajes dinámicos antes de habilitar inglés y el selector.

Ruta: Alcancia/Assets.xcassets/ y design/assets/profiles/animales/ · recursos
Las 24 imágenes se optimizaron a 512 píxeles; los originales permanecen intactos.

Ruta: Alcancia/Assets.xcassets/AnimalMiembroChico1.imageset/Contents.json · style-guides/json.md
Este archivo relaciona la imagen optimizada con su identificador en Xcode.

```json
{
  "images": [{"filename": "AnimalMiembroChico1.jpg", "idiom": "universal"}],
  "info": {"author": "xcode", "version": 1}
}
```

![Ejemplo de avatar aportado y optimizado; no es una captura de pantalla.](../../design/assets/profiles/animales/miembro/chico/AnimalMiembroChico1.jpg)

## Pruebas y límites

Se ejecutan las pruebas automatizadas y compilaciones de Debug y Release. Se deben probar la fototeca, el aspecto de los avatares y su sincronización entre dispositivos reales. La localización completa todavía no está implementada.
