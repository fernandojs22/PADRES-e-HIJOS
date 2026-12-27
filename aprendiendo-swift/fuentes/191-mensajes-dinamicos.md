# Traducción de mensajes dinámicos

## Cambios solicitados y aplicados

Se revisaron las 27 expresiones detectadas, se tradujeron confirmaciones y estados, y se añadieron pruebas para los perfiles y los datos variables. Los nombres y conceptos introducidos por la familia se conservan. Los mensajes de iOS o iCloud pueden mantener el idioma del sistema. Queda pendiente la revisión visual completa y de avisos reales en los iPhone.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                    Compilaciones Debug y Release
Alcancia/
  AppLanguage.swift                    Idioma y formato de mensajes
  Localizable.xcstrings                Textos en español e inglés
  AddMoneyView.swift                   Confirmación de depósitos
  RegisterExpenseView.swift            Confirmación de gastos
  CreatePiggyBankView.swift             Resumen de alcancía de ejemplo
  MovementDetailView.swift             Confirmación de corrección
  EditMovementExampleView.swift         Ejemplo de corrección
  FamilyAccessView.swift               Acceso y cierre de familia
  FamilyInvitationEmailView.swift       Mensaje del enlace compartido
  InvitationStatusView.swift            Estados de invitación
  InviteMemberView.swift                Invitación de ejemplo
  FamilyBankCatalogView.swift          Alcancías y día de mesada
  FamilyMemberCodesView.swift           Estados de miembros y PIN
  MemberExitPINView.swift               Comprobación del PIN
  FamilyBankNameView.swift              Mensajes de nombre de alcancía
  FamilyOnboardingView.swift            Mensajes del registro inicial
  FamilySystemNotifications.swift      Avisos nativos
  FamilyLedgerSync.swift               Estados de sincronización
  FamilySharingStore.swift             Estados de invitación
  FamilyBankCatalog.swift              Estados de fotos
  FamilyLedgerSyncView.swift           Pantalla de sincronización
  GoalDetailExampleView.swift          Confirmación de meta
  SavingsGoalsView.swift               Lista de metas
  HomeView.swift                        Títulos de Inicio
  RoleSelectionView.swift               Selección de roles de ejemplo
  SyncStatusExampleView.swift           Estados de sincronización de ejemplo
  ExpenseSharingTrial.swift             Resultados de prueba de acceso
  ExpenseSharingTrialView.swift         Pantalla de prueba de acceso
  ProfileExampleView.swift             Perfil de ambos roles
AlcanciaTests/AlcanciaTests.swift      Pruebas de ambos perfiles y textos
```

## Explicación de archivos

Los textos variables se construyen con claves que contienen `%@` o `%lld`. Los valores se pasan por separado: así un nombre como `100% Xavier` no se interpreta como una instrucción de formato. Los cambios en archivos existentes se muestran en rojo y verde.

### AddMoneyView.swift

Ruta: Alcancia/AddMoneyView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
     } message: {
-      Text(
-        "Alcancía: \(destinations.first { $0.id == selectedMember }?.name ?? bankName ?? selectedMember)\nMonto: $ \(amount)\nConcepto: \(concept)\n"
-          + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
-          + (isDemo ? "Es una demostración: no se guardó el depósito ni cambió el saldo."
+      Text(verbatim:
+        AppLanguage.format(
+          "Alcancía: %@\nMonto: $ %@\nConcepto: %@\nFecha: %@\n\n",
+          destinations.first { $0.id == selectedMember }?.name ?? bankName ?? selectedMember,
+          amount, concept,
+          date.formatted(.dateTime.year().month(.abbreviated).day().locale(AppLanguage.currentLocale)))
+          + AppLanguage.text(isDemo ? "Es una demostración: no se guardó el depósito ni cambió el saldo."
             : "El saldo se actualizó en este dispositivo.")
```

### RegisterExpenseView.swift

Ruta: Alcancia/RegisterExpenseView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
     } message: {
-      Text(
-        "Alcancía: \(destinationName)\nMonto: $ \(amount)\n"
-          + "Descripción: \(expenseDescription)\n"
-          + "Fecha: \(date.formatted(date: .abbreviated, time: .omitted))\n\n"
-          + (awaitsConfirmation ? "El saldo se actualizará si el administrador confirma el gasto."
+      Text(verbatim:
+        AppLanguage.format(
+          "Alcancía: %@\nMonto: $ %@\nDescripción: %@\nFecha: %@\n\n",
+          destinationName, amount, expenseDescription,
+          date.formatted(.dateTime.year().month(.abbreviated).day().locale(AppLanguage.currentLocale)))
+          + AppLanguage.text(awaitsConfirmation ? "El saldo se actualizará si el administrador confirma el gasto."
             : (isDemo ? "Es una demostración: no se guardó el gasto ni cambió el saldo."
```

### CreatePiggyBankView.swift

Ruta: Alcancia/CreatePiggyBankView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
   private var ownershipSummary: String {
-    guard shared else { return "Titular: " + owner }
+    guard shared else { return AppLanguage.format("Titular: %@", owner) }
     let names = [xavierSelected ? "Xavier" : nil, josefinaSelected ? "Josefina" : nil]
-    return "Integrantes: " + names.compactMap { $0 }.joined(separator: ", ")
+    return AppLanguage.format("Integrantes: %@", names.compactMap { $0 }.joined(separator: ", "))
   }
         )
-        if let issue { Text(issue).font(.footnote).foregroundStyle(.secondary) }
+        if let issue { Text(verbatim: AppLanguage.text(issue)).font(.footnote).foregroundStyle(.secondary) }
         if sharedCreation == nil {
     } message: {
-      Text(
-        "Nombre: \(name.trimmingCharacters(in: .whitespacesAndNewlines))\n"
-          + "Tipo: \(shared ? "Compartida" : "Propia")\n"
-          + "\(ownershipSummary)\n"
-          + "Símbolo: \(symbolName)\nMoneda: \(currency)\n"
-          + "Saldo inicial: $ \(openingAmount)\n\n"
-          + "Es una demostración: la alcancía no se guardó."
-      )
+      Text(verbatim: AppLanguage.format(
+        "Nombre: %@\nTipo: %@\n%@\nSímbolo: %@\nMoneda: %@\nSaldo inicial: $ %@\n\nEs una demostración: la alcancía no se guardó.",
+        name.trimmingCharacters(in: .whitespacesAndNewlines),
+        AppLanguage.text(shared ? "Compartida" : "Propia"), ownershipSummary,
+        AppLanguage.text(symbolName), AppLanguage.text(currency), openingAmount))
     }
```

### InvitationStatusView.swift

Ruta: Alcancia/InvitationStatusView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
     } message: {
-      Text(
-        "Se quitará la invitación de ejemplo de \(selectedInvitation?.name ?? "esta persona"). "
-          + "No se modifica ninguna invitación real."
-      )
+      Text(verbatim: AppLanguage.format(
+        "Se quitará la invitación de ejemplo de %@. No se modifica ninguna invitación real.",
+        selectedInvitation?.name ?? AppLanguage.text("esta persona")))
     }
         Text(name).font(.headline)
-        Text(status).font(.subheadline.weight(.semibold)).foregroundStyle(color)
-        Text(detail).font(.footnote).foregroundStyle(.secondary)
+        Text(verbatim: AppLanguage.text(status)).font(.subheadline.weight(.semibold)).foregroundStyle(color)
+        Text(verbatim: AppLanguage.text(detail)).font(.footnote).foregroundStyle(.secondary)
       }
```

### LocalMovementWorkspaceView.swift

Ruta: Alcancia/LocalMovementWorkspaceView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
           if family.isOwner {
-            Text(saved || rejected ? receipt.bankName : "Guardado en este iPhone · \(receipt.bankName)")
+            Text(verbatim: saved || rejected ? receipt.bankName
+              : AppLanguage.format("Guardado en este iPhone · %@", receipt.bankName))
               .font(.subheadline)
           } message: {
-            Text(
-              "Se borrarán los movimientos y las metas, incluso los gastos pendientes. "
-                + "Se eliminarán las alcancías compartidas y las personales volverán a cero. "
-                + "La familia y los miembros seguirán vinculados. El borrado es permanente."
-            )
+            Text("Se borrarán los movimientos y las metas, incluso los gastos pendientes. Se eliminarán las alcancías compartidas y las personales volverán a cero. La familia y los miembros seguirán vinculados. El borrado es permanente.")
           }
       } catch {
-        bankCatalogState.issue = "El apodo está pendiente de sincronizar. " + error.localizedDescription
+        bankCatalogState.issue = AppLanguage.text("El apodo está pendiente de sincronizar. ")
+          + error.localizedDescription
         return false
         if let cloudError = error as? CKError {
-          portraitStatus = "No se pudo enviar la foto. Código iCloud \(cloudError.code.rawValue)."
+          portraitStatus = AppLanguage.format(
+            "No se pudo enviar la foto. Código iCloud %lld.", cloudError.code.rawValue)
         } else {
-          portraitStatus = "No se pudo enviar la foto. \(error.localizedDescription)"
+          portraitStatus = AppLanguage.format("No se pudo enviar la foto. %@", error.localizedDescription)
         }
```

### FamilyAccessView.swift

Ruta: Alcancia/FamilyAccessView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
           } else {
-            Text(store.status)
+            Text(verbatim: AppLanguage.text(store.status))
           }
           } else {
-            Text(store.status)
+            Text(verbatim: AppLanguage.text(store.status))
           }
       } message: {
-        Text(
-          "Se archivará tu familia propia y se retirará el acceso a la familia y a sus alcancías. "
-            + "Podrás seguir entrando a las familias que te hayan invitado."
-        )
+        Text("Se archivará tu familia propia y se retirará el acceso a la familia y a sus alcancías. Podrás seguir entrando a las familias que te hayan invitado.")
       }
           .disabled(searching || store.isBusy || input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
-          if let message { Text(message).foregroundStyle(.secondary) }
+          if let message { Text(verbatim: AppLanguage.text(message)).foregroundStyle(.secondary) }
         } footer: {
             } else {
-              Text(store.status)
+              Text(verbatim: AppLanguage.text(store.status))
             }
```

### EditMovementExampleView.swift

Ruta: Alcancia/EditMovementExampleView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
         if let issue {
-          Text(issue).foregroundStyle(.red)
+          Text(verbatim: AppLanguage.text(issue)).foregroundStyle(.red)
         } else if save == nil {
     } message: {
-      Text(
-        "Original: \(originalAmount)\n"
-          + "Nuevo importe: \(credit ? "+" : "−") $ \(amount)\n"
-          + "\(credit ? "Concepto" : "Descripción"): "
-          + "\(description.trimmingCharacters(in: .whitespacesAndNewlines))\n\n"
-          + "Se conservaría el original y se registrarían movimientos para corregirlo. "
-          + "Es una demostración: no se guardó nada."
-      )
+      Text(verbatim: AppLanguage.format(
+        "Original: %@\nNuevo importe: %@ $ %@\n%@: %@\n\nSe conservaría el original y se registrarían movimientos para corregirlo. Es una demostración: no se guardó nada.",
+        originalAmount, credit ? "+" : "−", amount,
+        AppLanguage.text(credit ? "Concepto" : "Descripción"),
+        description.trimmingCharacters(in: .whitespacesAndNewlines)))
     }
```

### InviteMemberView.swift

Ruta: Alcancia/InviteMemberView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
     } message: {
-      Text(
-        "Invitación para \(memberName.trimmingCharacters(in: .whitespacesAndNewlines)).\n\n"
-          + "Esto es una demostración: no se envió ninguna invitación "
-          + "ni se vinculó ningún dispositivo."
-      )
+      Text(verbatim: AppLanguage.format(
+        "Invitación para %@.\n\nEsto es una demostración: no se envió ninguna invitación ni se vinculó ningún dispositivo.",
+        memberName.trimmingCharacters(in: .whitespacesAndNewlines)))
     }
```

### MovementDetailView.swift

Ruta: Alcancia/MovementDetailView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
     } message: {
-      Text(
-        "Para anular este movimiento de \(amount), se registraría una corrección "
-          + "de \(correctionAmount). El original permanecería en el historial.\n\n"
-          + (stored == nil ? "Es una demostración: no se eliminó ni se modificó nada."
-            : "El ajuste se guarda en este dispositivo.")
-      )
+      Text(verbatim:
+        AppLanguage.format(
+          "Para anular este movimiento de %@, se registraría una corrección de %@. El original permanecería en el historial.\n\n",
+          amount, correctionAmount)
+          + AppLanguage.text(stored == nil ? "Es una demostración: no se eliminó ni se modificó nada."
+            : "El ajuste se guarda en este dispositivo."))
     }
```

### FamilyBankCatalogView.swift

Ruta: Alcancia/FamilyBankCatalogView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
             blockedBanks.insert(change.bankID)
-            issue = "Cambio pendiente de revisión. " + error.localizedDescription
+            issue = AppLanguage.text("Cambio pendiente de revisión. ") + error.localizedDescription
           }
           blockedBanks.insert(change.bankID)
-          issue = "Cambio pendiente de revisión. " + error.localizedDescription
+          issue = AppLanguage.text("Cambio pendiente de revisión. ") + error.localizedDescription
         }
             .disabled(draft == nil || saving)
-            if let error { Text(error).foregroundStyle(.secondary) }
+            if let error { Text(verbatim: AppLanguage.text(error)).foregroundStyle(.secondary) }
           }
         if let status {
-          Text(status).font(.footnote).foregroundStyle(.secondary)
+          Text(verbatim: AppLanguage.text(status)).font(.footnote).foregroundStyle(.secondary)
         }
     static func weekdayName(_ day: Int) -> String {
-      let symbols = Calendar.current.weekdaySymbols
-      return symbols.indices.contains(day - 1) ? symbols[day - 1].capitalized : ""
+      var calendar = Calendar.current
+      calendar.locale = AppLanguage.currentLocale
+      let symbols = calendar.weekdaySymbols
+      return symbols.indices.contains(day - 1)
+        ? symbols[day - 1].capitalized(with: AppLanguage.currentLocale) : ""
     }
         }
-        if let error { Text(error).foregroundStyle(.secondary) }
+        if let error { Text(verbatim: AppLanguage.text(error)).foregroundStyle(.secondary) }
       }
```

### FamilyLedgerSyncView.swift

Ruta: Alcancia/FamilyLedgerSyncView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
           } else {
-            LabeledContent("Estado", value: sync.phase.title)
+            LabeledContent("Estado", value: AppLanguage.text(sync.phase.title))
           }
             }
-            if let detail = sync.detail { Text(detail).foregroundStyle(.secondary) }
+            if let detail = sync.detail { Text(verbatim: AppLanguage.text(detail)).foregroundStyle(.secondary) }
             if let count = sync.memberGoalCount {
           Section("Foto de perfil") {
-            Text(family.isOwner ? (catalogState.snapshot.portraitStatus ?? "Aún no se han comprobado las fotos.") : portraitStatus)
+            Text(verbatim: AppLanguage.text(
+              family.isOwner ? (catalogState.snapshot.portraitStatus ?? "Aún no se han comprobado las fotos.") : portraitStatus))
           }
             }
-            if let issue = catalogState.issue { Text(issue).foregroundStyle(.secondary) }
+            if let issue = catalogState.issue { Text(verbatim: AppLanguage.text(issue)).foregroundStyle(.secondary) }
             if catalogState.hasDiscardableChanges {
```

### FamilySystemNotifications.swift

Ruta: Alcancia/FamilySystemNotifications.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
           if working { ProgressView("Comprobando iCloud…") }
-          if let message { Text(message).foregroundStyle(.secondary) }
+          if let message { Text(verbatim: AppLanguage.text(message)).foregroundStyle(.secondary) }
           Section {
```

### FamilyMemberCodesView.swift

Ruta: Alcancia/FamilyMemberCodesView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
         if let status {
-          Section { Text(status) }
+          Section { Text(verbatim: AppLanguage.text(status)) }
         }
```

### MemberExitPINView.swift

Ruta: Alcancia/MemberExitPINView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
           if let status {
-            Text(status)
+            Text(verbatim: AppLanguage.text(status))
           }
         pin = ""
-        status = "No pudimos comprobar el código con iCloud. "
-          + "Revisa tu conexión y vuelve a intentar."
+        status = AppLanguage.text("No pudimos comprobar el código con iCloud. ")
+          + AppLanguage.text("Revisa tu conexión y vuelve a intentar.")
       }
```

### SavingsGoalsView.swift

Ruta: Alcancia/SavingsGoalsView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
   private func goalSection(_ title: String, goals: [SavingsGoal]) -> some View {
-    Text(title)
+    Text(verbatim: AppLanguage.text(title))
       .font(.title2.bold())
         ? "Todavía no hay metas en camino." : "Todavía no hay metas completadas."
-      Text(empty)
+      Text(verbatim: AppLanguage.text(empty))
         .foregroundStyle(.secondary)
```

### HomeView.swift

Ruta: Alcancia/HomeView.swift · style-guides/swift.md: nombres claros y mensajes precisos

El cambio localiza las etiquetas o confirmaciones sin traducir los datos personales guardados.

```diff
   let title: String
-  var body: some View { Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader) }
+  var body: some View {
+    Text(verbatim: AppLanguage.text(title)).font(.title2.bold()).accessibilityAddTraits(.isHeader)
+  }
 }
```

### Estados y avisos de iCloud

Ruta: Alcancia/FamilyLedgerSync.swift · style-guides/swift.md: conservar las reglas existentes

Se traduce el mensaje de estado y se deja que iCloud aporte su detalle cuando corresponda; la operación de sincronización no cambia.

```diff
-      return "\(step.rawValue). Vuelve a intentar."
+      return AppLanguage.format("%@. Vuelve a intentar.", AppLanguage.text(step.rawValue))
```

Ruta: Alcancia/FamilyBankCatalog.swift · style-guides/swift.md: nombres descriptivos

La cantidad de fotos es un número, por eso se usa `%lld` como marcador.

```diff
-        portraitStatus = "Fotos de miembros recibidas: \(photos.count)."
+        portraitStatus = AppLanguage.format("Fotos de miembros recibidas: %lld.", photos.count)
```

Ruta: Alcancia/FamilySharingStore.swift · style-guides/swift.md: mantener la lógica de acceso

Se conserva el código de CloudKit y se traduce la frase que lo acompaña.

```diff
-          return "iCloud no confirmó la operación. \(diagnosticStep) (CloudKit \(code.rawValue))."
+          return AppLanguage.format(
+            "iCloud no confirmó la operación. %@ (CloudKit %lld).",
+            AppLanguage.text(diagnosticStep), code.rawValue)
```

Ruta: Alcancia/RoleSelectionView.swift · style-guides/swift.md: mantener separados datos y etiquetas

Las etiquetas de ejemplo se traducen al mostrarse. Los nombres y conceptos
introducidos por la familia se siguen mostrando tal como fueron escritos.

```diff
-        Text(title).font(.headline)
+        Text(verbatim: AppLanguage.text(title)).font(.headline)
```

### Auditoría y pruebas

Ruta: tooling/audit_localization.py · style-guides: comprobaciones claras

La herramienta reconoce interpolaciones conocidas y las compara con el catálogo. Las expresiones desconocidas siguen apareciendo para revisión; una auditoría automática no garantiza que cada pantalla esté traducida.

Ruta: AlcanciaTests/AlcanciaTests.swift · style-guides/swift.md: probar comportamientos observables

Se verifican las etiquetas, el formato con nombres y cantidades y la presentación de ambos perfiles con español e inglés en el simulador. También se ejecutan las pruebas existentes de autorización.

## Límites

Los nombres, conceptos e historiales escritos por las personas no se traducen automáticamente. Los detalles proporcionados por iOS o iCloud pueden usar el idioma del sistema y los recordatorios ya programados pueden conservar el idioma anterior hasta reprogramarse. Las pruebas de simulador no sustituyen la comprobación visual en los iPhone.
