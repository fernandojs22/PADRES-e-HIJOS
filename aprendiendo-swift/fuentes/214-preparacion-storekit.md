# Preparación de StoreKit para administración

## Cambios solicitados y aplicados

Se preparó una capa para consultar los productos, verificar las transacciones
y restaurar compras. La configuración local propone una compra gratuita
de prueba y un desbloqueo de US$0.99.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  AdministratorPurchaseStore.swift   Consulta de productos y transacciones
Configuracion/
  Administrador-pruebas.storekit     Productos para pruebas locales
```

## Mapa y funcionamiento

Ruta: Alcancia/AdministratorPurchaseStore.swift · style-guides/swift.md · comprobar transacciones

La capa consulta los derechos actuales y verifica la transacción. Usa la
fecha original de compra para calcular la prueba. El entorno de pruebas
usa una hora y Production usa 60 días.

```swift
let duration: TimeInterval =
  transaction.environment == .production ? 60 * 24 * 60 * 60 : 60 * 60
let end = transaction.originalPurchaseDate.addingTimeInterval(duration)
```

## Pendientes de integración

Falta conectar la pantalla y el acceso por rol, validar el archivo local
en Xcode, configurar los productos en App Store Connect y comprobar la
compra, cancelación, vencimiento y restauración en dispositivos. La capa
todavía no controla la entrada a la familia.
