# Pruebas automatizadas en Xcode

## Cambios solicitados y aplicados

Se configuró un objetivo de pruebas de Xcode para comprobar reglas de
negocio, una operación integrada con almacenamiento temporal y el tiempo
necesario para calcular un saldo. Las pruebas de autorización existentes
se ejecutan con Swift Package Manager.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/       Configuración del proyecto y del esquema
Alcancia/                Código de la aplicación
AlcanciaTests/           Pruebas ejecutadas desde Xcode
  AlcanciaTests.swift    Casos de fechas, movimientos y rendimiento
```

## Objetivo de pruebas

Ruta: Alcancia.xcodeproj/project.pbxproj

El objetivo `AlcanciaTests` depende de la aplicación y usa XCTest. La
guía Swift favorece nombres descriptivos y una organización clara de los
componentes.

Ruta: Alcancia.xcodeproj/xcshareddata/xcschemes/Alcancia.xcscheme

El esquema compartido incluye el objetivo para que **Product → Test**
ejecute las pruebas desde Xcode.

```diff
+      <Testables>
+         <TestableReference skipped = "NO" parallelizable = "NO">
+            <BuildableReference BuildableIdentifier = "primary" BlueprintIdentifier = "B00000000000000000000003" BuildableName = "AlcanciaTests.xctest" BlueprintName = "AlcanciaTests" ReferencedContainer = "container:Alcancia.xcodeproj"/>
+         </TestableReference>
+      </Testables>
```

## Pruebas de reglas y persistencia

Ruta: AlcanciaTests/AlcanciaTests.swift

```swift
let result = SavingsGoalDraft.suggestedDate(
  target: 30_000, balance: 15_000, weekly: 4_000, now: start, calendar: calendar)
XCTAssertEqual(result, calendar.date(byAdding: .weekOfYear, value: 4, to: start))
```

La prueba verifica que el saldo disponible se descuente antes de calcular
las semanas. Los importes se expresan en unidades menores.

Ruta: AlcanciaTests/AlcanciaTests.swift

La prueba de movimientos utiliza `ModelConfiguration(isStoredInMemoryOnly:
true, cloudKitDatabase: .none)`. Registra un depósito y un gasto dos veces,
comprueba que existan una sola vez y verifica el rechazo por saldo insuficiente.
La memoria temporal permite repetir la prueba sin alterar datos familiares.

## Rendimiento

Ruta: AlcanciaTests/AlcanciaTests.swift

```swift
measure {
  XCTAssertEqual(LocalMovementLedger.balance(entries, in: .personal), 100_000)
}
```

XCTest repite el cálculo y muestra los tiempos. La medición incluye 1.000
movimientos preparados antes de empezar a medir.

## Ejecución y alcance

Ruta: README.md

Selecciona el esquema Alcancia y un simulador. Pulsa **Product → Test**.
Las pruebas de autorización se ejecutan con `swift test --package-path
security/authorization`. La sincronización de CloudKit entre cuentas y
las notificaciones requieren dispositivos y cuentas reales.


## Resultados de la comprobación

Ruta: AlcanciaTests/AlcanciaTests.swift

Las tres pruebas de Xcode pasaron en el simulador con firma habilitada.
Las 13 pruebas del paquete de autorización también pasaron y Release
compiló para simulador. La medición de saldo promedió unos 0,002 segundos
en esta ejecución. Falta establecer una línea base para detectar
regresiones de rendimiento automáticamente.
