# Mi perfil sin foco automático

## Cambios solicitados y aplicados

Al abrir Mi perfil, el teclado queda oculto en ambos roles. Los campos de texto se editan al tocarlos, tanto en el diseño infantil como en el modo sencillo.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  ProfileExampleView.swift                 Pantalla de perfil infantil
  FamilyOnboardingView.swift               Campos del perfil con sesión activa
  Classic/
    ClassicProfileExampleView.swift        Pantalla del modo sencillo
    ClassicFamilyOnboardingView.swift      Campos del perfil en modo sencillo
  Design/FormKeyboard.swift                Configuración compartida del teclado
```

Ruta: Alcancia/ProfileExampleView.swift y vistas de perfil asociadas · style-guides/swift.md · reutilización del modificador compartido

Las vistas dejan que el modificador use su valor predeterminado de foco. Se conserva la capitalización adecuada para el nombre.

```diff
- .formKeyboard(capitalization: .words, initialFocus: true)
+ .formKeyboard(capitalization: .words)
```

## Comprobación

Abre Mi perfil en ambos roles y comprueba que el teclado permanezca oculto. Toca el campo de nombre cuando esté disponible y comprueba que el teclado se abra y permita editarlo.
