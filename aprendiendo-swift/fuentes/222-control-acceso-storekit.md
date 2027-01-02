# Control de acceso del administrador con StoreKit

## Cambios solicitados y aplicados

Se conecta el control de compra al inicio y a la recuperación de una familia administrada. El miembro conserva la entrada gratuita. El bloqueo ofrece restauración y regreso a Bienvenida sin borrar datos. La validación entre cuentas en TestFlight está pendiente.

## Árbol del proyecto

```text
Alcancia/
|-- WelcomePreviewView.swift       # Entrada del administrador
|-- FamilyAccessView.swift         # Selección de familia y rol
|-- AdministratorPurchaseView.swift # Pantalla de compra y control de acceso
`-- AdministratorPurchaseStore.swift # Transacciones verificadas y vencimiento
```

## Conexión del control

Ruta: `Alcancia/WelcomePreviewView.swift`. Regla: separar el acceso al rol de miembro del pago del administrador.

```diff
- FamilyAccessView(store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
+ AdministratorPurchaseGate {
+   FamilyAccessView(store: sharing, mode: .administrator, onFamilySelected: onFamilySelected)
+ }
```

Ruta: `Alcancia/FamilyAccessView.swift`. El rol confirmado determina si se requiere el control, tanto en el diseño habitual como en el sencillo.

```diff
- confirmedHome(for: selectedFamily, ledger: selectedLedger)
+ if selectedFamily.isOwner {
+   AdministratorPurchaseGate(onExit: returnToWelcome) {
+     confirmedHome(for: selectedFamily, ledger: selectedLedger)
+   }
+ } else {
+   confirmedHome(for: selectedFamily, ledger: selectedLedger)
+ }
```

Ruta: `Alcancia/AdministratorPurchaseView.swift`. El control presenta duración, precio localizado y restauración. StoreKit verifica las transacciones; CloudKit sigue verificando identidad y familia.

## Pruebas y límites

El creador confirmó vencimiento, compra y restauración en TestFlight en el flujo anterior de prueba. El control obligatorio necesita una nueva beta y validación con un administrador sin desbloqueo y un miembro. La producción requiere configurar y verificar 60 días y el precio definitivo. Los resultados de compilación se informan por separado.

Ruta: `Alcancia/AdministratorPurchaseStore.swift`. La comprobación de derechos se ejecuta aunque falle la consulta de productos. El control espera la primera consulta antes de presentar el contenido. La prueba automatizada de límites cubre el vencimiento y el desbloqueo.
