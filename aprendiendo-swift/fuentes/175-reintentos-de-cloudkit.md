# Reintentos de movimientos en CloudKit

## Cambios solicitados y aplicados

El retiro de prueba de Gasolina permaneció pendiente tras un fallo de
conexión de CloudKit. Una comprobación manual vació la cola. La versión
1.8.1 reintenta automáticamente cuando puede seguir ejecutándose y solicita
a iOS una nueva oportunidad en segundo plano.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- AlcanciaApp.swift           Registra la tarea de actualización
|-- FamilyBackgroundUpdates.swift  Programa y procesa el reintento
|-- FamilyBankCatalog.swift      Publica con permisos e identificador estable
|-- FamilyBankCatalogView.swift  Administra el envío activo y su estado
`-- FamilyBankPendingChange.swift  Identifica los movimientos pendientes
Configuracion/
`-- CloudKit.plist              Declara la tarea y el modo de segundo plano
```

## Mapa de archivos

El catálogo sigue siendo el punto que verifica cuenta, familia, destino,
generación y saldo. La tarea de iOS lee la misma cola y reutiliza el
identificador persistido. La sesión activa concilia la confirmación y
retira el movimiento local pendiente.

### Solicitar otra oportunidad

Ruta: Alcancia/FamilyBackgroundUpdates.swift · Guía Swift, nombres descriptivos

```swift
let request = BGAppRefreshTaskRequest(identifier: movementRetryID)
request.earliestBeginDate = .now.addingTimeInterval(seconds)
try? BGTaskScheduler.shared.submit(request)
```

La fecha es el primer momento elegible. iOS decide cuándo ejecutar
la tarea. Si la conexión falla en una actualización activa, la app
vuelve a intentar con pausas de 2 y 5 segundos.

Ruta: Alcancia/AlcanciaApp.swift · Guía Swift, modificadores en líneas separadas

```diff
+    .backgroundTask(.appRefresh(FamilyBackgroundUpdates.movementRetryID)) {
+      await FamilyBackgroundUpdates.retryOwnerMovements()
+    }
```

## Verificación

La comprobación manual confirmó la salida del retiro de Gasolina. Con la
compilación nueva falta reproducir una caída temporal y verificar desde
el iPhone miembro que el identificador aparezca una vez sin reabrir la app
del administrador. Tras un cierre forzado, la cola se reanuda al abrir.
