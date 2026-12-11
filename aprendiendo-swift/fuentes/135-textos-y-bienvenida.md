# 135 · Textos de la app y Bienvenida

## Cambios solicitados y aplicados

Se retiró «de prueba» de los textos visibles y se ocultó el acceso
«Ver demostración» de Bienvenida. Su eliminación completa queda pendiente.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilyAccessView.swift       Bienvenida y administración familiar
    FamilySharingStore.swift     Mensajes y títulos de nuevas invitaciones
    ExpenseSharingTrialView.swift  Pantallas de acceso a gastos
    WelcomePreviewView.swift    Texto de vinculación con iCloud
```

## Mapa de archivos

Las vistas muestran los textos nuevos. El almacén de CloudKit usa
«Cofre de Sueños» para las nuevas comparticiones.

## Actualizar Bienvenida

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, composición de vistas

```diff
-                    NavigationLink("Ver demostración") { RoleSelectionView() }
```

La pantalla mantiene el flujo normal de creación y acceso.
La demostración se conserva en el código para retirarla después.

## Cambiar los títulos visibles

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, nombres descriptivos

```diff
-          share[CKShare.SystemFieldKey.title] = "Familia de prueba"
+          share[CKShare.SystemFieldKey.title] = "Cofre de Sueños"
```

Las invitaciones existentes pueden conservar el título con el que fueron
creadas. Los identificadores de CloudKit conservan su valor.

## Verificación

Buscar el texto en las cadenas Swift, compilar y revisar Bienvenida
y Mi familia en el iPhone.
