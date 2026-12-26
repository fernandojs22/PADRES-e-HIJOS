# Ajustes de metas, perfil y actividad

## Cambios solicitados y aplicados

La celebración utiliza el nuevo video en ambos roles y se cierra al terminar. La fecha opcional se elige con una rueda en la misma pantalla. Se mueve la invitación, el retiro de miembros y se agrega la fecha a la actividad reciente.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/              Proyecto y ajustes de compilación
Alcancia/                       Pantallas y lógica de la aplicación
  FamilyOnboardingView.swift    Fecha opcional del perfil
  FamilyBankCatalogView.swift   Carrusel y detalle de alcancías
  FamilyMemberCodesView.swift   Miembros, PIN y retiro
  HomeView.swift                Actividad reciente
  GoalDetailExampleView.swift   Finalización y video de meta
  Resources/                    Video de celebración
AlcanciaTests/                  Pruebas automatizadas
```

## Mapa y explicación de archivos

### FamilyOnboardingView.swift
Ruta: Alcancia/FamilyOnboardingView.swift · style-guides/swift.md: nombres claros y formato legible
Presenta la rueda de fecha en el formulario. Listo guarda la selección; Quitar fecha la deja opcional.

```diff
           selected = date ?? Calendar.current.startOfDay(for: .now)
-          showingPicker = true
-        }
-      }
-      .sheet(isPresented: $showingPicker) {
-        NavigationStack {
-          Form {
-            DatePicker("Fecha de nacimiento", selection: $selected, in: ...Date.now,
-                       displayedComponents: .date)
-            if date != nil {
-              Button("Quitar fecha", role: .destructive) {
-                date = nil
-                showingPicker = false
-              }
-            }
-          }
-          .navigationTitle("Fecha de nacimiento")
-          .toolbar {
-            ToolbarItem(placement: .cancellationAction) {
-              Button("Cancelar") { showingPicker = false }
-            }
-            ToolbarItem(placement: .confirmationAction) {
-              Button("Aplicar") {
-                date = selected
-                showingPicker = false
-              }
-            }
+          showingPicker.toggle()
+        }
+      }
+      if showingPicker {
+        DatePicker("Fecha de nacimiento", selection: $selected, in: ...Date.now,
+                   displayedComponents: .date)
+          .datePickerStyle(.wheel)
+          .labelsHidden()
+        Button("Listo") {
+          date = selected
+          showingPicker = false
+        }
+        if date != nil {
+          Button("Quitar fecha", role: .destructive) {
+            date = nil
+            showingPicker = false
           }
```

### FamilyBankCatalogView.swift
Ruta: Alcancia/FamilyBankCatalogView.swift · style-guides/swift.md: nombres claros y formato legible
Sitúa primero la invitación azul, con el 70 % de ancho de una tarjeta normal, y retira la acción de eliminar un miembro de la alcancía.

```diff
             HStack(spacing: 12) {
+              if showInvitation {
+                Button { inviting = true } label: {
+                  VStack(spacing: 10) {
+                    Image(systemName: "plus.circle.fill").font(.largeTitle)
+                    Text("Invitar a otra persona").font(.headline)
+                      .multilineTextAlignment(.center)
+                  }
+                  .foregroundStyle(.white)
+                  .frame(maxWidth: .infinity, minHeight: 144)
+                  .background(Color.blue, in: RoundedRectangle(cornerRadius: 24))
+                }
+                .buttonStyle(.plain)
+                .containerRelativeFrame(.horizontal) { width, _ in width * 0.588 }
+              }
               ForEach(ordered) { bank in
                   .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
-                if showInvitation && bank.id == state.snapshot.ownerBankID {
-                  Button { inviting = true } label: {
-                    VStack(spacing: 10) {
-                      Image(systemName: "plus.circle.fill").font(.largeTitle)
-                      Text("Invitar a un miembro").font(.headline)
-                    }
-                    .frame(maxWidth: .infinity, minHeight: 144)
-                    .background(Color.white, in: RoundedRectangle(cornerRadius: 24))
-                  }
-                  .buttonStyle(.plain)
-                  .containerRelativeFrame(.horizontal) { width, _ in width * 0.84 }
-                }
               }
     @State private var editingAllowance = false
-    @State private var memberToRemove: FamilySharingStore.ConfirmedMember?
     @State private var removing = false
         ContentUnavailableView("Alcancía no disponible", systemImage: "tray")
-      }
-    }
-
-    private func memberOwner(of bank: FamilyBank) -> FamilySharingStore.ConfirmedMember? {
-      guard catalog.family.isOwner, let owner = bank.personalOwner else { return nil }
-      return state.snapshot.members.first {
-        FamilyBankCatalog.memberKey($0.id, familyID: catalog.family.familyID) == owner
       }
           Label("Ver historial completo", systemImage: "clock.arrow.circlepath")
-        }
-        if let member = memberOwner(of: bank) {
-          Section {
-            Button("Retirar a \(member.name)", role: .destructive) {
-              memberToRemove = member
-            }
-            .disabled(removing || !canWrite()
-                      || state.pending.contains { $0.bankID == bankID })
-          }
         }
       }
-      .confirmationDialog(
-        "¿Retirar a este miembro?",
-        isPresented: Binding(get: { memberToRemove != nil }, set: { if !$0 { memberToRemove = nil } }),
-        presenting: memberToRemove
-      ) { member in
-        Button("Retirar miembro", role: .destructive) {
-          Task { await removeMember(member) }
-        }
-      } message: { member in
-        Text("Se eliminará la alcancía personal de \(member.name) y perderá acceso a la familia.")
-      }
       .alert("No se pudo completar la acción", isPresented: Binding(
         avatar
-      }
-    }
-
-    private func removeMember(_ member: FamilySharingStore.ConfirmedMember) async {
-      guard !removing else { return }
-      removing = true
-      defer { removing = false }
-      do {
-        try await state.remove(member, from: catalog, isActive: canWrite)
-        dismiss()
-        Task { await refresh() }
-      } catch {
-        removalError = error.localizedDescription
       }
```

### FamilyMemberCodesView.swift
Ruta: Alcancia/FamilyMemberCodesView.swift · style-guides/swift.md: nombres claros y formato legible
Mueve la acción a la ficha del miembro y conserva la confirmación y las comprobaciones de acceso y operaciones pendientes.

```diff
                 let key = FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)
-                FamilyMemberCodeView(store: store, family: family, member: member) {
+                FamilyMemberCodeView(
+                  store: store, family: family, member: member, catalog: catalog,
+                  state: state, canEdit: canEdit, onRemoved: { Task { await load() } }
+                ) {
                   if let bank = state.snapshot.banks.first(where: { $0.personalOwner == key }) {
     let member: FamilySharingStore.ConfirmedMember
+    let catalog: FamilyBankCatalog
+    let state: FamilyBankCatalogState
+    let canEdit: () -> Bool
+    let onRemoved: () -> Void
     @ViewBuilder let bankName: () -> BankName
     @State private var confirmation = ""
+    @State private var showingRemoval = false
     @State private var showingDisable = false
             .disabled(!MemberExitPIN.isValid(pin) || pin != confirmation)
+            removeMemberButton
             if enabled {
             }
+            removeMemberButton
           }
       .task { await load() }
+      .confirmationDialog("¿Retirar a este miembro?", isPresented: $showingRemoval) {
+        Button("Retirar miembro", role: .destructive) { Task { await removeMember() } }
+      } message: {
+        Text("Se eliminará la alcancía personal de \(member.name) y perderá acceso a la familia.")
+      }
       .alert("¿Desactivar el PIN?", isPresented: $showingDisable) {
 
    private var removeMemberButton: some View {
      Button("Retirar a \(member.name)", role: .destructive) { showingRemoval = true }
        .disabled(!canEdit() || state.pending.contains {
          $0.bankID == FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)
        })
    }
+
     private func load() async {
         status = "No pudimos consultar la protección. Vuelve a intentar."
+      }
+    }
+
    private func removeMember() async {
      guard !isWorking, canEdit() else { return }
      isWorking = true
      defer { isWorking = false }
      do {
        try await state.remove(member, from: catalog, isActive: canEdit)
        onRemoved()
        dismiss()
      } catch {
        status = error.localizedDescription
       }
```

### HomeView.swift
Ruta: Alcancia/HomeView.swift · style-guides/swift.md: nombres claros y formato legible
Agrega la fecha corta a los movimientos recientes de ambos roles.

```diff
               detail: showBank ? entry.bankName : entry.date.formatted(date: .abbreviated, time: .omitted),
-              amount: entry.amount, credit: entry.minorUnits > 0, isPending: entry.isPending)
+              amount: entry.amount, credit: entry.minorUnits > 0, isPending: entry.isPending,
+              date: entry.date)
             Image(systemName: "chevron.right")
   var isPending = false
+  var date: Date? = nil
+  private static let shortDate: DateFormatter = {
+    let formatter = DateFormatter()
+    formatter.locale = Locale(identifier: "es")
+    formatter.dateFormat = "dd-MMM-yy"
+    return formatter
+  }()
 
       Spacer(minLength: 4)
-      HStack(spacing: 4) {
-        if isPending { PendingMovementIcon() }
-        Text(amount).font(.headline).foregroundStyle(credit ? Palette.green : Palette.coral)
-          .multilineTextAlignment(.trailing)
+      VStack(alignment: .trailing, spacing: 3) {
+        HStack(spacing: 4) {
+          if isPending { PendingMovementIcon() }
+          Text(amount).font(.headline).foregroundStyle(credit ? Palette.green : Palette.coral)
+            .multilineTextAlignment(.trailing)
+        }
+        if let date {
+          Text(Self.shortDate.string(from: date).replacingOccurrences(of: ".", with: ""))
+            .font(.caption).foregroundStyle(.secondary)
+        }
       }
```

### GoalDetailExampleView.swift
Ruta: Alcancia/GoalDetailExampleView.swift · style-guides/swift.md: nombres claros y formato legible
Reproduce el nuevo video a pantalla completa para ambos roles y cierra al recibir el evento de finalización. Reducir movimiento conserva el aviso sin animación.

```diff
     }
-    .sheet(isPresented: $showingCelebration, onDismiss: { dismiss() }) {
-      GoalCelebrationView(message: completedExpense)
+    .fullScreenCover(isPresented: $showingCelebration, onDismiss: { dismiss() }) {
+      GoalCelebrationView()
     }
         : "El gasto y la meta se actualizarán cuando el administrador confirme la solicitud."
-      if confirmed && workspace?.administrator == false && !reduceMotion {
+      if confirmed && !reduceMotion {
         showingCelebration = true
   @Environment(\.dismiss) private var dismiss
-  let message: String
   @State private var player: AVPlayer?
   var body: some View {
-    VStack(spacing: 12) {
+    Group {
       if let player {
-        VideoPlayer(player: player)
-          .aspectRatio(9.0 / 16.0, contentMode: .fit)
-      }
-      Text("¡Lograste tu meta!").font(.title2.bold())
-      Text(message).font(.subheadline).multilineTextAlignment(.center)
-      Button("Continuar") { dismiss() }
-        .buttonStyle(PrimaryActionButtonStyle())
-    }
-    .padding()
+        FullScreenCelebrationPlayer(player: player)
+          .ignoresSafeArea()
+          .accessibilityLabel("Celebración de meta completada")
+      } else {
+        Color.black.ignoresSafeArea()
+      }
+    }
     .task {
-      guard let url = Bundle.main.url(forResource: "celebracion-meta", withExtension: "mp4") else { return }
+      guard let url = Bundle.main.url(forResource: "celebracion-meta", withExtension: "mp4") else {
+        dismiss()
+        return
+      }
       let player = AVPlayer(url: url)
       self.player = player
-      await player.seek(to: CMTime(seconds: 3.3, preferredTimescale: 600))
       player.play()
     }
+    .onReceive(
+      NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)
+    ) { notification in
+      guard let item = notification.object as? AVPlayerItem,
+        item === player?.currentItem else { return }
+      dismiss()
+    }
+    .onReceive(
+      NotificationCenter.default.publisher(for: .AVPlayerItemFailedToPlayToEndTime)
+    ) { notification in
+      guard let item = notification.object as? AVPlayerItem,
+        item === player?.currentItem else { return }
+      dismiss()
+    }
     .onDisappear { player?.pause() }
 }
+
private struct FullScreenCelebrationPlayer: UIViewRepresentable {
  let player: AVPlayer

  func makeUIView(context: Context) -> CelebrationPlayerView {
    let view = CelebrationPlayerView()
    view.playerLayer.videoGravity = .resizeAspectFill
    view.playerLayer.player = player
    return view
  }

  func updateUIView(_ view: CelebrationPlayerView, context: Context) {
    view.playerLayer.player = player
  }
}
+
private final class CelebrationPlayerView: UIView {
  override class var layerClass: AnyClass { AVPlayerLayer.self }
  var playerLayer: AVPlayerLayer { layer as! AVPlayerLayer }
}
```

## Compilación y recursos

Ruta: Alcancia.xcodeproj/project.pbxproj · configuración del proyecto
La versión continúa en 1.8.6 y el número de build avanza de 7 a 8 para distinguir esta corrección.

```diff
-CURRENT_PROJECT_VERSION = 7;
+CURRENT_PROJECT_VERSION = 8;
```

Ruta: Alcancia/Resources/celebracion-meta.mp4 · recurso audiovisual
Se conserva una copia en design/assets/videos/. El video proporcionado se reproduce completo; iOS notifica su final para cerrar la pantalla. La revisión visual y del sonido en dispositivos reales sigue pendiente.

## Verificación

Debug y Release compilaron. La repetición final pasó 15 pruebas de Xcode; también pasaron 13 pruebas de autorización. La apariencia, el video y CloudKit entre cuentas requieren dispositivos reales.
