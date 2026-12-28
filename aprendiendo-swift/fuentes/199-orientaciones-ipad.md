# Orientaciones de iPhone e iPad

## Cambios solicitados y aplicados

Para subir el rediseño a TestFlight, Apple exigió declarar las orientaciones compatibles con multitarea en iPad. Se agregó esa configuración sin cambiar las pantallas ni sus datos.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                 Proyecto y configuración de compilación
Alcancia/                           Pantallas y lógica de la aplicación
Configuracion/CloudKit.plist        Capacidades y orientaciones de la app
AlcanciaTests/                      Pruebas automatizadas
```

## Mapa de archivos y explicación

### Configuración de orientaciones

Ruta: Configuracion/CloudKit.plist · style-guides: configuración explícita y comprensible

La clave general y la variante de iPad enumeran las cuatro orientaciones exigidas por Apple. La variante de iPhone conserva vertical y las dos horizontales. El sistema consulta la variante correspondiente al dispositivo. Las líneas añadidas aparecen en verde.

```diff
@@ -9,4 +9,24 @@
 	<key>CKSharingSupported</key>
 	<true/>
+	<key>UISupportedInterfaceOrientations</key>
+	<array>
+		<string>UIInterfaceOrientationPortrait</string>
+		<string>UIInterfaceOrientationPortraitUpsideDown</string>
+		<string>UIInterfaceOrientationLandscapeLeft</string>
+		<string>UIInterfaceOrientationLandscapeRight</string>
+	</array>
+	<key>UISupportedInterfaceOrientations~ipad</key>
+	<array>
+		<string>UIInterfaceOrientationPortrait</string>
+		<string>UIInterfaceOrientationPortraitUpsideDown</string>
+		<string>UIInterfaceOrientationLandscapeLeft</string>
+		<string>UIInterfaceOrientationLandscapeRight</string>
+	</array>
+	<key>UISupportedInterfaceOrientations~iphone</key>
+	<array>
+		<string>UIInterfaceOrientationPortrait</string>
+		<string>UIInterfaceOrientationLandscapeLeft</string>
+		<string>UIInterfaceOrientationLandscapeRight</string>
+	</array>
 	<key>UIBackgroundModes</key>
 	<array>
```

### Verificación

Ruta: Alcancia.xcodeproj/project.pbxproj · esquema y configuraciones de compilación

La sintaxis del archivo se verificó con las herramientas de Apple. Las pruebas automatizadas existentes finalizaron antes de este cambio de configuración. Se debe inspeccionar el paquete final y confirmar la aceptación de Apple y el comportamiento al girar el iPad.
