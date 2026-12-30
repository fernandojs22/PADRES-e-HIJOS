# Mesada semanal con diseño infantil

## Cambio solicitado y aplicado

La mesada no tenía el aspecto infantil.

- **Aplicado:** la pantalla usa el diseño infantil, con importes rápidos y días en botones.
- **No cambiado:** lo que se guarda, los recordatorios, permisos ni el modo sencillo.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  FamilyBankCatalogView.swift     Editor de mesada
  Design/
    DreamPage.swift               Base de la pantalla
    MovementFormParts.swift       Campo de importe
  Classic/                        Modo sencillo
```

## Mapa de funciones

- **AllowanceEditor:** activa la mesada, pide el importe y el día y la guarda.

## Reutilizar el campo de importe

Ruta: Alcancia/FamilyBankCatalogView.swift · style-guides/swift.md: nombres claros

El `$` delante de `amount` pasa un enlace: el campo escribe directamente en el estado de la pantalla.

```swift
DreamAmountField(
  digits: $amount, currency: currency,
  quickAmounts: [50, 100, 200])
```

## Comprobaciones

- Capturas en iPhone y iPad con datos de ejemplo.
- 33 pruebas sin fallos en cada simulador. Release compiló.
