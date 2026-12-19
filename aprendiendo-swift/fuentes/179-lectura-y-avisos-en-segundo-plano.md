# Lectura y avisos en segundo plano

## Cambios solicitados y aplicados

El envío pendiente conserva su reintento automático. Si CloudKit avisa de
un cambio mientras la pantalla de Inicio aún no está cargada, 1.8.5
consulta el catálogo de la familia recordada y prepara los avisos nativos
a partir de los cambios confirmados.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilySharingStore.swift           Recibe las señales de CloudKit
|-- FamilyBackgroundUpdates.swift     Recupera la familia y consulta la nube
|-- FamilyBankCatalogView.swift         Confirma la lectura del catálogo
|-- FamilySystemNotifications.swift   Envía y deduplica avisos del catálogo
`-- LocalMovementWorkspaceView.swift   Usa el mismo envío cuando está abierto
```

## Mapa de archivos

El almacén conserva las señales de CloudKit. La tarea en segundo plano
consulta los datos de la sesión seleccionada, verifica que la cuenta
mantenga su acceso y deja intacta la copia que usa una pantalla activa.
El servicio de notificaciones reutiliza los identificadores de Inicio
para evitar banners duplicados.

### Procesar el aviso sin depender de la pantalla

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, condiciones explícitas

```diff
-      let ledgerChanged = await ledgerObserver?.refresh() ?? false
+      let ledgerChanged: Bool
+      if let ledgerObserver {
+        ledgerChanged = await ledgerObserver.refresh()
+      } else {
+        ledgerChanged = await FamilyBackgroundUpdates.refreshSelectedFamily()
+      }
```

El observador de la sesión continúa actualizando los datos cuando la vista
existe. La ruta de segundo plano consulta el catálogo confirmado y respeta
los permisos y preferencias al programar los avisos. iOS decide cuándo
ejecutar estas tareas y cuándo entregar las señales silenciosas.

## Verificación

En dos iPhone, guarda un depósito y deja el destinatario bloqueado, con la
app en segundo plano. Comprueba el aviso, el saldo al abrir y que volver a
sincronizar conserve una sola entrada. Repite con un gasto de miembro y
una meta habilitada.
