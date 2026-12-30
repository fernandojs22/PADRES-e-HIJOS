# Aviso de headermap en Xcode

## Cambio solicitado y aplicado

Xcode mostraba el aviso «Traditional headermap style is no longer supported».

- **Aplicado:** `ALWAYS_SEARCH_USER_PATHS = NO` a nivel de proyecto.
- **No cambiado:** código, pantallas, datos ni permisos.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/
  project.pbxproj        Ajustes de compilación
Alcancia/                App
AlcanciaTests/           Pruebas
```

## Mapa de funciones

- No cambia ninguna función.

## Un ajuste que heredan todos los objetivos

Ruta: Alcancia.xcodeproj/project.pbxproj

La app ya tenía el ajuste. El objetivo de pruebas no, y usaba el valor antiguo. Al ponerlo en el proyecto, todos los objetivos lo heredan.

```text
ALWAYS_SEARCH_USER_PATHS = NO;
```

## Comprobaciones

- 33 pruebas sin fallos en el simulador iPhone - Hijo. Release compiló.
