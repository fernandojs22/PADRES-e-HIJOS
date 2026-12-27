# Familia, idioma y presentación

## Cambios solicitados y aplicados

Al cerrar correctamente una familia se vuelve al idioma predeterminado del iPhone. El año de nacimiento es obligatorio y empieza en el año actual. Los avatares solo muestran la imagen; sus etiquetas siguen disponibles para VoiceOver. Se muestran indicadores al crear y cerrar una familia y se precargan los datos iniciales. La invitación no depende de que termine cada sincronización y vuelve al comienzo del carrusel. En inglés se usa “piggy bank”.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                 Proyecto y configuraciones de Xcode
Alcancia/
  AppLanguage.swift                Idioma y restablecimiento al cerrar familia
  ProfileExampleView.swift         Selector de idioma en ambos roles
  FamilyOnboardingView.swift       Año, selección de avatar y creación
  MemberProfilePhoto.swift         Selección de avatar en el perfil
  FamilyActionProgress.swift       Indicador de espera reutilizable
  FamilyAccessView.swift           Creación, precarga y cierre de familia
  FamilyBankCatalogView.swift      Carrusel y tarjeta de invitación
  Localizable.xcstrings            Textos en español e inglés
AlcanciaTests/AlcanciaTests.swift  Pruebas de año, idioma y tarjeta
```

## Mapa de archivos y cambios

Los cambios en código existente se muestran en rojo tachado al retirarse y verde al añadirse. Los archivos nuevos se muestran en negro.

### Indicador de espera reutilizable

Ruta: Alcancia/FamilyActionProgress.swift · style-guides/swift.md: una responsabilidad y nombres descriptivos

La vista combina un fondo y un indicador animado de SwiftUI con un mensaje accesible. No controla la operación; solo informa mientras la operación real está en curso.

```swift
import SwiftUI

struct FamilyActionProgress: View {
  private let title: LocalizedStringKey

  init(_ title: LocalizedStringKey) {
    self.title = title
  }

  var body: some View {
    ZStack {
      Color.black.opacity(0.28).ignoresSafeArea()
      VStack(spacing: 16) {
        ProgressView().controlSize(.large).tint(Palette.ink)
        Text(title).font(.headline).multilineTextAlignment(.center)
        Text("Por favor, espera.").font(.subheadline).foregroundStyle(.secondary)
      }
      .padding(28)
      .frame(maxWidth: 290)
      .background(.background, in: RoundedRectangle(cornerRadius: 24))
      .accessibilityElement(children: .combine)
    }
  }
}
```

### AppLanguage.swift

Ruta: Alcancia/AppLanguage.swift · style-guides/swift.md: nombres claros y cambios mínimos

Solo una operación de cierre confirmada elimina la preferencia local; si falla, se conserva la elección.

```diff
 
+  static func resetAfterClosingFamily(succeeded: Bool, defaults: UserDefaults = .standard) {
+    guard succeeded else { return }
+    defaults.removeObject(forKey: preferenceKey)
+  }
+
   static func text(_ key: String, locale: Locale = currentLocale) -> String {
```

### ProfileExampleView.swift

Ruta: Alcancia/ProfileExampleView.swift · style-guides/swift.md: nombres claros y cambios mínimos

El valor técnico sigue siendo el idioma del sistema, aunque la etiqueta visible cambia a Por defecto.

```diff
         Picker("Idioma", selection: $language) {
-          Text("Idioma del iPhone").tag(AppLanguage.system)
+          Text("Por defecto").tag(AppLanguage.system)
           Text("Español").tag("es")
```

### FamilyOnboardingView.swift

Ruta: Alcancia/FamilyOnboardingView.swift · style-guides/swift.md: nombres claros y cambios mínimos

Se usa el año actual como valor inicial sin cambiar el tipo Date de los perfiles guardados. La imagen del avatar mantiene una etiqueta accesible.

```diff
       .pickerStyle(.segmented)
-      OptionalBirthDateField(date: $profile.birthDate)
+      BirthYearField(date: $profile.birthDate)
       Button("Aplicar cambios", systemImage: "checkmark.circle.fill", action: save)
       do {
+        if profile.birthDate == nil { profile.birthDate = BirthYearField.currentYearDate }
         try profile.save(at: key)
     @State private var gender = FamilyOnboardingProfile.Gender.masculine
-    @State private var birthDate: Date?
+    @State private var birthDate: Date? = BirthYearField.currentYearDate
     @State private var showingAvatars = false
           .pickerStyle(.segmented)
-          OptionalBirthDateField(date: $birthDate)
+          BirthYearField(date: $birthDate)
         } header: {
         } footer: {
-          Text("Tu apodo aparece en la alcancía. El año es opcional y se guarda en este iPhone.")
+          Text("Tu apodo aparece en la alcancía. El año de nacimiento se guarda en este iPhone.")
         }
       .navigationDestination(isPresented: $showingAvatars) {
-        FamilyAvatarSelectionView(avatars: gender.avatars(isOwner: isOwner)) { avatar, photo in
+        FamilyAvatarSelectionView(avatars: gender.avatars(isOwner: isOwner), isOwner: isOwner) { avatar, photo in
           guard let validatedNickname = FamilyBank.validatedName(nickname) else {
 
-  private struct OptionalBirthDateField: View {
+  struct BirthYearField: View {
     @Binding var date: Date?
 
+    static var currentYearDate: Date {
+      var calendar = Calendar(identifier: .gregorian)
+      calendar.timeZone = TimeZone(secondsFromGMT: 0)!
+      let year = Calendar.current.component(.year, from: .now)
+      return calendar.date(from: DateComponents(year: year, month: 1, day: 1, hour: 12))!
+    }
+
     var body: some View {
       LabeledContent("Año de nacimiento") {
-        Button(date.map { String(calendar.component(.year, from: $0)) } ?? "Opcional") {
+        Button(String(calendar.component(.year, from: date ?? Self.currentYearDate))) {
           selectedYear = date.map { calendar.component(.year, from: $0) }
       if showingPicker {
-        Picker("Año de nacimiento", selection: $selectedYear) {
+        Picker("Año de nacimiento", selection: Binding(
+          get: { selectedYear },
+          set: { year in
+            selectedYear = year
+            date = calendar.date(from: DateComponents(year: year, month: 1, day: 1, hour: 12))
+          }
+        )) {
           ForEach(
         }
-        if date != nil {
-          Button("Quitar año", role: .destructive) {
-            date = nil
-            showingPicker = false
-          }
-        }
       }
     let avatars: [String]
+    let isOwner: Bool
     let finish: (String, Data?) async throws -> Void
               } label: {
-                VStack(spacing: 4) {
-                  Image(avatar).resizable().scaledToFit()
-                    .frame(width: 80, height: 80).clipShape(Circle()).accessibilityHidden(true)
-                  Text("Avatar \(index + 1)").font(.subheadline)
-                }
+                Image(avatar).resizable().scaledToFit()
+                  .frame(width: 80, height: 80).clipShape(Circle()).accessibilityHidden(true)
                 .frame(maxWidth: .infinity, minHeight: 84)
               .buttonStyle(.plain)
+              .accessibilityLabel(Text("Avatar \(index + 1)"))
               .accessibilityAddTraits(selected == avatar ? .isSelected : [])
       }
+      .overlay {
+        if saving {
+          FamilyActionProgress(isOwner ? "Creando tu familia…" : "Preparando tu acceso…")
+        }
+      }
+      .navigationBarBackButtonHidden(saving)
       .task(id: photoItem) {
```

### MemberProfilePhoto.swift

Ruta: Alcancia/MemberProfilePhoto.swift · style-guides/swift.md: nombres claros y cambios mínimos

Se retira el texto visible de cada avatar, manteniendo la identificación para VoiceOver.

```diff
             } label: {
-              VStack {
-                Image(name).resizable().scaledToFit()
-                  .frame(width: 96, height: 96).clipShape(Circle())
-                Text("Avatar \(index + 1)")
-              }
-              .frame(maxWidth: .infinity)
+              Image(name).resizable().scaledToFit()
+                .frame(width: 96, height: 96).clipShape(Circle())
+                .frame(maxWidth: .infinity)
             }
             .buttonStyle(.plain)
+            .accessibilityLabel(Text("Avatar \(index + 1)"))
           }
```

### FamilyAccessView.swift

Ruta: Alcancia/FamilyAccessView.swift · style-guides/swift.md: nombres claros y cambios mínimos

Se precarga el catálogo antes de mostrar Inicio y el cierre tiene un indicador hasta recibir el resultado. El restablecimiento del idioma solo ocurre si el cierre tiene éxito.

```diff
       UserDefaults.standard.set(profile.nickname, forKey: "administrator.greeting.\(account)")
+      let catalog = FamilyBankCatalog(store: store, family: family, expectedAccountKey: account)
+      let preload = FamilyBankCatalogState()
+      preload.restoreCache(.init(accountKey: account, familyID: family.familyID, isOwner: true))
+      await preload.refresh(catalog) {
+        store.accountLedgerKey == account && store.memberships.contains(family)
+      }
+      guard store.accountLedgerKey == account, store.memberships.contains(family)
+      else { throw FamilyBank.Failure.invalidAccess }
       onFamilySelected(family)
     @State private var showingClosed = false
+    @State private var closing = false
     #if DEBUG
               Button("Completar cierre", role: .destructive) {
-                Task { showingClosed = await store.closeFamily(membership) }
+                Task { await closeFamily() }
               }
       .navigationBarTitleDisplayMode(.inline)
+      .navigationBarBackButtonHidden(closing)
+      .overlay { if closing { FamilyActionProgress("Cerrando tu familia…") } }
       #if DEBUG
         Button("Cerrar familia", role: .destructive) {
-          Task { showingClosed = await store.closeFamily(membership) }
+          Task { await closeFamily() }
         }
       }
+    }
+
+    private func closeFamily() async {
+      guard !closing else { return }
+      closing = true
+      defer { closing = false }
+      let succeeded = await store.closeFamily(membership)
+      AppLanguage.resetAfterClosingFamily(succeeded: succeeded)
+      showingClosed = succeeded
     }
```

### FamilyBankCatalogView.swift

Ruta: Alcancia/FamilyBankCatalogView.swift · style-guides/swift.md: nombres claros y cambios mínimos

La tarjeta depende de los miembros y de la alcancía del administrador, no del estado temporal de la consulta. Al aparecer el carrusel se dirige al primer elemento.

```diff
 
+    static func shouldShowInvitation(isOwner: Bool, hasMembers: Bool, hasOwnerBank: Bool) -> Bool {
+      isOwner && !hasMembers && hasOwnerBank
+    }
+
     var body: some View {
           : banks.filter { $0.personalOwner != nil } + banks.filter { $0.personalOwner == nil }
-        let showInvitation = catalog.family.isOwner && !state.busy
-          && state.snapshot.members.isEmpty && ordered.contains { $0.id == state.snapshot.ownerBankID }
+        let showInvitation = Self.shouldShowInvitation(
+          isOwner: catalog.family.isOwner, hasMembers: !state.snapshot.members.isEmpty,
+          hasOwnerBank: ordered.contains { $0.id == state.snapshot.ownerBankID })
         if ordered.count == 1, let bank = ordered.first, !showInvitation {
         } else if !ordered.isEmpty {
-          ScrollView(.horizontal) {
-            HStack(spacing: 12) {
-              if showInvitation {
-                Button { inviting = true } label: {
-                  VStack(spacing: 10) {
-                    Image(systemName: "plus.circle.fill").font(.largeTitle)
-                    Text("Invitar a otra persona").font(.headline)
-                      .multilineTextAlignment(.center)
+          ScrollViewReader { proxy in
+            ScrollView(.horizontal) {
+              HStack(spacing: 12) {
+                if showInvitation {
+                  Button { inviting = true } label: {
+                    VStack(spacing: 10) {
+                      Image(systemName: "plus.circle.fill").font(.largeTitle)
+                      Text("Invitar a otra persona").font(.headline)
+                        .multilineTextAlignment(.center)
+                    }
+                    .foregroundStyle(.white)
+                    .frame(maxWidth: .infinity, minHeight: 144)
+                    .background(Color.blue, in: RoundedRectangle(cornerRadius: 24))
                   }
-                  .foregroundStyle(.white)
-                  .frame(maxWidth: .infinity, minHeight: 144)
-                  .background(Color.blue, in: RoundedRectangle(cornerRadius: 24))
+                  .buttonStyle(.plain)
+                  .containerRelativeFrame(.horizontal) { width, _ in width * 0.588 }
+                  .id("inviteMemberCard")
                 }
-                .buttonStyle(.plain)
-                .containerRelativeFrame(.horizontal) { width, _ in width * 0.588 }
+                ForEach(ordered) { bank in
+                  bankLink(bank)
+                    .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
+                }
               }
-              ForEach(ordered) { bank in
-                bankLink(bank)
-                  .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
-              }
-            }
-            .scrollTargetLayout()
-          }
-          .scrollTargetBehavior(.viewAligned)
-          .accessibilityLabel("Alcancías de la familia")
-          .scrollIndicators(.hidden)
+              .scrollTargetLayout()
+            }
+            .scrollTargetBehavior(.viewAligned)
+            .accessibilityLabel("Alcancías de la familia")
+            .scrollIndicators(.hidden)
+            .onAppear {
+              if showInvitation { proxy.scrollTo("inviteMemberCard", anchor: .leading) }
+            }
+          }
           Text("Desliza para ver más alcancías")
```

### AlcanciaTests.swift

Ruta: AlcanciaTests/AlcanciaTests.swift · style-guides/swift.md: nombres claros y cambios mínimos

Se comprueban el año inicial, el restablecimiento condicionado del idioma y las condiciones de visibilidad de la tarjeta.

```diff
     let labels = [
-      "Mi perfil": "My profile", "Idioma": "Language", "Idioma del iPhone": "iPhone language",
+      "Mi perfil": "My profile", "Idioma": "Language", "Por defecto": "Default",
       "Administrador": "Administrator", "Miembro": "Member", "Poner dinero": "Add money",
       result,
-      "Savings jar: 100% Xavier\nAmount: $ 25\nDescription: Libro\nDate: Dec 26, 2026\n\n")
+      "Piggy bank: 100% Xavier\nAmount: $ 25\nDescription: Libro\nDate: Dec 26, 2026\n\n")
     let goal = AppLanguage.text("Se registrará un gasto de %@ por «%@».", locale: locale)
     XCTAssertEqual(String(format: count, 3), "Member photos received: 3.")
+  }
+
+  func testLanguageResetsOnlyAfterSuccessfulFamilyClosure() {
+    let suiteName = "cofre.tests.language.\(UUID().uuidString)"
+    let defaults = UserDefaults(suiteName: suiteName)!
+    defer { defaults.removePersistentDomain(forName: suiteName) }
+    defaults.set("en", forKey: AppLanguage.preferenceKey)
+    AppLanguage.resetAfterClosingFamily(succeeded: false, defaults: defaults)
+    XCTAssertEqual(defaults.string(forKey: AppLanguage.preferenceKey), "en")
+    AppLanguage.resetAfterClosingFamily(succeeded: true, defaults: defaults)
+    XCTAssertNil(defaults.string(forKey: AppLanguage.preferenceKey))
+  }
+
+  func testBirthYearDefaultsToJanuaryFirstOfCurrentYear() {
+    var calendar = Calendar(identifier: .gregorian)
+    calendar.timeZone = TimeZone(secondsFromGMT: 0)!
+    let components = calendar.dateComponents([.year, .month, .day], from: BirthYearField.currentYearDate)
+    XCTAssertEqual(components.year, Calendar.current.component(.year, from: .now))
+    XCTAssertEqual(components.month, 1)
+    XCTAssertEqual(components.day, 1)
+  }
+
+  func testInvitationCardDependsOnMembershipNotRefresh() {
+    XCTAssertTrue(FamilyBankHomeCards.shouldShowInvitation(
+      isOwner: true, hasMembers: false, hasOwnerBank: true))
+    XCTAssertFalse(FamilyBankHomeCards.shouldShowInvitation(
+      isOwner: true, hasMembers: true, hasOwnerBank: true))
+    XCTAssertFalse(FamilyBankHomeCards.shouldShowInvitation(
+      isOwner: false, hasMembers: false, hasOwnerBank: true))
+    XCTAssertFalse(FamilyBankHomeCards.shouldShowInvitation(
+      isOwner: true, hasMembers: false, hasOwnerBank: false))
   }
```

### Catálogo de idiomas

Ruta: Alcancia/Localizable.xcstrings · style-guides: términos claros y consistentes

La palabra de la interfaz inglesa cambia de “savings jar” a “piggy bank”; las alcancías y conceptos guardados por las personas no se renombran.

```diff
-"value": "Savings jar"
+"value": "Piggy bank"
```

El texto nuevo para la opción del sistema se registra como una nueva entrada:

```json
{ "Por defecto": { "en": "Default" } }
```

## Verificación y límites

Se prueban Debug y Release, las reglas del año y del idioma, y las pruebas existentes de autorización. El comportamiento de la tarjeta y los indicadores debe verificarse también en el iPhone; la precarga puede continuar mostrando un estado de recuperación si iCloud no responde.
