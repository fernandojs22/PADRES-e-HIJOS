# Verificación de la foto compartida

## Cambios solicitados y aplicados

En la pantalla duplicada, elegir una foto para Meta Quest 3 devolvió un aviso genérico de acceso. El guardado ahora usa la comprobación de propietario de la alcancía y verifica la autoría con los metadatos del registro de CloudKit.

## Estructura visual del proyecto Xcode

```text
Alcancia/
`-- FamilyBankCatalog.swift  Guarda la miniatura y valida su autoría
```

## Mapa de archivos

El catálogo comprueba la sesión y la zona privada antes de escribir. Al leer como miembro, contrasta el autor con el propietario de la zona ya autorizada. Al leer desde la base privada del administrador, reconoce también el nombre que CloudKit reserva para el usuario actual.

## Verificar el acceso

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, guardas y manejo de errores

```diff
-      let author = try await verifySession()
-      let share = try await ownedSharedBankShare(for: bankID)
-      guard share.owner.userIdentity.userRecordID == author else { throw Failure.invalidAccess }
+      let author: CKRecord.ID
+      do {
+        author = try await verifySession()
+        _ = try await ownedSharedBankShare(for: bankID)
+      } catch {
+        throw PortraitAccessFailure(step: "Comprobación de la alcancía compartida", underlying: error)
+      }
```

La sesión validada aporta la identidad de la cuenta. La zona privada aporta el permiso de propietario. Para confirmar la escritura, la app comprueba el creador y el último editor. Si falta información en la respuesta del guardado, vuelve a consultar el registro.

## Comprobación en iPhone

Elegir una foto desde el avatar de Meta Quest 3. Verificar que se muestre al terminar. En un iPhone autorizado, actualizar Inicio y abrir esa alcancía. Si aparece un aviso, conservar el texto que indica el paso que falló.
