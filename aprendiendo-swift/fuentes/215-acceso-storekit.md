# Acceso del administrador con StoreKit

## Cambios solicitados y aplicados

El administrador consulta la prueba o compra al entrar y al recuperar una
familia propia. La pantalla ofrece iniciar la prueba, comprar y restaurar.
El acceso de los miembros conserva su recorrido.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  AdministratorPurchaseStore.swift      Productos y transacciones verificadas
  AdministratorPurchaseView.swift       Pantalla de acceso y restauración
  WelcomePreviewView.swift              Entrada del administrador
  FamilyAccessView.swift                Recuperación y sesión existente
AlcanciaTests/
  AdministratorPurchaseTests.swift      Duración de la prueba por entorno
Configuracion/
  Administrador-pruebas.storekit        Productos locales de prueba
```

## Mapa y comportamiento

Ruta: Alcancia/WelcomePreviewView.swift · style-guides/swift.md · reutilizar el control de acceso

```diff
- FamilyAccessView(store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
+ AdministratorPurchaseGate {
+   FamilyAccessView(store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
+ }
```

Ruta: Alcancia/AdministratorPurchaseStore.swift · style-guides/swift.md · cálculo explícito de fechas

El vencimiento usa la fecha original verificada. Los entornos de prueba
usan una hora. Production usa 60 días.

```swift
static func trialEnd(purchased: Date, isProduction: Bool) -> Date {
  purchased.addingTimeInterval(isProduction ? 60 * 24 * 60 * 60 : 60 * 60)
}
```

## Verificación pendiente

Configurar los productos en App Store Connect y comprobar en dispositivos
las compras, cancelaciones, vencimiento, revocación y restauración. La
prueba local debe comprobarse con el archivo StoreKit seleccionado en
el esquema. La hora del dispositivo interviene en el cálculo de vigencia.
