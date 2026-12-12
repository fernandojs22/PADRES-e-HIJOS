# Carga temprana de alcancías compartidas

## Cambios solicitados y aplicados

En el iPhone del miembro, la alcancía personal aparecía rápido y las compartidas podían tardar hasta 30 segundos. Las tarjetas aceptadas se muestran al comprobar en iCloud su permiso de lectura, antes de terminar las consultas de invitaciones, fotos y cotitularidad.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBankCatalog.swift            Lee alcancías ya autorizadas
|-- FamilyBankCatalogView.swift        Actualiza el carrusel con datos confirmados
`-- LocalMovementWorkspaceView.swift   Reintenta una vez al abrir Inicio
```

## Mapa de archivos

El catálogo consulta en paralelo la alcancía personal, las zonas que el miembro ya aceptó y los enlaces. La vista publica las tarjetas confirmadas mientras se resuelven las demás consultas.

## Mostrar tarjetas antes de buscar enlaces pendientes

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, nombres descriptivos y guardas

```diff
-      async let acceptedZones = discoverSharedBankZones()
+      async let acceptedShares = discoverSharedBanks()
```

```swift
let discovered = await acceptedShares
for (zone, bank) in discovered where bank.personalOwner == nil {
  banks.append(bank)
  photoAuthors[sharedPhotoID(zone)] = (bank.id, CKRecord.ID(recordName: zone.ownerName))
}
if !photoAuthors.isEmpty { showAuthorized(sorted(banks)) }
```

La lectura temprana sigue comprobando que la compartición sea privada y esté aceptada con permiso de solo lectura. Las miniaturas se cargan aparte.

## Reintentar cuando iCloud aún no muestra compartidas

Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, control de flujo

Al abrir Inicio, si la primera comprobación termina sin una compartida, se programa una consulta adicional del catálogo tras ocho segundos. Las siguientes rondas conservan su cadencia normal.

## Comprobación

Abrir el iPhone del miembro con una alcancía compartida ya aceptada. Medir cuánto tarda en aparecer la tarjeta y verificar que el símbolo temporal se reemplaza por su foto si existe.
