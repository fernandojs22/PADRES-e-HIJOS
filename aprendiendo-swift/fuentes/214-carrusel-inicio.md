# Alcancías de cuatro en cuatro

## Cambio solicitado y aplicado

Con más de cuatro alcancías, los botones y la actividad bajaban demasiado.

- **Aplicado:** el Inicio infantil del administrador muestra cuatro por página y asoma la siguiente.
- **No cambiado:** el modo sencillo, el miembro, datos ni permisos.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  FamilyBankCatalogView.swift   Tarjetas del Inicio
  Design/
    DreamCards.swift            Tarjeta y cuadrícula
```

## Mapa de funciones

- **FamilyBankHomeCards.pages:** reparte las tarjetas en páginas de cuatro.
- **DreamBankCard:** cambia la etiqueta por su icono si no cabe.

## Un carrusel por páginas

Ruta: Alcancia/FamilyBankCatalogView.swift · style-guides/swift.md: nombres claros

`containerRelativeFrame` da a cada página un ancho un poco menor que la pantalla, y así asoma la siguiente. `scrollTargetBehavior` hace que el deslizamiento pare en una página.

```swift
ScrollView(.horizontal) {
  HStack { /* páginas */ }
    .scrollTargetLayout()
}
.scrollTargetBehavior(.viewAligned)
```

## Comprobaciones

- Capturas con siete alcancías de ejemplo en iPhone, iPad vertical y horizontal.
- Pruebas en ambos simuladores y compilación Release.
