# Avatar de una alcancía compartida

## Cambios solicitados y aplicados

Desde el detalle, el administrador puede tocar el avatar con cámara y elegir una foto. El símbolo original sirve de avatar mientras no haya una foto confirmada. Los miembros autorizados ven la misma imagen en la tarjeta y en el detalle.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- MemberProfilePhoto.swift        Selector de fototeca con icono de cámara
|-- SharedPiggyBankExampleView.swift  Vista circular con símbolo o foto
|-- FamilyBankCatalogView.swift     Edita y muestra el avatar en pantallas reales
`-- FamilyBankCatalog.swift         Publica y verifica la autoría en CloudKit
```

## Mapa de archivos

El selector del perfil proporciona el mismo icono y acceso a la fototeca. La vista del catálogo muestra la selección después de que iCloud confirme el guardado. La miniatura queda en un registro separado de los movimientos, dentro de la zona privada de la alcancía.

## Reutilizar el selector del perfil

Ruta: Alcancia/MemberProfilePhoto.swift · Guía Swift, nombres descriptivos

```diff
-    PhotosPicker(selection: $selection, matching: .images) {
-      ProfileAvatar(storageKey: photoKey, defaultAsset: defaultAsset)
+    AvatarPhotoPicker(accessibilityTitle: "Cambiar foto de perfil", size: 100) {
+      ProfileAvatar(storageKey: photoKey, defaultAsset: defaultAsset)
+    } save: { thumbnail in
+      selectedAt = Date.now.timeIntervalSince1970
+      photo = thumbnail
```

El componente recibe una vista para el avatar y una acción de guardado. El perfil conserva su almacenamiento local y la alcancía compartida envía su miniatura a CloudKit.

## Verificar al propietario

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, guardas y llamadas multilínea

```swift
guard let record = try? result?.get(), record.recordType == "FamilyBankProfilePhoto",
  record.creatorUserRecordID == author, record.lastModifiedUserRecordID == author,
  let photo = record["thumbnail"] as? Data, FamilyBankPortrait.accepts(photo)
else { return nil }
return photo
```

La app toma la identidad esperada del propietario de la compartición cuando lee como miembro. Los controles de CloudKit de esa zona siguen limitando la lectura a participantes autorizados.

## Comprobación entre cuentas

Elegir una foto como administrador y actualizar Inicio en un iPhone autorizado. Comprobar la tarjeta y el detalle, luego verificar que un miembro sin acceso siga sin ver la alcancía.
