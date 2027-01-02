# Diagnóstico y reembolso de prueba de StoreKit

## Cambios solicitados y aplicados

Se pidió ver los datos de las compras de administración y poder repetir la prueba gratuita en Sandbox. «Prueba de StoreKit» ahora lista cada transacción del desbloqueo y de la prueba, y ofrece reembolsar las de Sandbox. Las reglas que conceden el acceso no cambiaron. El reembolso real en TestFlight está pendiente de validación.

## Árbol del proyecto de Xcode

```text
Alcancia/
|-- AdministratorPurchaseDiagnostics.swift # Datos y tarjetas de transacciones
|-- AdministratorPurchaseStore.swift       # Lectura y solicitud de reembolso
|-- AdministratorPurchaseView.swift        # Pantalla de prueba y control de acceso
`-- Localizable.xcstrings                  # Textos en español e inglés
AlcanciaTests/
`-- AdministratorPurchaseTests.swift       # Regla del botón de reembolso
```

## Cómo se determina el acceso

Ruta: `Alcancia/AdministratorPurchaseStore.swift`. Sin cambios: `refresh()` recorre `Transaction.currentEntitlements` y descarta toda transacción no verificada o con `revocationDate`, antes de distinguir entre desbloqueo y prueba. Por eso una prueba revocada tampoco da acceso ni cuenta como vencida.

## Datos mostrados

Ruta: `Alcancia/AdministratorPurchaseStore.swift`. Regla: mantener la lógica fuera de la vista. `loadDiagnostics()` lee `Transaction.all`, que incluye las revocadas, y marca las que siguen en `currentEntitlements`.

```swift
for await result in Transaction.all
where productIDs.contains(result.unsafePayloadValue.productID) {
  let diagnostic = AdministratorPurchaseDiagnostic(result, entitledIDs: entitledIDs)
  found[diagnostic.id] = diagnostic
}
```

## Reembolso solo en Sandbox

Ruta: `Alcancia/AdministratorPurchaseDiagnostics.swift`. Regla: comprobar el entorno de la transacción, no solo el de la app.

```swift
environment == .sandbox && isVerified && revocationDate == nil
```

Ruta: `Alcancia/AdministratorPurchaseView.swift`. Al reembolsar el desbloqueo, la app puede volver a la pantalla de compra. Esa pantalla abre el mismo diagnóstico en Debug y TestFlight.

```diff
+ if AdministratorPurchaseTestView.isAvailable {
+   Button { showingDiagnostics = true } label: {
+     DreamButtonLabel("Prueba de StoreKit", systemImage: "checkmark.seal", tone: .soft)
+   }
+ }
```

## Pruebas y límites

Una prueba automatizada comprueba que el botón no aparece para producción, Xcode, transacciones sin verificar o ya revocadas. Apple documenta que Sandbox aprueba el reembolso automáticamente. Hay reportes en sus foros de la hoja con «Cannot Connect» y de transacciones hermanas que siguen vigentes tras un reembolso; el diagnóstico permite verlas. Solo un iPhone con TestFlight puede confirmar el resultado.
