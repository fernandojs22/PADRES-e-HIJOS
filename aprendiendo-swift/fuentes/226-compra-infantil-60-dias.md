# Pantalla de compra infantil y prueba de 60 días

## Cambios solicitados y aplicados

Se pidió un diseño infantil para la pantalla de compra, retirar de Release el enlace «Prueba de StoreKit» y activar ya la prueba de 60 días. Las reglas para reconocer una compra no cambiaron. La compilación 1.0.0 (10) se subió a App Store Connect el 1 de enero de 2027.

## Árbol del proyecto de Xcode

```text
Alcancia/
|-- AdministratorPurchaseStore.swift        # Duración única de 60 días
|-- AdministratorPurchaseGate.swift         # Control de acceso, separado
|-- AdministratorPurchaseScreen.swift       # Pantalla de compra infantil
|-- AdministratorPurchaseDiagnostics.swift  # Diagnóstico, solo en Debug
|-- ProfileExampleView.swift                # Enlace solo en Debug
|-- Classic/ClassicProfileExampleView.swift # Enlace solo en Debug
`-- Localizable.xcstrings                   # Textos en dos idiomas
AlcanciaTests/
`-- AdministratorPurchaseTests.swift        # Fechas de la prueba
Configuracion/
`-- Administrador-pruebas.storekit          # Nombre con 60 días
```

## La prueba dura 60 días en todos los entornos

Ruta: `Alcancia/AdministratorPurchaseStore.swift`. Regla: una función pequeña que se pueda probar. Antes la duración dependía del entorno: una hora en Sandbox. Ahora siempre se suman 60 días a la compra original.

```swift
static func trialEnd(purchased: Date) -> Date {
  purchased.addingTimeInterval(60 * 24 * 60 * 60)
}
```

Quien ya había agotado la prueba de una hora en TestFlight vuelve a tener acceso hasta cumplir 60 días desde su inicio.

## El diagnóstico no llega a Release

Ruta: `Alcancia/AdministratorPurchaseDiagnostics.swift`. Regla: no incluir en la app pública herramientas de prueba. `#if DEBUG` retira el código al compilar, no solo lo oculta. Se revisó el binario Release y no contiene esa pantalla ni el reembolso.

```swift
#if DEBUG
  Button { showingDiagnostics = true } label: {
    secondaryLabel("Prueba de StoreKit", systemImage: "checkmark.seal")
  }
#endif
```

## El diseño reutiliza las piezas infantiles

Ruta: `Alcancia/AdministratorPurchaseScreen.swift`. Regla: reutilizar componentes y usar los colores de `Palette`. `DreamEntryPage` coloca el paisaje arriba en iPhone y a la izquierda en iPad horizontal.

```swift
DreamEntryPage(title: Text("Administrar mi familia")) { height in
  scene(height: height)
} content: {
  offer
  benefits
  actions
  restore
}
```

- **Prueba disponible:** explica los 60 días y qué pasa al terminar.
- **Prueba vencida:** tarjeta rosada, datos guardados y desbloqueo como botón principal.
- **Precio:** lo entrega StoreKit y aparece solo en el botón «Desbloquear por».

## Pruebas y límites

Una prueba con fechas comprueba el acceso antes y después de los 60 días. La pantalla se revisó en el simulador en claro, oscuro, inglés, texto grande y iPad horizontal. El estado vencido se vio en una copia temporal que lo simulaba. En el iPad los productos no cargaron y los botones se revisaron con textos de ejemplo. Falta validar la compra y la restauración en TestFlight.
