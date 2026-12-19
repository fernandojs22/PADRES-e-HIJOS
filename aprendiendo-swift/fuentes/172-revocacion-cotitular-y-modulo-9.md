# Revocación de Cotitular y módulo 9

## Cambios solicitados y aplicados

El administrador puede retirar Cotitular mientras se procesa una solicitud.
CloudKit ordena la revocación y la aprobación mediante una escritura
condicional en la zona familiar. Se conserva el historial de lectura y se
documenta la ronda de verificación del módulo 9 en Release.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilySharingStore.swift  Guarda permisos y autorizaciones en la zona familiar
|-- FamilyBankCatalog.swift   Envía el movimiento aprobado al historial actual
`-- FamilyLedgerSync.swift    Aplica la autorización al historial anterior
```

## Mapa de archivos

El almacén familiar verifica el permiso y crea un comprobante de
aprobación. El catálogo actual y el historial anterior usan esa misma
decisión antes de guardar movimientos del cotitular.

### Aprobar mediante la revisión de la familia

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, argumentos de función multilínea

```swift
let result = try await database.modifyRecords(
  saving: [record, receipt], deleting: [], savePolicy: .ifServerRecordUnchanged,
  atomically: true)
```

La familia y el comprobante pertenecen a la misma zona. Si otra operación
cambió la revisión familiar, se relee el permiso antes de reintentar.
La revocación que se guarda primero impide una aprobación nueva. Si la
aprobación se guarda primero, su publicación puede terminar después.
El comprobante conserva un resumen criptográfico ligado a la solicitud y
su autor. El historial vuelve a validar generación y saldo, y usa el mismo
identificador para evitar duplicados.

### Aplicar la misma decisión a ambos recorridos

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, condiciones multilínea

```diff
-        try await store.contributionGrant(for: member, in: family) == request.grant
+        try await store.approveCotitularContribution(request, from: member, in: family)
```

Ruta: Alcancia/FamilyLedgerSync.swift · Guía Swift, condiciones multilínea

```diff
-              try ledger.confirmCotitularDeposit(request.movement)
+            guard try await store.approveCotitularContribution(request, from: inbox.member, in: family)
+            else { continue }
+            guard canAccess(), !Task.isCancelled else { return false }
+            do {
+              try ledger.confirmCotitularDeposit(request.movement)
```

## Verificación

La regresión física debe cubrir los dos órdenes de revocación y aprobación.
El README incluye también el gasto sin conexión, los banners de iOS,
VoiceOver, texto grande y el aislamiento entre familias. Las pruebas locales
del libro mayor y autorización cubren las reglas existentes. La interacción
atómica se confirma al probar el esquema nuevo de CloudKit en dispositivos.
