# 130 · Autoría de la foto del miembro

## Cambios solicitados y aplicados

El XS Max rechazaba la autoría del registro anterior al intentar editarlo.
Una selección nueva se publica como una versión separada en el mismo buzón
privado. El administrador comprueba la autoría de cada versión.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilyBankCatalog.swift  Publica y lee las versiones de foto
```

## Mapa de archivos

El catálogo usa la cuenta confirmada para identificar el buzón. El iPhone
del administrador comprueba los metadatos de CloudKit antes de mostrar la foto.

## Publicar con un identificador estable

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, nombres descriptivos

```diff
-      let recordID = portraitID(in: zone)
+      let version = selectedAt?.timeIntervalSince1970.bitPattern ?? 0
+      let digest = SHA256.hash(data: thumbnail).map { String(format: "%02x", $0) }.joined()
+      let recordID = CKRecord.ID(recordName: "ProfilePhoto-\(version)-\(digest)", zoneID: zone)
```

La fecha y la huella de la miniatura identifican el intento incluso si se
repite. Una foto nueva puede guardarse aunque el registro antiguo pertenezca
a otra autoría o sus metadatos difieran en el teléfono del miembro.

## Seleccionar la foto en el administrador

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, Control Flow Statements

El administrador consulta las versiones del buzón, acepta solo retratos
del autor confirmado y muestra el más reciente. La lectura incluye el
registro anterior para conservar la compatibilidad. Confirmar en ambos
iPhone que la tarjeta cambie a la foto actual de Xavier.
