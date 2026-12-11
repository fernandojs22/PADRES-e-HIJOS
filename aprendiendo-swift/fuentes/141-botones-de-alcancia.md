# Botones de acción en las alcancías

## Cambios solicitados y aplicados

Los detalles usan el mismo botón morado para poner dinero y el mismo botón coral para anotar un gasto que el Inicio del administrador. Cada rol conserva las acciones que ya tenía disponibles.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- HomeView.swift                     Define la etiqueta visual común de Inicio
|-- FamilyBankCatalogView.swift         Aplica el estilo a las alcancías reales
|-- PiggyBankDetailView.swift           Aplica el estilo a la alcancía vinculada
`-- SharedPiggyBankExampleView.swift   Aplica el estilo a la demostración
```

## Mapa de archivos del proyecto

Inicio define los colores, los iconos y la tipografía. Cada detalle reutiliza la etiqueta y mantiene su propio destino de navegación.

## Reutilizar el estilo de Inicio

Ruta: Alcancia/HomeView.swift · Guía Swift, declaraciones de tipos

```swift
enum MovementActionLabel: View {
  case deposit
  case expense
  // El cuerpo selecciona el texto, el icono y el color del botón.
}
```

## Mantener el formulario de destino

Ruta: Alcancia/PiggyBankDetailView.swift · Guía Swift, trailing closures

```diff
-          NavigationLink("Poner dinero") {
+          NavigationLink {
             AddMoneyView(bankName: "Mi alcancía", submit: cotitularDeposit)
+          } label: {
+            MovementActionLabel.deposit
           }
+          .buttonStyle(.plain)
+          .listRowBackground(Color.clear)
```

SwiftUI sigue abriendo el mismo formulario. La etiqueta ocupa el ancho disponible y el fondo transparente de la fila deja visibles los colores del botón.
