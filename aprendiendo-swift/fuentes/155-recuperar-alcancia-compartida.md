# Recuperar una alcancía compartida

## Cambios solicitados y aplicados

Meta Quest 3 seguía visible para el administrador, pero volvió a faltar en el iPhone del miembro. La app ahora busca también las zonas privadas ya compartidas con el miembro y permite volver a publicar los accesos vigentes desde el detalle.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBankCatalog.swift      Descubre zonas autorizadas y publica accesos
`-- FamilyBankCatalogView.swift  Permite publicar de nuevo desde el detalle
```

## Mapa de archivos

El catálogo combina los enlaces disponibles con las zonas que iCloud ya compartió con la cuenta. Las dos lecturas se inician en paralelo. El detalle permite al administrador volver a publicar los accesos que CloudKit tenga vigentes.

## Recuperar una zona aceptada

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, nombres descriptivos

```diff
-      let confirmedIDs = Set(banks.map(\.id))
-      let links = try await linkedZones.filter { (zone, _) in
-        !confirmedIDs.contains(String(zone.zoneName.dropFirst(zonePrefix.count)))
-      }
+      let discovery = await acceptedZones
+      let links: [CKRecordZone.ID: URL]
+      do {
+        links = try await linkedZones
+      } catch {
+        guard let discovery, !discovery.isEmpty else { throw error }
+        links = [:]
+      }
+      var candidateZones = Set(links.keys).union(discovery ?? [])
```

La búsqueda se limita al propietario y la familia confirmados. Antes de mostrar la alcancía, la app vuelve a verificar la compartición privada de solo lectura. Las zonas revocadas quedan fuera, aunque persista un enlace antiguo.

## Comprobación

En Meta Quest 3, verificar que el miembro esté marcado en Quién tiene acceso. Tocar Volver a publicar accesos y verificar en el iPhone del miembro que aparezca en Inicio. La alcancía personal, los movimientos y la foto conservan sus datos.
