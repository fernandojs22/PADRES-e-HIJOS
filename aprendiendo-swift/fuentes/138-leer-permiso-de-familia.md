# 138 · Verificar el permiso de una familia compartida

## Cambios solicitados y aplicados

El iPhone miembro detectaba la zona de la familia, pero no podía confirmar
su acceso. La recuperación consulta la referencia real de la invitación
y distingue el paso que iCloud no pudo completar.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilySharingStore.swift  Lee la invitación y verifica la membresía
```

## Mapa de archivos

El almacén de familia lee primero la invitación y después el registro de
la familia. La comprobación conserva el requisito de un participante
privado, aceptado y con permiso de solo lectura.

## Leer la referencia de CloudKit

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, nombres descriptivos

```diff
-        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
+        let shareID = zone.share?.recordID
+          ?? CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID)
```

La referencia de la zona tiene prioridad. Se conserva el identificador
conocido si iCloud omite la referencia. La pantalla distingue un problema
al leer la invitación, al identificar al participante, al verificar el
permiso o al leer el registro familiar.

## Validación

En el iPhone miembro, usar Recuperar acceso con la cuenta que aceptó
la invitación. Verificar si aparece la familia o qué paso indica iCloud.
