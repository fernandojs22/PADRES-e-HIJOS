# Reintento de la cola completa

## Cambios solicitados y aplicados

La corrección de Gasolina seguía pendiente porque 1.8.1 seleccionaba solo
movimientos directos del administrador. La versión 1.8.2 procesa toda la
cola persistente del catálogo del rol activo, tanto en una comprobación
manual como en un reintento que conceda iOS.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- AlcanciaApp.swift              Conecta la tarea de iOS con la cola
|-- FamilyBackgroundUpdates.swift  Recupera la familia y solicita reintentos
`-- FamilyBankCatalogView.swift    Procesa los cambios guardados
Alcancia.xcodeproj/
`-- project.pbxproj  Identifica Debug y Release como 1.8.2
```

## Mapa de archivos

Inicio y los formularios siguen guardando cambios en la cola por cuenta,
familia y rol. La tarea en segundo plano usa el mismo flujo que comprueba
los movimientos, correcciones, solicitudes de cotitular, metas, nombres,
mesadas y altas. CloudKit vuelve a comprobar cuenta, familia, generación
y permisos.

### Elegir la cola

Ruta: Alcancia/FamilyBackgroundUpdates.swift · Guía Swift, condiciones multilínea

```diff
-      guard let pending = try? cache.pendingChanges(), pending.contains(where: \.isMovement)
+      guard let pending = try? cache.pendingChanges(), !pending.isEmpty
```

El proceso de fondo lee una copia de la cola y la sesión activa limpia los
cambios ya confirmados. Esto conserva operaciones nuevas que se guarden
mientras corre el reintento. Los identificadores originales permiten
reconocer movimientos y correcciones ya publicados. Los fallos temporales
programan otra solicitud.

### Programar al guardar

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, una instrucción por línea

```diff
       try cache.savePendingChanges(updated)
       pending = updated
+      FamilyBackgroundUpdates.scheduleQueueRetry()
```

La programación ocurre después de persistir el cambio. El permiso de
segundo plano y la ejecución dependen de iOS. El cierre forzado conserva
la cola para reanudar al volver a abrir.

## Verificación

La prueba en dos iPhone debe incluir una corrección en una alcancía
compartida y un cambio de cada rol. Bloquea el iPhone de origen después
de guardar y verifica que el identificador aparezca una vez en el
historial cuando termine el reintento.
