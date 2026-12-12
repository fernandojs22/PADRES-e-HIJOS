# Reabrir la alcancía durante una demora de iCloud

## Cambios solicitados y aplicados

Inicio conserva su copia guardada si el iPhone identifica la misma cuenta y CloudKit tarda en confirmar la membresía. La app reintenta automáticamente. Si falta verificar la identidad, explica que iCloud sigue pendiente y ofrece Reintentar.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyAccessView.swift         Conserva Inicio y gestiona los reintentos
|-- FamilySharingStore.swift       Clasifica fallos temporales de iCloud
`-- FamilySessionSelection.swift  Comprueba la identidad de la copia guardada
Pruebas/
`-- FamilySessionSelectionChecks.swift  Verifica la restauración local
```

## Mapa de archivos

La vista mantiene la identidad guardada al recibir un aviso de iCloud. El almacén puede aportar una comprobación de cuenta si la solicitud posterior de membresía falla de forma temporal. La selección protege la copia local contra accesos de otra cuenta.

## Conservar la comprobación de identidad

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, control de flujo

```diff
           localSessionAvailable = false
-          lastConfirmedFamilyIdentity = Data()
+          checkedLocalAccount = nil
```

La app reinicia la comprobación en memoria y conserva la referencia guardada para compararla con la identidad actual del dispositivo. Una discrepancia comprobada impide usar esa copia.

## Verificar la copia guardada

Ruta: Alcancia/FamilySessionSelection.swift · Guía Swift, guard

```swift
guard let accountKey, currentAccountKey == nil || currentAccountKey == accountKey
else { return false }
return deviceIdentityMatches ?? (checkedAccountKey == accountKey)
```

Una identidad local explícitamente distinta impide la reapertura. Si el identificador local no está disponible, se puede usar una comprobación de la misma cuenta en memoria. Los envíos remotos esperan la validación de la membresía.

## Verificación

La prueba local cubre identidad coincidente, cuenta distinta, identidad ausente y formato anterior. La prueba en el iPhone requiere provocar una demora real de iCloud al volver a Inicio.
