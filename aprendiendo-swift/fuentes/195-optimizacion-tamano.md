# Optimización de recursos y tamaño de la app

## Cambios solicitados y aplicados

Se revisaron cinco imágenes de propuestas, se preservaron sus archivos y se excluyeron del paquete de la aplicación. Se ajustó la resolución de siete ilustraciones y se conservaron sus originales. También se consultó el informe del build anterior en App Store Connect.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/project.pbxproj     Define los recursos incluidos en el target
Alcancia/
  AssetsPropuestas/                   Diseños conservados fuera de la app compilada
  Assets.xcassets/                    Ilustraciones usadas por la app
  Resources/                          Audio local de la celebración
AlcanciaTests/                        Pruebas automatizadas de la aplicación
```

## Mapa de archivos y explicación

### Exclusión de recursos de referencia

Ruta: Alcancia.xcodeproj/project.pbxproj · style-guides: configuración clara y mantenible

Xcode sincroniza la carpeta del proyecto con el target. `membershipExceptions` es la lista de archivos que se conservan en la carpeta, pero que no se agregan al paquete. Al revisar las referencias del código no se hallaron usos de estas cinco propuestas. La exclusión anterior del video continúa vigente. Las líneas nuevas aparecen en verde.

```diff
@@ -36,7 +36,12 @@
 
 /* Begin PBXFileSystemSynchronizedBuildFileExceptionSet section */
-		F19200000000000000000001 /* Video original fuera del paquete */ = {
+		F19200000000000000000001 /* Recursos de referencia fuera del paquete */ = {
 			isa = PBXFileSystemSynchronizedBuildFileExceptionSet;
 			membershipExceptions = (
+				"AssetsPropuestas/Iconos/cofre-azul-anterior-1024.png",
+				"AssetsPropuestas/Iconos/opcion-1-alcancia.png",
+				"AssetsPropuestas/Iconos/opcion-2-familia.png",
+				"AssetsPropuestas/Iconos/opcion-3-cofre.png",
+				"AssetsPropuestas/Mockups/administrador-registrar-gasto.png",
 				Resources/celebracion-meta.mp4,
 			);
@@ -49,5 +54,5 @@
 			isa = PBXFileSystemSynchronizedRootGroup;
 			exceptions = (
-				F19200000000000000000001 /* Video original fuera del paquete */,
+				F19200000000000000000001 /* Recursos de referencia fuera del paquete */,
 			);
 			path = Alcancia;
```

### Imágenes del catálogo

Ruta: Alcancia/Assets.xcassets/ · style-guides: preservar calidad visual y recursos locales

Siete ilustraciones se redujeron proporcionalmente a 768 píxeles en su lado mayor, sin cambiar sus nombres ni borrar la transparencia. Esto reduce píxeles, por lo que se revisó su apariencia a tamaño de interfaz; se recomienda revisarlas también en un iPhone. El icono conserva 1024 píxeles.

Ruta: design/assets/originales-antes-optimizacion/ · copias originales

Esta carpeta conserva las siete imágenes anteriores, de modo que se pueden volver a utilizar si un futuro diseño necesita más detalle.

### Informe de Apple

Ruta: README.md · style-guides/markdown.md: instrucciones reproducibles

En App Store Connect, abrir TestFlight, seleccionar iOS Builds y el build, después Build Metadata y App File Sizes. El build 1.8.6 (9) indica para iPhone 15 Pro Max y XS Max 22.2 MB de descarga y 25.9 MB instalado. La optimización aún es local: el tamaño nuevo se sabrá cuando Apple procese un build posterior. El informe de Xcode al exportar variantes sirve como estimación.

## Verificación

Comparación visual antes y después en tamaño de interfaz, revisión de referencias y comprobación de recursos en compilación. Comprobar la bienvenida, perfiles y celebración en iPhone antes de distribuir.
