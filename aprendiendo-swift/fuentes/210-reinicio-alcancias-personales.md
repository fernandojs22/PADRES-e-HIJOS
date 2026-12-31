# Alcancías disponibles después del borrado

## Cambios solicitados y aplicados

Al borrar los datos de una familia, las alcancías personales válidas vuelven a cero con el mismo identificador, nombre, mesada y acceso de solo lectura. Al confirmar el borrado en iCloud, el administrador puede ver el catálogo personal sin esperar el siguiente ciclo. El miembro consulta su alcancía con el acceso ya confirmado.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  FamilyBank.swift                    Reinicio y generación del registro
  FamilyBankCatalog.swift             Zonas, enlaces y registros de CloudKit
  FamilySharingStore.swift            Confirmación del borrado
  FamilyLedgerSync.swift              Aplicación de la nueva generación
  FamilyBankCatalogView.swift         Publicación del catálogo confirmado
  LocalMovementWorkspaceView.swift    Recorrido del diseño infantil
  Classic/
    ClassicLocalMovementWorkspaceView.swift  Recorrido del modo sencillo
AlcanciaTests/
  FamilyBankResetTests.swift          Pruebas del reinicio y su reintento
```

## Qué hace la app al borrar

Ruta: Alcancia/FamilySharingStore.swift · style-guides/swift.md · acceso verificado y actualización explícita

La app marca la generación como pendiente, retira las zonas compartidas y los buzones anteriores, vacía los registros personales válidos y confirma la generación. Agrupa las operaciones de CloudKit y comprueba la revisión de cada registro al guardarlo. Los buzones se aprovisionan otra vez para descartar solicitudes anteriores al borrado.

```diff
- try await FamilyBankCatalog(store: self, family: family).removeAllBanks()
+ let snapshot = try await FamilyBankCatalog(store: self, family: family).resetBanks(
+   account: account, generation: generation, checkReset: checkPendingReset)
```

Ruta: Alcancia/FamilyBank.swift · style-guides/swift.md · conservar identidad y descartar cambios obsoletos

```swift
func emptied(for generation: Int) -> Self? {
  guard personalOwner == id, generation > (resetGeneration ?? 0) else { return nil }
  return .init(
    id: id, name: name, currency: currency, personalOwner: personalOwner,
    movements: [], symbol: symbol, alias: alias, weeklyAllowance: weeklyAllowance,
    resetGeneration: generation)
}
```

## Comprobación con dos cuentas

En una familia descartable, registra un depósito y crea una meta y una alcancía compartida. Ejecuta el borrado como administrador y vuelve a Inicio. Comprueba que la alcancía personal esté disponible con saldo cero. Desliza Inicio hacia abajo en el iPhone del miembro y comprueba el saldo, el historial vacío y la desaparición de la compartida. Registra un gasto tras volver a depositar dinero para comprobar que funciona el buzón renovado.

Debug y Release compilaron. Pasaron las 38 pruebas de Xcode y las 13 de autorización. Las dos pruebas nuevas comprueban el vaciado de la alcancía, la conservación de su configuración y el rechazo de escrituras obsoletas.

La prueba con dos cuentas y la medición en iPhone quedan pendientes.
