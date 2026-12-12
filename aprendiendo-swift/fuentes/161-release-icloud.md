# Release con el recorrido real de iCloud

## Cambios solicitados y aplicados

Release abre la misma Bienvenida y las mismas pantallas aprobadas de administrador y miembro. Usa las invitaciones privadas, el acceso recuperado y la sincronización real de iCloud. El acceso a Ver demostración queda disponible solo en Debug.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj                 Configuración Release y firma
Configuracion/
`-- CloudKit.plist                Enlaces de iCloud y avisos remotos
Alcancia/
|-- AlcanciaApp.swift             Arranque común
|-- FamilyAccessView.swift        Entrada familiar y diagnóstico Debug
|-- FamilySharingStore.swift       Permisos y datos de iCloud
|-- FamilyLedgerSyncView.swift     Comprobación y cambios pendientes
`-- LocalMovementWorkspaceView.swift  Pantallas y operaciones del rol
```

## Mapa de archivos

Las dos configuraciones comparten el delegado y la sesión. Release activa el código familiar con FAMILY_ICLOUD. Los controles de demostración y de prueba conservan la condición DEBUG.

## Usar la sesión real al abrir la app

Ruta: Alcancia/AlcanciaApp.swift · Guía Swift, evitar ramas innecesarias

```diff
-      #if DEBUG
-        FamilySessionView()
-          .preferredColorScheme(.light)
-      #else
-        ContentUnavailableView(
-          "Cofre de Sueños", systemImage: "icloud",
-          description: Text("El acceso familiar con iCloud aún no está disponible en esta compilación."))
-          .preferredColorScheme(.light)
-      #endif
+      FamilySessionView()
+        .preferredColorScheme(.light)
```

## Recibir enlaces y notificaciones

Ruta: Alcancia.xcodeproj/project.pbxproj · Configuración del target Release

```diff
+        INFOPLIST_FILE = Configuracion/CloudKit.plist;
+        SWIFT_ACTIVE_COMPILATION_CONDITIONS = "FAMILY_ICLOUD $(inherited)";
```

El plist compartido habilita la recepción de invitaciones y las notificaciones remotas. La firma selecciona el entorno de CloudKit. La prueba con TestFlight requiere el esquema desplegado en Production y una prueba de aceptación independiente.

## Comprobación

Compilar Release y Debug. Revisar en el producto Release el plist y los permisos de firma. Probar el arranque y confirmar que la administración familiar omite el acceso a la demostración.
