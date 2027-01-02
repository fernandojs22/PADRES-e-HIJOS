# Pantallas de acceso y prueba de StoreKit

## Cambios solicitados y aplicados

Se adaptaron las pantallas de prueba y desbloqueo a los colores, tarjetas, cofre y botones de Cofre de Sueños, conservando compra, restauración y gestión de acceso. La pantalla de diagnóstico está disponible en Debug y TestFlight, y oculta en la distribución pública. La validación visual en dispositivos queda pendiente.

## Árbol del proyecto de Xcode

```text
Alcancia/
|-- AdministratorPurchaseView.swift   # Presentación, acciones y visibilidad
|-- AdministratorPurchaseStore.swift  # Estado y transacciones verificadas
|-- Localizable.xcstrings            # Textos en español e inglés
`-- Design/DreamTheme.swift          # Botones, colores y tarjetas compartidas
AlcanciaTests/
`-- AdministratorPurchaseTests.swift # Pruebas de acceso y diagnóstico
```

## Presentación y acciones

Ruta: `Alcancia/AdministratorPurchaseView.swift`. Regla: reutilizar los componentes accesibles y adaptables a modo oscuro; mantener la confirmación de compra a cargo de Apple.

```diff
- Button("Restaurar compra") { Task { await purchases.restore() } }
+ Button { Task { await purchases.restore() } } label: {
+   DreamButtonLabel("Restaurar compra", systemImage: "arrow.clockwise", tone: .white)
+ }
```

El precio mostrado sigue procediendo de StoreKit; no se introduce una cantidad fija en la app. Los textos se mantienen localizados en español e inglés.

## Visibilidad del diagnóstico

Ruta: `Alcancia/AdministratorPurchaseView.swift`. Regla: permitir el diagnóstico en Debug y Sandbox sin mostrarlo en la versión pública.

```diff
- Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
+ diagnosticsVisible(isDebug: false, receiptName: Bundle.main.appStoreReceiptURL?.lastPathComponent)
```

Ruta: `AlcanciaTests/AdministratorPurchaseTests.swift`. La prueba verifica recibo público, recibo ausente, Sandbox y Debug. La compilación y las pruebas automatizadas no sustituyen la revisión visual en iPhone y iPad.
