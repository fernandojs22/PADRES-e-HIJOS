# Confirmación de anulaciones en iCloud

## Cambios solicitados y aplicados

En Release 1.8.3 se observó una anulación de Gasolina con el reloj al
abrir la app. La versión 1.8.4 prioriza las anulaciones y ediciones del
historial junto con depósitos y gastos. El detalle espera la confirmación
o informa que el cambio continúa pendiente.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBankPendingChange.swift     Identifica escrituras del historial
|-- FamilyBankCatalog.swift           Guarda el reverso y sus metadatos
|-- FamilyBankCatalogView.swift       Consulta si iCloud confirmó la solicitud
|-- LocalMovementWorkspaceView.swift  Guarda la solicitud y evita duplicados
`-- MovementDetailView.swift          Indica el progreso o el estado pendiente
```

## Mapa de archivos

El catálogo usa la ruta de envío prioritaria y comprueba la sesión, la
generación y el destino. La interfaz observa el mismo identificador que se
guardó en la cola. Una edición o anulación ya procesada conserva el reverso
existente al reintentar.

### Seleccionar las escrituras prioritarias

Ruta: Alcancia/FamilyBankPendingChange.swift · Guía Swift, nombres descriptivos

```diff
-      if case .movement = action { return true }
-      return false
+      switch action {
+      case .movement, .correction: return true
+      default: return false
+      }
```

Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, condiciones y argumentos multilínea

```diff
-        Task { await synchronize() }
+        guard await bankCatalogState.confirmSavedCorrection(
+          change, catalog: bankCatalog, isActive: canQueueCatalogChanges)
+        else { throw CorrectionFailure.waitingForCloud }
```

La espera permite que el detalle muestre el avance sin depender de la
descarga completa del catálogo. Si vence, la cola conserva la solicitud
y el sistema puede reintentar. El segundo iPhone todavía debe consultar
el historial confirmado.

## Verificación

En Release, anular un movimiento en una alcancía compartida y verificar
que ambos historiales conserven un solo reverso. Repetir sin Internet
para comprobar que el detalle distingue el estado pendiente.
