# Invitaciones en la pestaña Alcancías

## Cambios solicitados y aplicados

El botón Ver invitaciones queda debajo de Agregar alcancía. Su pantalla reutiliza el diseño de la demostración y consulta los estados de la familia real. El administrador cancela una invitación pendiente al deslizar la fila y confirmar. El listado y sus acciones pasan de Administrar familia a Alcancías.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBankCatalogView.swift  Abre las invitaciones de la familia activa
|-- HomeView.swift               Reutiliza el botón en la demostración
|-- InvitationStatusView.swift   Presenta estados, iconos y acción de cancelar
|-- FamilySharingStore.swift     Consulta y actualiza los participantes en iCloud
`-- FamilyAccessView.swift       Conserva la gestión de la familia y los miembros
```

## Mapa de archivos

El enlace, el encabezado y las filas mantienen el estilo de la demostración. El listado real recibe la familia seleccionada y vuelve a leer la compartición privada al abrirse o deslizar hacia abajo.

## Cancelar una invitación pendiente

Ruta: Alcancia/InvitationStatusView.swift · Guía Swift, control de flujo

```swift
.swipeActions(edge: .trailing, allowsFullSwipe: false) {
  if participant.status == .pending, !store.isBusy,
    participant.recipient != nil || pendingCount == 1 || participant.isOneTimeLink
  {
    Button("Eliminar", systemImage: "trash", role: .destructive) {
      toCancel = participant
    }
  }
}
```

El gesto muestra una confirmación. El almacén verifica que el destinatario aún esté pendiente y actualiza la compartición solo si la versión del servidor sigue vigente. Retirar una membresía aceptada se realiza por separado.

## Guardar el cambio en iCloud

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, llamadas con varios argumentos

```diff
-            _ = try await database.save(share)
+            let result = try await database.modifyRecords(
+              saving: [share], deleting: [], savePolicy: .ifServerRecordUnchanged, atomically: true)
+            guard let saved = result.saveResults[share.recordID] else { throw Failure.invalidShare }
+            _ = try saved.get()
```

La versión del registro evita sobrescribir una aceptación que se produzca durante la cancelación. La pantalla vuelve a mostrar los datos confirmados por iCloud.
