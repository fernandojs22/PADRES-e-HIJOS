# Texto grande en el carrusel y Metas

## Cambios solicitados y aplicados

En la versión 1.8.6, el carrusel y el filtro de Metas dan al texto el ancho
de la tarjeta cuando el sistema usa un tamaño de accesibilidad. Los tamaños
normales conservan la composición horizontal, los iconos y los colores.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- HomeView.swift                    Tarjeta personal del administrador
|-- FamilyBankCatalogView.swift       Tarjetas de Inicio del miembro
|-- SharedPiggyBankExampleView.swift  Tarjeta compartida del administrador
`-- SavingsGoalsView.swift            Filtro y lista de metas
Alcancia.xcodeproj/
`-- project.pbxproj                    Versión de Debug y Release
```

## Mapa de archivos

- `HomeView.swift` apila el avatar y el saldo de la tarjeta personal.
- `FamilyBankCatalogView.swift` apila las tarjetas del miembro y conserva
  el saldo en una línea.
- `SharedPiggyBankExampleView.swift` aplica la misma distribución a las
  compartidas y conserva su distintivo.
- `SavingsGoalsView.swift` coloca el selector debajo de su etiqueta.
- `project.pbxproj` identifica ambas configuraciones como 1.8.6.

## Tarjetas del carrusel

Ruta: Alcancia/HomeView.swift · Guía Swift, declaraciones y sangría

`dynamicTypeSize` refleja la preferencia de iOS. `AnyLayout` cambia
la distribución de las mismas vistas. En tamaños de accesibilidad,
el nombre y el saldo quedan debajo del avatar y el distintivo se
dibuja en la esquina sin reducir el ancho disponible para el texto.

```diff
-    HStack(alignment: .top, spacing: 12) {
+    let stacked = dynamicTypeSize.isAccessibilitySize
+    let layout = stacked
+      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
+      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
+    layout {
```

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, líneas y sangría

En el carrusel del miembro, el nombre puede ocupar más de dos líneas
si hace falta. El importe mantiene el ajuste en una sola línea.

```diff
-          Text(shared ? bank.displayName : "Dinero que tienes")
+          let title = Text(shared ? bank.displayName : "Dinero que tienes")
             .font(.headline)
-            .lineLimit(2, reservesSpace: true)
             .minimumScaleFactor(0.75)
+          if stacked {
+            title
+          } else {
+            title.lineLimit(2, reservesSpace: true)
+          }
```

Ruta: Alcancia/SharedPiggyBankExampleView.swift · Guía Swift, formato

La tarjeta compartida usa la distribución vertical en tamaños de
accesibilidad y permite que el nombre ocupe más de una línea.

```diff
-          .lineLimit(1)
+          .lineLimit(stacked ? nil : 1)
```

## Filtro de Metas

Ruta: Alcancia/SavingsGoalsView.swift · Guía Swift, formato y sangría

Con texto grande, la etiqueta y el selector van en filas distintas.
El selector puede ajustarse al ancho disponible y sigue anunciando
«Alcancía» y el valor seleccionado para VoiceOver.

```diff
-            Spacer()
+            if !stacked { Spacer() }
-            .fixedSize(horizontal: true, vertical: false)
+            .fixedSize(horizontal: !stacked, vertical: false)
```

## Verificación

En una prueba física, comprueba primero que el carrusel y el filtro
mantienen su presentación habitual. Con texto grande, verifica que
«Disponible» y «Alcancía» tengan espacio para leerse. Con VoiceOver,
comprueba el anuncio del saldo, los botones y el estado pendiente de
un movimiento que muestre el reloj.
