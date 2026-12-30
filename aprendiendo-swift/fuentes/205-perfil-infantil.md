# Perfil y avatar con diseño infantil

## Cambio solicitado y aplicado

«Prepara tu perfil» no tenía el aspecto infantil.

- **Aplicado:** «Prepara tu perfil» y «Tu avatar» usan el diseño infantil. En AGENTS.md quedan escritas las dos líneas gráficas.
- **No cambiado:** los datos que se piden, permisos, iCloud ni el modo sencillo.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  FamilyOnboardingView.swift    Perfil y avatar
  FamilyAccessView.swift        Botón Volver del miembro
  Design/
    DreamPage.swift             Base de una o dos columnas
  Classic/                      Modo sencillo
```

## Mapa de funciones

- **FamilyOnboardingView:** pide nombre, género y año de nacimiento.
- **FamilyAvatarSelectionView:** elige avatar o foto y termina el alta.

## Una pantalla base reutilizable

Ruta: Alcancia/FamilyOnboardingView.swift · style-guides/swift.md: nombres claros

`DreamPage` recibe dos grupos de vistas. En iPhone los apila y en iPad horizontal los pone lado a lado.

```swift
DreamPage(title: Text("Tu avatar")) {
  avatarGrid
} secondary: {
  photoPicker
}
```

## Comprobaciones

- Capturas en iPhone y iPad con datos vacíos.
- 33 pruebas sin fallos en cada simulador. Release compiló.
