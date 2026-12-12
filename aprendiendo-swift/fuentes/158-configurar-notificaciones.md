# Configurar notificaciones

## Cambios solicitados y aplicados

Mi perfil abre una pantalla con interruptores de Administrador y Miembro y un botón para abrir Configuración de iOS. El administrador decide por familia qué avisos se envían. El permiso de banners se gestiona en cada iPhone.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilySystemNotifications.swift   Interruptores y entrega de avisos
|-- FamilySharingStore.swift          Guarda preferencias privadas en CloudKit
`-- LocalMovementWorkspaceView.swift  Aplica las preferencias al sincronizar
```

## Mapa de archivos

El registro de familia guarda los eventos desactivados. Los registros anteriores conservan los avisos activos. El miembro lee sus preferencias con el acceso de solo lectura de la familia.

## Guardar un interruptor

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, nombres descriptivos y guardas

```swift
preferences.set(enabled, for: event)
record["notificationPreferences"] = try JSONEncoder().encode(preferences)
try await Self.saveLedgerState(record, in: database)
guard revision == accountRevision else { throw Failure.accountChanged }
notificationSettings[family.familyID] = preferences
```

CloudKit comprueba que el registro siga vigente antes de aplicar la escritura. La interfaz muestra el cambio cuando el servidor confirma el guardado.

## Aplicar la preferencia al enviar un aviso

Ruta: Alcancia/FamilySystemNotifications.swift · Guía Swift, control de flujo

```swift
guard isEnabled() else {
  UserDefaults.standard.set(true, forKey: receiptKey)
  return reportExisting
}
```

Si el evento se procesa con el interruptor apagado, queda marcado para evitar que se anuncie más tarde. La mesada se quita de las notificaciones programadas cuando se sincroniza el cambio.

## Comprobación

Apagar Depósito recibido, guardar un depósito y actualizar el iPhone del miembro. Activar el interruptor, sincronizar y guardar otro depósito para comprobar que solo llegue el aviso nuevo.
