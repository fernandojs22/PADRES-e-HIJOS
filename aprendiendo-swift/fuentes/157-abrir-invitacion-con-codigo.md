# Abrir una invitación con código

## Cambios solicitados y aplicados

Conservar **Tengo una invitación** en Bienvenida para que el invitado pueda buscar una invitación pegando el código o el enlace de iCloud. El administrador comparte ambos en el mismo mensaje cuando el formato permite extraer el código.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- WelcomePreviewView.swift         Abre la búsqueda
|-- FamilyAccessView.swift           Presenta el campo y la confirmación
|-- FamilyInvitationEmailView.swift  Comparte el enlace y su código
`-- FamilySharingStore.swift         Consulta y valida la invitación
```

## Mapa de archivos

El código es la parte del enlace que identifica la compartición. La app lo convierte en una dirección de iCloud y usa la misma confirmación que al abrir un enlace desde Mensajes. Recuperar acceso sigue consultando membresías que ya se aceptaron.

## Abrir la búsqueda desde Bienvenida

Ruta: Alcancia/WelcomePreviewView.swift · Guía Swift, nombres descriptivos

```diff
-                FamilyAccessView(
-                  store: sharing, mode: .invitation, onFamilySelected: onFamilySelected)
+                FamilyInvitationLookupView(store: sharing)
```

## Resolver el enlace y verificar el acceso

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, guardas

```swift
let revision = accountRevision
let results = try await container.shareMetadatas(for: [url])
guard let metadata = try results[url]?.get() else { throw Failure.invitationUnavailable }
try Task.checkCancellation()
guard revision == accountRevision else { throw Failure.accountChanged }
try validateInvitation(metadata)
receive(metadata)
```

La búsqueda comprueba el contenedor, la zona de familia y el permiso privado de solo lectura. El invitado todavía debe tocar **Unirme a la familia**. Desde el administrador, la invitación sigue visible en **Alcancías > Ver invitaciones**.

## Comprobación

Compartir una invitación privada con una cuenta distinta y usar el código desde Bienvenida. Confirmar el ingreso y comprobar que la fila pasa de pendiente a aceptada. Probar también un enlace completo y una cuenta que no recibió la invitación.
