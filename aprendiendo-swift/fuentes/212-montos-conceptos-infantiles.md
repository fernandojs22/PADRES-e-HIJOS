# Montos rápidos y conceptos con diseño infantil

## Cambio solicitado y aplicado

Dos pantallas del perfil del administrador seguían como formularios antiguos.

- **Aplicado:** ambas usan el diseño infantil, en claro y oscuro. Para quitar un concepto hay una papelera con confirmación.
- **No cambiado:** lo que se guarda, permisos, iCloud ni el modo sencillo.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  FamilyQuickAmounts.swift          Montos rápidos
  DepositConceptPicker.swift        Conceptos de depósito
  Classic/
    ClassicFamilyQuickAmountsEditor.swift   Copia anterior
```

## Mapa de funciones

- **FamilyQuickAmountsEditor:** edita las tres listas de montos.
- **DepositConceptsEditor:** agrega y quita conceptos.

## Una función para repetir una tarjeta

Ruta: Alcancia/FamilyQuickAmounts.swift · style-guides/swift.md: nombres claros

Las tres listas se ven igual, así que una función construye cada tarjeta y solo cambian el icono y el color.

```swift
card(.deposit, systemImage: "plus", color: .green)
card(.expense, systemImage: "minus", color: .coral)
```

## Comprobaciones

- Capturas en iPhone y iPad, claro y oscuro, con datos de ejemplo.
- Pruebas en ambos simuladores y compilación Release.
