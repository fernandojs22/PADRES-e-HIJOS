# Entrada y pantalla de compra del administrador

## Cambios solicitados y aplicados

Se pidió que la compra aparezca solo al pulsar «Comenzar como administrador» y comprobar que no hay acceso, y que con acceso la app siga al Inicio. También que el cuadro diga 60 días, que no repita el precio y que los botones de restaurar y comprobar sean uno solo. La duración real no cambió: una hora en Sandbox y 60 días en producción.

## Árbol del proyecto de Xcode

```text
Alcancia/
|-- AdministratorPurchaseStore.swift  # Restaurar y volver a comprobar
|-- AdministratorPurchaseView.swift   # Control de acceso y pantalla de compra
|-- FamilyAccessView.swift            # Entrada automática y Recuperar acceso
`-- Localizable.xcstrings             # Mensaje sin compra en dos idiomas
AlcanciaTests/
`-- AdministratorPurchaseTests.swift  # Restauración y familia automática
```

## La compra solo aparece al pedirla

Ruta: `Alcancia/FamilyAccessView.swift`. Regla: un solo lugar decide el acceso. El control acepta una vista para cuando no hay acceso. Al abrir la app con una familia recordada muestra Bienvenida, sin olvidar la familia.

```diff
- AdministratorPurchaseGate(onExit: returnToWelcome) {
+ AdministratorPurchaseGate(noAccess: {
+   AnyView(NavigationStack {
+     WelcomePreviewView(sharing: store, onFamilySelected: open)
+   })
+ }) {
```

## Con acceso se abre el Inicio

Ruta: `Alcancia/FamilyAccessView.swift`. Regla: funciones pequeñas que se puedan probar. La app consulta iCloud una vez y solo abre la familia si la cuenta quedó confirmada y es dueña de exactamente una.

```swift
let owned = memberships.filter(\.isOwner)
return isConfirmed && owned.count == 1 ? owned.first : nil
```

En «Recuperar acceso», elegir la familia propia sin compra lleva a la pantalla de compra. Una familia invitada entra gratis, como antes.

## Un solo botón para restaurar

Ruta: `Alcancia/AdministratorPurchaseStore.swift`. Regla: no ocultar errores. El botón sincroniza con Apple, vuelve a leer los derechos y recarga los productos aunque la sincronización falle. Solo se ejecuta al pulsarlo, porque Apple puede pedir la contraseña.

```swift
static func restoreResult(syncError: String?, hasAccess: Bool) -> String? {
  if let syncError { return syncError }
  return hasAccess ? nil : "No encontramos una compra para restaurar."
}
```

## Pruebas y límites

Dos pruebas nuevas cubren el mensaje de restauración y la apertura automática. En el simulador se vieron la pantalla en español e inglés y la cancelación al restaurar. La entrada con acceso se vio en una copia temporal que simulaba la familia y la compra. Falta validar en TestFlight la compra, la restauración y la entrada con una familia real de iCloud.
