# Confirmación del depósito en Release

## Cambios solicitados y aplicados

El administrador vuelve a la pantalla anterior al completar un depósito ficticio. Un aviso identifica la alcancía y distingue un cambio local pendiente de uno confirmado por iCloud.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- AddMoneyView.swift                Entrega el identificador del depósito
|-- LocalMovementWorkspaceView.swift  Calcula el estado en la sesión
|-- HomeView.swift                    Muestra el aviso al volver a Inicio
|-- FamilyBankCatalogView.swift       Muestra el aviso en el detalle correspondiente
`-- FamilyLedgerSync.swift            Recuerda los movimientos publicados
```

## Mapa de archivos

El formulario muestra el aviso solo después de guardar. La sesión no espera una lectura completa para salir del formulario. Reutiliza el identificador de la operación para comprobar su estado.

## Confirmar el movimiento exacto

Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, nombres descriptivos

```swift
let confirmed = sync.publishedMovementIDs.contains(receipt.id)
  || banks.contains { bank in bank.movements.contains { $0.id == receipt.id } }
```

La sesión consulta el último historial confirmado del catálogo y los identificadores de la alcancía vinculada. Mientras ninguno contenga el movimiento, el aviso indica que se guardó en el iPhone y queda pendiente de sincronizar.

## Salir del formulario

Ruta: Alcancia/AddMoneyView.swift · Guía Swift, nombres descriptivos

```diff
       } else {
+        let destination = destinations.first { $0.id == selectedMember }
+        showReceipt?(.init(
+          id: requestID, bankName: destination?.name ?? bankName ?? selectedMember,
+          bankID: destination?.id ?? bankID))
         dismiss()
       }
```

## Comprobación en Release

En el iPhone 15 Pro Max, el depósito ficticio de $1 desde Inicio actualizó el saldo de Papá de $0 a $1. El aviso pasó de pendiente a guardado y apareció una sola entrada de $1 en el historial de esa alcancía. Las pruebas locales verificaron la separación de los historiales. La prueba de aislamiento con dos familias reales queda en la validación del módulo 9.
