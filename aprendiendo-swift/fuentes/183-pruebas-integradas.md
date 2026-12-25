# Pruebas existentes y casos prioritarios en Xcode

## Cambios solicitados y aplicados

Se conectaron las cinco comprobaciones existentes al objetivo de pruebas
de Xcode. También se añadieron casos para validar importes, permisos del
miembro y fechas sugeridas. Las pruebas utilizan datos temporales.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/          Configura el objetivo y las fuentes de pruebas
AlcanciaTests/
  AlcanciaTests.swift        Casos unitarios, integración y rendimiento
  ExistingChecksTests.swift  Ejecuta las comprobaciones existentes
Pruebas/
  FamilySessionSelectionChecks.swift  Selección y recuperación de sesión
  MemberExitPINChecks.swift           Validación y bloqueo del PIN
  FamilyBankProfileChecks.swift      Nombre y copia local aislada
  FamilyBankPortraitChecks.swift     Miniaturas y orden de publicación
  LocalMovementLedgerChecks.swift    Movimientos, metas y réplicas locales
```

## Reutilizar las comprobaciones

Ruta: Pruebas/FamilySessionSelectionChecks.swift

```diff
-@main
+#if XCODE_TESTS
+  @testable import Alcancia
+#else
+  @main
+  @MainActor
+  struct FamilySessionSelectionChecksEntry {
+    static func main() throws { try FamilySessionSelectionChecks.main() }
+  }
+#endif
 struct FamilySessionSelectionChecks {
```

Cuando Xcode compila el objetivo de pruebas, `@testable import` permite
acceder a componentes internos. Al compilar el archivo por separado, la
estructura terminada en `Entry` mantiene el punto de entrada original.
La misma estructura se aplica a las otras cuatro comprobaciones. La guía
Swift recomienda nombres descriptivos y mantener responsabilidades claras.

## Ejecutar desde XCTest

Ruta: AlcanciaTests/ExistingChecksTests.swift

```swift
func testLedgerGoalsAndSynchronizationReplicas() throws {
  try LocalLedgerVerification.main()
}
```

XCTest llama a la comprobación que ya existía. Esta cubre movimientos,
metas y réplicas en memoria. Las comprobaciones conservan
`precondition`, de modo que un fallo puede detener el proceso de pruebas.

## Nuevos casos

Ruta: AlcanciaTests/AlcanciaTests.swift

```diff
+    XCTAssertEqual(LocalMovementLedger.minorUnits(from: "1"), 100)
+    XCTAssertEqual(LocalMovementLedger.minorUnits(from: "1000000"), 100_000_000)
+    for invalid in ["0", "-1", "1000001", "1.5", "abc", ""] {
+      XCTAssertNil(LocalMovementLedger.minorUnits(from: invalid))
+    }
```

La función convierte unidades enteras a centavos y rechaza entradas
fuera del rango o con formato no admitido.

Ruta: AlcanciaTests/AlcanciaTests.swift

La prueba de permisos crea una base temporal y comprueba que un miembro
no pueda depositar ni gastar en alcancías ajenas desde el libro local.
Otra prueba comprueba la fecha sugerida cuando el saldo ya alcanza la
meta y cuando no hay mesada configurada. Las reglas de CloudKit para
cotitulares necesitan pruebas adicionales entre cuentas.

## Configuración y ejecución

Ruta: Alcancia.xcodeproj/project.pbxproj

El objetivo incorpora las cinco fuentes existentes y define `XCODE_TESTS`
solo para compilarlas en el objetivo de pruebas. Selecciona el simulador
y ejecuta **Product → Test**. El README incluye los comandos para repetir
las comprobaciones independientes.


## Resultado

Ruta: AlcanciaTests/AlcanciaTests.swift

Pasaron las 11 pruebas del esquema en el simulador iPhone 17 y las 13
pruebas del paquete de autorización. Release compiló para simulador.
También se verificaron las ejecuciones independientes de sesión y PIN.
