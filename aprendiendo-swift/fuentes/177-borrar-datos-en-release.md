# Borrar datos de la familia en Release

## Cambios solicitados y aplicados

El administrador puede borrar los datos de su familia desde el perfil en
Release. La opción estaba reservada a Debug para las pruebas. La confirmación
explica que se eliminan movimientos, metas y alcancías compartidas.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- LocalMovementWorkspaceView.swift  Muestra el botón y su confirmación
|-- FamilyLedgerSync.swift            Coordina el borrado y su reanudación
`-- FamilySharingStore.swift          Verifica al propietario y reinicia CloudKit
Alcancia.xcodeproj/
`-- project.pbxproj                   Identifica la compilación 1.8.3
```

## Mapa de archivos

El perfil expone la acción en ambos tipos de compilación. El flujo existente
en CloudKit inicia una nueva generación, elimina los datos de la familia
y conserva las membresías. La generación impide volver a publicar cambios
anteriores cuando un iPhone se reconecta.

### Confirmar y volver a comprobar el acceso

Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, guardas tempranas

```diff
               Task {
+                guard canResetFamilyData else { return }
                 bankCatalogState.clearCache()
```

El mismo requisito habilita el botón y se vuelve a verificar al confirmar.
La cuenta debe ser administradora de la familia seleccionada. La operación
espera si hay cambios locales pendientes o un cierre de familia en curso.

## Verificación

Abrir **Mi perfil** en Release como administrador y comprobar el botón y el
mensaje de confirmación. Probar el borrado completo únicamente en una familia
preparada para la prueba. En el rol miembro la acción queda fuera del perfil.
