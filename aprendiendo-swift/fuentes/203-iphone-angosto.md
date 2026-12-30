# Pantallas del niño en iPhone angosto

## Cambio solicitado y aplicado

En el iPhone 13 del niño había piezas una encima de otra.

- **Aplicado:** el saldo, el personaje y la mascota tienen cada uno su franja. Los importes de la meta van debajo del camino.
- **No cambiado:** iPad, datos ni permisos.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  HomeDashboardView.swift       Portada del miembro
  GoalDetailExampleView.swift   Detalle de meta
  Design/
    GoalTrail.swift             Camino de la meta
    DreamAvatar.swift           Personaje
    BankDetailScreen.swift      Detalle de alcancía
```

## Mapa de funciones

- **memberPhoneHero:** portada de iPhone en columna.
- **GoalTrail:** reserva una franja para los importes cuando hay poco ancho.

## Apilar en vez de superponer

Ruta: Alcancia/HomeDashboardView.swift · style-guides/swift.md: nombres claros

`ZStack` coloca vistas una sobre otra. `VStack` las coloca una debajo de otra.

```swift
VStack(alignment: .leading, spacing: 10) {
  memberGreeting(tablet: false)
  balanceLink(memberBalance)
  // personaje y mascota
}
```

## Comprobaciones

- Capturas a 390 pt de ancho con foto y con personaje.
- 33 pruebas sin fallos en cada simulador. Release compiló.
- Falta confirmarlo en el iPhone 13 real.
