# Carga y cancelación de invitaciones

## Cambios solicitados y aplicados

Abrir la lista desde Alcancías con la última lectura disponible de la familia e iniciar una consulta específica de iCloud. Tras cancelar, mantener el destinatario en una fila gris con una X. Una invitación posterior al mismo correo tiene otra fila, primero pendiente y luego aceptada.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- InvitationStatusView.swift  Muestra la lista y las acciones
`-- FamilySharingStore.swift     Lee CloudKit y conserva cancelaciones
```

## Mapa de archivos

La vista muestra los datos disponibles y solicita actualizar únicamente las invitaciones. El almacén valida al propietario y consulta en paralelo la cuenta, la familia y la compartición privada.

Ruta: Alcancia/InvitationStatusView.swift · Guía Swift, nombres descriptivos y guardas

```diff
-      await store.refresh()
+      let updated = await store.refreshInvitations(in: family)
+      guard !Task.isCancelled, canView else { return }
+      summary = updated
```

## Mostrar una cancelación confirmada

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, nombres descriptivos y guardas

```swift
guard let saved = try result.saveResults[share.recordID]?.get() as? CKShare,
  revision == self.accountRevision
else { throw Failure.invalidShare }

let key = self.cancelledInvitationsKey(for: family, accountKey: accountLedgerKey)
var cancelled = UserDefaults.standard.dictionary(forKey: key) as? [String: String] ?? [:]
cancelled["cancelled-\(UUID().uuidString)"] = invitation.title
UserDefaults.standard.set(cancelled, forKey: key)
```

Después de confirmar la eliminación en iCloud, el iPhone guarda la etiqueta del destinatario y un identificador local por cancelación. La clave de almacenamiento separa cada cuenta y familia. Los estados pendientes y aceptados proceden de CloudKit. Una cancelación hecha con la versión anterior puede haber quedado sin datos para reconstruir la fila.

## Comprobación

Abrir Ver invitaciones, cancelar una fila pendiente y volver a abrir la lista. Debe conservarse la fila gris. Volver a invitar al mismo destinatario debe crear otra fila, naranja mientras esté pendiente y verde tras la aceptación.
