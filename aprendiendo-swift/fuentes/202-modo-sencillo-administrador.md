# Modo sencillo del administrador

## Cambio solicitado y aplicado

El creador pidió poder pasar, desde el perfil del administrador, del diseño infantil a las pantallas sencillas que tenía antes.

- **Aplicado:** interruptor «Modo sencillo» en Mi perfil. Apagado muestra el modo infantil.
- **No cambiado:** el miembro, las pantallas de entrada, los datos y los permisos.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  AdministratorDesignMode.swift   Preferencia e interruptor (nuevo)
  FamilyAccessView.swift          Elige qué diseño abrir
  Classic/                        Pantallas anteriores (nuevo)
```

## Mapa de funciones

- **AdministratorSimpleModeToggle:** guarda la elección en este equipo.
- **FamilySessionView:** abre las pantallas infantiles o las de la carpeta Classic.

## Elegir el diseño

Ruta: Alcancia/FamilyAccessView.swift · style-guides/swift.md: nombres claros

`@AppStorage` guarda la elección y SwiftUI vuelve a dibujar la pantalla cuando cambia.

```swift
if role == .administrator && administratorSimpleMode {
  ClassicLocalMovementWorkspaceView(...)
} else {
  LocalMovementWorkspaceView(...)
}
```

## Comprobaciones

- 33 pruebas de Xcode sin fallos en cada simulador y 13 de autorización.
- Debug y Release compilaron.
- Probado en el simulador del iPad en vertical: el cambio funciona en los dos sentidos.
- Las tarjetas de alcancía se ensancharon en iPad vertical para mostrar nombre y saldo.
