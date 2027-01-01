# Versión para la prueba de StoreKit

## Cambios solicitados y aplicados

Se prepara la versión 1.0.0, compilación 1, para las pruebas de compra.
Debe verificarse su aceptación en App Store Connect porque existen betas
con numeración 1.8.6.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/
  project.pbxproj   Versión y compilación de Debug y Release
```

## Configuración

Ruta: Alcancia.xcodeproj/project.pbxproj · configuración explícita en ambas variantes

```diff
- MARKETING_VERSION = 1.8.6;
- CURRENT_PROJECT_VERSION = 13;
+ MARKETING_VERSION = 1.0.0;
+ CURRENT_PROJECT_VERSION = 1;
```

## Comprobación

Antes de distribuir, crear un Archive y verificar que App Store Connect
acepte la combinación de versión y compilación.
