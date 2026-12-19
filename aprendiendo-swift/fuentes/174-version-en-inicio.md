# Versión de la app en Inicio

## Cambios solicitados y aplicados

Ambos roles muestran Debug 1.8.0 o Release 1.8.0 en el encabezado de Inicio.
La versión sigue el formato fase, módulo y corrección. Esta compilación
establece la versión inicial solicitada.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/
`-- project.pbxproj  Configura las versiones de Debug y Release
Alcancia/
`-- HomeView.swift   Muestra la versión instalada en ambos roles
```

## Mapa de archivos

Xcode coloca la versión comercial en el paquete de la app. HomeView lee
ese valor para mostrar la versión instalada. Swift elige la etiqueta
Debug o Release al compilar, según la configuración del target.

### Configuración de la versión

Ruta: Alcancia.xcodeproj/project.pbxproj · Guía Markdown, identificadores técnicos en código

```diff
+				MARKETING_VERSION = 1.8.0;
```

El número de versión de cara al usuario se comparte entre Debug y Release.
El número interno de compilación empieza en 1.

### Encabezado de ambos roles

Ruta: Alcancia/HomeView.swift · Guía Swift, propiedad de nombre descriptivo

```diff
-        Text(workspace == nil ? "Datos de ejemplo" : "Inicio")
+        Text(workspace == nil ? "Datos de ejemplo" : buildVersion)
```

Ambos roles usan el mismo encabezado. La demostración conserva su rótulo.
Verificar la versión en el paquete generado para cada configuración y en
Inicio al instalarla.
