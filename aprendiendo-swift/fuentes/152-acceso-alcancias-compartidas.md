# Acceso a alcancías compartidas

## Cambios solicitados y aplicados

Corregir el flujo por el que una alcancía compartida nueva podía aparecer en el iPhone administrador sin aparecer en Inicio del miembro seleccionado.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBankCatalog.swift      Publica y comprueba permisos en CloudKit
`-- FamilyBankCatalogView.swift  Conserva y reintenta el alta pendiente
```

## Mapa de archivos

El catálogo comprueba el permiso privado antes de leer la alcancía. El estado de la vista mantiene la creación pendiente hasta que termine el paso que publica el acceso. Una comprobación en curso se deja terminar antes de reintentar una creación pendiente.

## Confirmar la publicación del acceso

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, control de flujo

```diff
-        if case .create(let draft, _) = change.action,
-          !projected.contains(where: { $0.id == draft.id })
-        {
+        if case .create(let draft, _) = change.action {
           do {
             try await change.send(to: catalog, bank: draft)
-            projected.append(draft)
+            if !projected.contains(where: { $0.id == draft.id }) { projected.append(draft) }
+            guard isActive(), self.generation == generation else { return false }
+            let remaining = pending.filter { $0.id != change.id }
+            try cache.savePendingChanges(remaining)
+            pending = remaining
```

El registro de la alcancía y el registro que permite encontrarla se guardan en zonas diferentes. Si se interrumpe el segundo paso, el reintento usa la compartición existente y publica solo el acceso vigente, sin restaurar participantes retirados.

## Leer primero la alcancía

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, nombres descriptivos

```diff
-      let results = try await fetchRecords(links.flatMap {
-        bankDisplayRecordIDs(in: $0.0)
-      })
+      let results = try await fetchRecords(links.flatMap { [bankRecordID($0.0), shareID($0.0)] })
```

La descarga de fotos se hace después de comprobar el permiso. Si una foto no está disponible, la alcancía muestra su símbolo. Una compartición pendiente se puede comprobar de nuevo al actualizar Inicio.

## Comprobación entre cuentas

Actualizar Inicio en el administrador y después en el miembro autorizado. La alcancía debe aparecer en el carrusel del miembro. Una cuenta fuera de la compartición debe seguir sin verla.
