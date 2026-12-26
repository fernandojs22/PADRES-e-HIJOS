# Ajustes de registro, movimientos y celebración

## Cambios solicitados y aplicados

Se conectan el avatar y el apodo del administrador; se simplifican los datos del perfil; se actualizan el carrusel, las fechas, la terminología y la celebración de metas. El guardado local puede seguir pendiente de iCloud.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/  Proyecto y configuraciones Debug y Release
Alcancia/           Pantallas y lógica de los roles
  Resources/        Video de celebración incorporado a la app
AlcanciaTests/      Pruebas automatizadas
```

## Mapa y explicación de archivos

### FamilyOnboardingView.swift
Ruta: Alcancia/FamilyOnboardingView.swift · Guía: style-guides/swift.md
Comparte el selector de género y la fecha opcional entre registro y perfil, manteniendo la lectura de datos anteriores.

```diff
       Picker("Género", selection: $profile.gender) {
-        ForEach(FamilyOnboardingProfile.Gender.allCases, id: \.self) {
+        ForEach([FamilyOnboardingProfile.Gender.masculine, .feminine], id: \.self) {
           Text($0.title(isOwner: isOwner)).tag($0)
       }
-      Toggle("Indicar fecha de nacimiento", isOn: Binding(
-        get: { profile.birthDate != nil },
-        set: { profile.birthDate = $0 ? Calendar.current.startOfDay(for: .now) : nil }))
-      if profile.birthDate != nil {
-        DatePicker("Fecha de nacimiento", selection: Binding(
-          get: { profile.birthDate ?? .now },
-          set: { profile.birthDate = $0 }), in: ...Date.now, displayedComponents: .date)
-      }
+      .pickerStyle(.segmented)
+      OptionalBirthDateField(date: $profile.birthDate)
       Button("Aplicar cambios", systemImage: "checkmark.circle.fill", action: save)
     @State private var nickname = ""
-    @State private var gender = FamilyOnboardingProfile.Gender.unspecified
-    @State private var includesBirthDate = false
-    @State private var birthDate = Calendar.current.startOfDay(for: .now)
+    @State private var gender = FamilyOnboardingProfile.Gender.masculine
+    @State private var birthDate: Date?
     @State private var showingAvatars = false
           Picker("Género", selection: $gender) {
-            ForEach(FamilyOnboardingProfile.Gender.allCases, id: \.self) { option in
+            ForEach([FamilyOnboardingProfile.Gender.masculine, .feminine], id: \.self) { option in
               Text(option.title(isOwner: isOwner)).tag(option)
           }
-          Toggle("Añadir fecha de nacimiento", isOn: $includesBirthDate)
-          if includesBirthDate {
-            DatePicker("Fecha de nacimiento", selection: $birthDate, in: ...Date.now,
-                       displayedComponents: .date)
-          }
+          .pickerStyle(.segmented)
+          OptionalBirthDateField(date: $birthDate)
         } header: {
             .init(nickname: validatedNickname, gender: gender,
-                  birthDate: includesBirthDate ? birthDate : nil, avatar: avatar))
+                  birthDate: birthDate, avatar: avatar))
+        }
+      }
+    }
+  }
+
  private struct OptionalBirthDateField: View {
    @Binding var date: Date?
    @State private var showingPicker = false
    @State private var selected = Calendar.current.startOfDay(for: .now)

    var body: some View {
      LabeledContent("Fecha de nacimiento") {
        Button(date.map { $0.formatted(date: .abbreviated, time: .omitted) } ?? "Opcional") {
          selected = date ?? Calendar.current.startOfDay(for: .now)
          showingPicker = true
        }
      }
      .sheet(isPresented: $showingPicker) {
        NavigationStack {
          Form {
            DatePicker("Fecha de nacimiento", selection: $selected, in: ...Date.now,
                       displayedComponents: .date)
            if date != nil {
              Button("Quitar fecha", role: .destructive) {
                date = nil
                showingPicker = false
              }
            }
          }
          .navigationTitle("Fecha de nacimiento")
          .toolbar {
            ToolbarItem(placement: .cancellationAction) {
              Button("Cancelar") { showingPicker = false }
            }
            ToolbarItem(placement: .confirmationAction) {
              Button("Aplicar") {
                date = selected
                showingPicker = false
              }
            }
          }
         }
```

### FamilyAccessView.swift
Ruta: Alcancia/FamilyAccessView.swift · Guía: style-guides/swift.md
Asocia el apodo registrado con el saludo y conserva el avatar en la familia.

```diff
       try profile.saveAvatar(at: key)
      UserDefaults.standard.set(profile.nickname, forKey: "administrator.greeting.\(account)")
       onFamilySelected(family)
```

### LocalMovementWorkspaceView.swift
Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía: style-guides/swift.md
Usa el apodo de la familia si no existe un saludo guardado y recupera el avatar de registro si falta la imagen local.

```diff
         },
-        administratorName: greetingName.isEmpty ? family.ownerGivenName : greetingName,
        administratorName: greetingName.isEmpty ? (family.ownerNickname ?? family.ownerGivenName) : greetingName,
         refresh: { await synchronize(manual: true) })
             greetingName = UserDefaults.standard.string(forKey: "administrator.greeting.\(accountKey)") ?? ""
            let key = FamilyOnboardingProfile.photoKey(account: accountKey, family: family)
            if UserDefaults.standard.data(forKey: key) == nil,
              let profile = FamilyOnboardingProfile.load(at: key), !profile.avatar.isEmpty {
              try? profile.saveAvatar(at: key)
            }
           }
```

### FamilyBankCatalogView.swift
Ruta: Alcancia/FamilyBankCatalogView.swift · Guía: style-guides/swift.md
Filtra las tarjetas sin saldo y ofrece la invitación cuando todavía no hay miembros.

```diff
     let canWrite: () -> Bool
    @State private var inviting = false
 
     var body: some View {
-      if isActive() {
      Group {
        if isActive() {
         let banks = state.snapshot.banks
         }
-        let ordered = catalog.family.isOwner ? state.administratorBanks
        let ordered = catalog.family.isOwner
          ? state.administratorBanks.filter {
            state.snapshot.ownerBankID == nil || $0.id == state.snapshot.ownerBankID || $0.balance != 0
          }
           : banks.filter { $0.personalOwner != nil } + banks.filter { $0.personalOwner == nil }
-        if ordered.count == 1, let bank = ordered.first {
        let showInvitation = catalog.family.isOwner && !state.busy
          && state.snapshot.members.isEmpty && ordered.contains { $0.id == state.snapshot.ownerBankID }
        if ordered.count == 1, let bank = ordered.first, !showInvitation {
           bankLink(bank)
                   .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
                if showInvitation && bank.id == state.snapshot.ownerBankID {
                  Button { inviting = true } label: {
                    VStack(spacing: 10) {
                      Image(systemName: "plus.circle.fill").font(.largeTitle)
                      Text("Invitar a un miembro").font(.headline)
                    }
                    .frame(maxWidth: .infinity, minHeight: 144)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 24))
                  }
                  .buttonStyle(.plain)
                  .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
                }
               }
       }
      }
      .sheet(isPresented: $inviting) {
        FamilyInvitationEmailView(store: catalog.store, membership: catalog.family) {
          inviting = false
        }
      }
     }
```

### FamilyHistoryView.swift
Ruta: Alcancia/FamilyHistoryView.swift · Guía: style-guides/swift.md
Añade la fecha del movimiento al historial familiar.

```diff
   let stored: MovementWorkspace.Entry?
  private static let shortDate: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "es")
    formatter.dateFormat = "dd-MMM-yy"
    return formatter
  }()
   @Environment(\.profilePhotoStorageKey) private var profilePhotoStorageKey
       Spacer(minLength: 8)
-      HStack(spacing: 4) {
-        if stored?.isPending == true { PendingMovementIcon() }
-        Text(amount)
-          .font(.headline)
-          .foregroundStyle(credit ? Color(red: 0.04, green: 0.55, blue: 0.30) : .primary)
-          .multilineTextAlignment(.trailing)
      VStack(alignment: .trailing, spacing: 4) {
        HStack(spacing: 4) {
          if stored?.isPending == true { PendingMovementIcon() }
          Text(amount)
            .font(.headline)
            .foregroundStyle(credit ? Color(red: 0.04, green: 0.55, blue: 0.30) : .primary)
            .multilineTextAlignment(.trailing)
        }
        if let date = stored?.date {
          Text(Self.shortDate.string(from: date).replacingOccurrences(of: ".", with: ""))
            .font(.caption)
            .foregroundStyle(.secondary)
        }
       }
```

### PersonalHistoryView.swift
Ruta: Alcancia/PersonalHistoryView.swift · Guía: style-guides/swift.md
Añade la fecha al historial personal.

```diff
               symbol: entry.kind == .correction ? "arrow.uturn.backward.circle" : "banknote",
-              credit: entry.minorUnits > 0)
              credit: entry.minorUnits > 0, date: entry.date)
           }
 
-  private func historyRow(_ title: String, amount: String, symbol: String, credit: Bool)
-    -> some View
  private static let shortDate: DateFormatter = {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "es")
    formatter.dateFormat = "dd-MMM-yy"
    return formatter
  }()

  private func historyRow(
    _ title: String, amount: String, symbol: String, credit: Bool, date: Date? = nil
  ) -> some View
   {
       Spacer(minLength: 8)
-      Text(amount)
-        .font(.headline)
-        .foregroundStyle(credit ? Color.green : Color.primary)
      VStack(alignment: .trailing, spacing: 4) {
        Text(amount)
          .font(.headline)
          .foregroundStyle(credit ? Color.green : Color.primary)
        if let date {
          Text(Self.shortDate.string(from: date).replacingOccurrences(of: ".", with: ""))
            .font(.caption)
            .foregroundStyle(.secondary)
        }
      }
     }
```

### AddMoneyView.swift
Ruta: Alcancia/AddMoneyView.swift · Guía: style-guides/swift.md
Usa la palabra Monto en el formulario.

```diff
         }
-        TextField("Importe", text: Binding(
        TextField("Monto", text: Binding(
           get: { amount },
       Text(
-        "Alcancía: \(destinations.first { $0.id == selectedMember }?.name ?? bankName ?? selectedMember)\nImporte: $ \(amount)\nConcepto: \(concept)\n"
        "Alcancía: \(destinations.first { $0.id == selectedMember }?.name ?? bankName ?? selectedMember)\nMonto: $ \(amount)\nConcepto: \(concept)\n"
           + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
```

### RegisterExpenseView.swift
Ruta: Alcancia/RegisterExpenseView.swift · Guía: style-guides/swift.md
Usa la palabra Monto en el formulario.

```diff
         }
-        TextField("Importe", text: $amount)
        TextField("Monto", text: $amount)
           .font(.title2.weight(.semibold))
       Text(
-        "Alcancía: \(destinationName)\nImporte: $ \(amount)\n"
        "Alcancía: \(destinationName)\nMonto: $ \(amount)\n"
           + "Descripción: \(expenseDescription)\n"
```

### GoalDetailExampleView.swift
Ruta: Alcancia/GoalDetailExampleView.swift · Guía: style-guides/swift.md
Presenta el video al completar una meta en el perfil del miembro y respeta Reducir movimiento.

```diff
import AVKit
 import SwiftUI
   @Environment(\.dismiss) private var dismiss
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
   @Environment(\.savingsGoalWorkspace) private var workspace
   @State private var showingCompleted = false
  @State private var showingCelebration = false
   @State private var saving = false
     }
    .sheet(isPresented: $showingCelebration, onDismiss: { dismiss() }) {
      GoalCelebrationView(message: completedExpense)
    }
     .sheet(item: $editingGoal, onDismiss: {
       completedExpense = confirmed
-        ? "Guardamos el gasto de \(MovementWorkspace.amount(goal.target, currency: goal.currency))."
        ? "Anotamos el gasto de \(MovementWorkspace.amount(goal.target, currency: goal.currency)). Si está pendiente, se sincronizará."
         : "El gasto y la meta se actualizarán cuando el administrador confirme la solicitud."
-      showingCompleted = true
      if confirmed && workspace?.administrator == false && !reduceMotion {
        showingCelebration = true
      } else {
        showingCompleted = true
      }
     } catch {
 }


private struct GoalCelebrationView: View {
  @Environment(\.dismiss) private var dismiss
  let message: String
  @State private var player: AVPlayer?

  var body: some View {
    VStack(spacing: 12) {
      if let player {
        VideoPlayer(player: player)
          .aspectRatio(9.0 / 16.0, contentMode: .fit)
      }
      Text("¡Lograste tu meta!").font(.title2.bold())
      Text(message).font(.subheadline).multilineTextAlignment(.center)
      Button("Continuar") { dismiss() }
        .buttonStyle(PrimaryActionButtonStyle())
    }
    .padding()
    .task {
      guard let url = Bundle.main.url(forResource: "celebracion-meta", withExtension: "mp4") else { return }
      let player = AVPlayer(url: url)
      self.player = player
      await player.seek(to: CMTime(seconds: 3.3, preferredTimescale: 600))
      player.play()
    }
    .onDisappear { player?.pause() }
  }
}
```

### MovementDetailView.swift
Ruta: Alcancia/MovementDetailView.swift · Guía: style-guides/swift.md
Actualiza la terminología visible.

```diff
         LabeledContent("Tipo", value: stored?.kind.rawValue ?? (credit ? "Depósito" : "Gasto"))
-        LabeledContent("Importe", value: amount)
+        LabeledContent("Monto", value: amount)
         LabeledContent("Descripción", value: title)
```

### EditMovementExampleView.swift
Ruta: Alcancia/EditMovementExampleView.swift · Guía: style-guides/swift.md
Actualiza la terminología visible.

```diff
       Section("Datos corregidos") {
-        LabeledContent("Importe") {
-          TextField("Importe", text: $amount)
+        LabeledContent("Monto") {
+          TextField("Monto", text: $amount)
             .multilineTextAlignment(.trailing)
```

### ReviewMovementView.swift
Ruta: Alcancia/ReviewMovementView.swift · Guía: style-guides/swift.md
Actualiza la terminología visible.

```diff
         LabeledContent("Alcancía", value: member)
-        LabeledContent("Importe", value: "$ \(amount)")
+        LabeledContent("Monto", value: "$ \(amount)")
         LabeledContent(detailLabel, value: detail)
```

## Video y comprobaciones

Ruta: Alcancia/Resources/celebracion-meta.mp4 · Recurso incluido en la app
El original se conserva también en design/assets/videos/celebracion-meta.mp4. La reproducción comienza después del segmento inicial de ejemplo. El botón Continuar cierra la celebración. La alternativa sin animación respeta la preferencia de accesibilidad.

Las pruebas automatizadas cubren reglas de movimientos, metas, permisos, notificaciones y rendimiento. Las experiencias visuales y el sonido requieren una prueba en iPhone antes de publicar.
