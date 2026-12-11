# Release sin acceso a la demostración

## Cambios solicitados y aplicados

Release deja de abrir la selección de roles de la demostración. Muestra un aviso provisional hasta integrar el flujo de iCloud. AGENTS.md registra que la versión de publicación debe usar el diseño y el recorrido aprobados en Debug.

## Estructura visual del proyecto Xcode

```text
Alcancia/
`-- AlcanciaApp.swift  Selecciona la pantalla inicial de cada configuración
```

## Mapa de archivos del proyecto

AlcanciaApp.swift define la pantalla raíz. AGENTS.md conserva el requisito de publicación y sus verificaciones.

## Cambiar la entrada de Release

Ruta: Alcancia/AlcanciaApp.swift · Guía Swift, compilación condicional

```diff
       #else
-        RoleSelectionView()
+        ContentUnavailableView(
+          "Cofre de Sueños", systemImage: "icloud",
+          description: Text("El acceso familiar con iCloud aún no está disponible en esta compilación."))
           .preferredColorScheme(.light)
       #endif
```

La rama de Release muestra información y carece de botones hacia las pantallas de ejemplo. La sesión de iCloud sigue entrando desde la rama de Debug. Antes de distribuir la app se debe conectar esa sesión a Release y probarla en TestFlight.
