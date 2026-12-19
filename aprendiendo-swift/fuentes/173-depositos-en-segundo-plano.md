# Depósitos en segundo plano

## Cambios solicitados y aplicados

Al guardar una mesada, el envío solicita tiempo adicional a iOS para
continuar al cambiar de app o bloquear el iPhone. El administrador
publica primero los movimientos que puede confirmar sin consultar
fotos e invitaciones. Una operación interrumpida queda en la cola.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBackgroundUpdates.swift   Solicita tiempo adicional a iOS
|-- FamilyBankCatalogView.swift     Conserva y publica la cola del catálogo
|-- FamilyBankCatalog.swift         Valida y guarda el movimiento en CloudKit
|-- FamilyLedgerSync.swift          Protege el envío del historial anterior
`-- LocalMovementWorkspaceView.swift   Enlaza el guardado con la sincronización
```

## Mapa de archivos

El catálogo conserva un único envío activo por sesión. UIKit concede
tiempo adicional y llama al manejador de expiración si se acaba. CloudKit
comprueba la generación, el destinatario y el saldo. El historial
anterior usa la misma protección al guardar un movimiento personal.

### Separar el envío del ciclo de la pantalla

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, modificadores y argumentos en líneas separadas

```diff
-          Task { await state.refresh(catalog, isActive: canAccess) }
+          state.synchronizeSavedMovement(catalog, isActive: canAccess)
```

El guardado local queda completado antes de pedir tiempo de ejecución.
Si ya se está actualizando el catálogo, esa tarea continúa y comprueba
la cola de nuevo si se guardó otro movimiento durante la actualización.

### Confirmar antes de retirar de la cola

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, argumentos de función multilínea

```swift
let updated = try await catalog.addMovement(
  id: change.id, to: bank, amount: amount, concept: concept, date: date,
  verifyRecipient: true)
```

Usar el identificador guardado permite reintentar si iOS interrumpe el
envío justo después de que CloudKit lo reciba. Las operaciones de una
misma alcancía conservan su orden. Desaparece el reloj al confirmar la
operación. El cierre forzado desde el selector de apps interrumpe la
ejecución y el siguiente intento recupera la cola.

## Verificación

Guardar una mesada en Release, bloquear el iPhone administrador y
comprobar el historial en el iPhone del miembro. La mesada debe
aparecer una sola vez antes de volver a abrir la app del administrador.
