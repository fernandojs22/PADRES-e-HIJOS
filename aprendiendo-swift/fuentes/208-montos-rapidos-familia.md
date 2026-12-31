# Montos rápidos de la familia

## Cambios solicitados y aplicados

El administrador puede configurar montos rápidos para depósitos, retiros y creación de metas en **Mi perfil > Montos rápidos**. Los miembros ven las sugerencias en sus formularios autorizados. Los valores se recuperan desde iCloud al volver a la misma familia.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  FamilyQuickAmounts.swift       Catálogos, validación y editor
  FamilySharingStore.swift      Lectura y escritura en CloudKit
  FamilyAccessView.swift        Configuración de la familia seleccionada
  Design/ y Classic/            Formularios de ambos diseños
AlcanciaTests/
  FamilyQuickAmountsTests.swift Validación y persistencia del catálogo
```

## Cómo se guarda

Ruta: Alcancia/FamilySharingStore.swift · style-guides/swift.md · validación y nombres explícitos

El propietario guarda el campo `quickAmounts` en el registro familiar. CloudKit permite al miembro leer ese registro compartido y reserva las escrituras al administrador. La versión del catálogo evita reemplazar una edición hecha desde otro equipo.

```swift
let update = FamilyQuickAmounts.Snapshot(revision: current.revision + 1, amounts: amounts)
record[Self.quickAmountsField] = try JSONEncoder().encode(update)
let result = try await database.modifyRecords(
  saving: [record], deleting: [], savePolicy: .ifServerRecordUnchanged)
```

Guardar requiere conexión. La app guarda la última lista confirmada por cuenta, familia y rol para mostrarla sin internet. Una familia sin personalización conserva los valores iniciales.

## Cómo se usa

Ruta: Alcancia/AddMoneyView.swift, RegisterExpenseView.swift y CreateGoalExampleView.swift · style-guides/swift.md · reutilización de componentes

Cada formulario usa su lista. Por ejemplo, el depósito muestra las sugerencias de la familia en la moneda de la alcancía. Los importes se siguen validando con las reglas del formulario.

```diff
- quickAmounts: [50, 100, 150, 200]
+ quickAmounts: quickAmounts.deposits
```

Ruta: Alcancia/FamilyQuickAmounts.swift y Alcancia/Classic/ · style-guides/swift.md · separación de modelo y presentación

El editor acepta hasta cuatro valores enteros positivos por lista, sin repetir. Los campos vacíos se omiten y los dos diseños usan la misma configuración.

## Verificación

Debug y Release compilaron. Pasaron 36 pruebas de Xcode, incluidas dos del catálogo, y 13 pruebas de autorización.

Queda pendiente comprobar la reinstalación y el acceso entre cuentas en CloudKit Development. Antes de distribuir en TestFlight, desplegar el campo nuevo a Production siguiendo el README.
