# 131 · Eliminar una alcancía compartida

## Cambios solicitados y aplicados

El administrador puede eliminar una alcancía compartida desde su detalle,
con una confirmación que indica qué datos se borran.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilyBankCatalogView.swift   Confirmación y actualización de la lista
    FamilyBankCatalog.swift       Autorización y eliminación en CloudKit
```

## Mapa de archivos

La vista bloquea la eliminación mientras queden cambios sin sincronizar.
El catálogo vuelve a verificar la sesión y comprueba que la alcancía
sea compartida antes de eliminar su zona privada.

## Proteger la operación

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, Control Flow Statements

```swift
guard bank.id == bankID, bank.personalOwner == nil else { throw Failure.invalidAccess }
_ = try await verifySession()
try await deleteZone(zone)
```

Eliminar la zona retira el acceso al historial y las metas de esa
alcancía. La actualización normal limpia los enlaces de acceso
obsoletos y actualiza la lista de los miembros.

## Prueba de aceptación

Crear una alcancía de prueba, sincronizarla en ambos iPhone y eliminarla
desde el administrador. Tras refrescar como miembro, confirmar que ya no
aparezca y que la alcancía personal siga disponible.
