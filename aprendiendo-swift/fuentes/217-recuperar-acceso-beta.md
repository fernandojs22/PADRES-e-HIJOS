# Recuperar el acceso en la beta

## Cambios solicitados y aplicados

La beta 1.0.0 (1) bloqueaba la familia del administrador cuando Apple
no devolvía los productos de StoreKit. La compilación 1.0.0 (2) permite
recuperar el acceso mientras se completa la configuración de compras.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  WelcomePreviewView.swift    Entrada del administrador
  FamilyAccessView.swift      Recuperación de la familia y sesión
  AdministratorPurchaseStore.swift   Capa de compra conservada para validar
Alcancia.xcodeproj/
  project.pbxproj             Número de compilación
```

## Cambio de navegación

Ruta: Alcancia/WelcomePreviewView.swift · style-guides/swift.md · preservar el acceso

```diff
- AdministratorPurchaseGate {
-   FamilyAccessView(store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
- }
+ FamilyAccessView(store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
```

La sesión recuperada también vuelve a la pantalla del rol. La pantalla
obligatoria de compra se activará después de probar productos, vencimiento
y restauración.

## Verificación pendiente

Actualizar la beta sin borrar la app y comprobar la familia y sus
movimientos. Revisar con el titular de la cuenta el estado de la entidad
legal y del acuerdo de apps de pago en App Store Connect.
