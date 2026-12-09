# 128 · Operaciones sin internet

## Cambios solicitados y aplicados

El administrador y el miembro necesitan usar las pantallas habituales
sin internet. La app abre la sesión recordada, guarda los cambios en el
iPhone y los envía cuando vuelve la conexión. El saldo local puede incluir
operaciones pendientes hasta que iCloud las confirme.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
`-- Alcancia/
    |-- FamilyAccessView.swift            Recupera la sesión local
    |-- FamilyBankCache.swift              Guarda catálogo y cola
    |-- FamilyBankPendingChange.swift      Representa cada operación pendiente
    |-- FamilyBankCatalogView.swift        Presenta saldo y sincroniza la cola
    |-- FamilyBankCatalog.swift            Valida y escribe en CloudKit
    |-- FamilyLedgerSyncView.swift         Muestra pendientes y rechazos
    `-- LocalMovementWorkspaceView.swift  Conecta los formularios del rol
```

## Mapa de archivos

El catálogo conserva la última copia confirmada y la cola añade los cambios
pendientes. CloudKit valida la cuenta, el rol y la generación del historial.

## Abrir el Inicio normal

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, Control Flow Statements

```diff
-        if protectsSession, let savedHome {
-          savedFamilyHome(banks: savedHome.banks, isOwner: savedHome.selection.isOwner)
-        } else if let selectedFamily, let selectedLedger, expenseTrial == nil {
+        if let selectedFamily, let selectedLedger, expenseTrial == nil {
```

El Inicio usa los formularios habituales. Abre esta versión con internet
una vez para preparar el acceso local.

## Guardar primero en el iPhone

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, Control Flow Statements

```swift
try change.apply(to: &bank, isOwner: cache.isOwner)
var change = change
change.ledgerGeneration = generation
let updated = pending + [change]
try cache.savePendingChanges(updated)
pending = updated
```

Se comprueba el saldo local y se escribe un JSON de forma atómica antes
de actualizar la pantalla. El saldo sigue derivándose de movimientos.
La cola está separada por cuenta, familia y rol. Cada operación conserva
su identificador al reintentar.

## Confirmar al reconectar

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, nombres descriptivos

La sincronización lee primero el catálogo confirmado. Revalida el
acceso y envía los cambios de la generación vigente. Un gasto o meta
del miembro pasa por su buzón. La app retira el pendiente cuando lee
el identificador confirmado. Si iCloud rechaza un cambio, la app
puede mostrarlo para revisión. Las invitaciones y los cambios de
miembros requieren conexión.

## Validación

Xcode compiló para iPhone. Una prueba local verificó el saldo insuficiente
y los reintentos de una meta y una corrección. Falta probar en ambos iPhone
que los cambios sobrevivan al cierre sin red y se apliquen al reconectar.
