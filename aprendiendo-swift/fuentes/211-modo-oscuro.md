# Modo oscuro en los dos diseños

## Cambios solicitados y aplicados

La app sigue la apariencia clara u oscura del sistema para el administrador y el miembro, en el diseño infantil y en el modo sencillo. La apariencia clara conserva sus colores.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  AlcanciaApp.swift               Ya no obliga la apariencia clara
  Design/DreamTheme.swift         Paleta infantil con dos valores por color
  Design/DreamLandscape.swift     Paisaje de noche con luna
  Design/DreamArtwork.swift       Borde claro para los emojis oscuros
  Design/HomeNavigation.swift     Borde de la barra inferior
  Classic/ClassicHomeView.swift   Paleta e interruptores del modo sencillo
AlcanciaTests/
  DarkAppearanceTests.swift       Mide el contraste de los colores
```

## Un color con dos valores

Ruta: Alcancia/Design/DreamTheme.swift · style-guides/swift.md · reutilización

El sistema pide el color y la función responde según la apariencia. Las pantallas no preguntan si es de noche.

```swift
init(light: UInt32, dark: UInt32) {
  self.init(uiColor: UIColor { traits in
    UIColor(Color(hex: traits.userInterfaceStyle == .dark ? dark : light))
  })
}
```

## Texto y relleno no son el mismo color

Ruta: Alcancia/Design/DreamTheme.swift · style-guides/swift.md · nombres claros

De noche el texto se aclara, pero un botón con letras blancas necesita seguir oscuro. Por eso hay colores de relleno separados.

```diff
- case .ink: Palette.ink
- case .blue: Palette.blue
+ case .ink: Palette.inkFill
+ case .blue: Palette.blueFill
```

## Paisaje nocturno

Ruta: Alcancia/Design/DreamLandscape.swift · style-guides/swift.md · sin imágenes nuevas

El mismo dibujo oscurece sus colores y el sol pasa a ser luna. No se añaden imágenes a la app.

## Verificación

Debug y Release compilaron. Pasaron 42 pruebas de Xcode en cada simulador y 13 de autorización. Las pruebas nuevas exigen un contraste mínimo de 4.5 a 1 en los textos y botones principales. Se revisaron 20 pantallas en iPhone y las mismas en iPad, en vertical y con datos de ejemplo.

Con la familia de prueba se revisaron, como administrador en el iPad, Inicio, perfil, familia, miembros, alcancías e invitaciones. Inicio también se vio en horizontal y con textos grandes. Allí se corrigió la sección elegida del menú lateral, que casi no se distinguía.

Falta probar al miembro con una familia vinculada y los dispositivos reales. El texto de ayuda dentro de los campos usa el gris del sistema, que es tenue en ambas apariencias.
