# Etiqueta del idioma inglés

## Cambios solicitados y aplicados

La opción de idioma muestra Inglés en español y English en inglés. La preferencia guardada sigue siendo `en`; el cambio solo afecta la etiqueta visible. La versión de la app permanece en 1.8.6 y la compilación prevista es la 9.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/                Proyecto, versión y configuración
Alcancia/
  ProfileExampleView.swift        Selector de idioma de ambos roles
  Localizable.xcstrings           Etiquetas traducidas del selector
AlcanciaTests/AlcanciaTests.swift Verificación de las traducciones
```

## Mapa de archivos y explicación

### Etiqueta del selector

Ruta: Alcancia/ProfileExampleView.swift · style-guides/swift.md: nombres claros y cambios mínimos

La etiqueta visible cambia, pero `.tag("en")` conserva el identificador utilizado por la app para guardar la preferencia.

```diff
           Text("Español").tag("es")
-          Text("English (United States)").tag("en")
+          Text("English").tag("en")
         }
```

### Pruebas del catálogo

Ruta: AlcanciaTests/AlcanciaTests.swift · style-guides/swift.md: pruebas de comportamiento

Las pruebas comprueban el texto que corresponde a cada idioma.

```diff
     XCTAssertEqual(AppLanguage.text("Poner dinero", locale: Locale(identifier: "es_DO")), "Poner dinero")
+    XCTAssertEqual(AppLanguage.text("English", locale: Locale(identifier: "en_US")), "English")
+    XCTAssertEqual(AppLanguage.text("English", locale: Locale(identifier: "es_DO")), "Inglés")
     let template = AppLanguage.text(
```

### Nueva entrada de traducción

Ruta: Alcancia/Localizable.xcstrings · style-guides: lenguaje consistente

La nueva clave tiene valores para español e inglés. Se presenta en negro porque es un bloque nuevo.

```json
{
  "English": {
    "localizations": {
      "es": { "stringUnit": { "state": "translated", "value": "Inglés" } },
      "en": { "stringUnit": { "state": "translated", "value": "English" } }
    }
  }
}
```

## Verificación

Debug y Release compilaron y se aprobaron 26 pruebas. Se verificaron las
traducciones y se exportó la compilación 1.8.6 (9) con CloudKit y avisos en
Production. Apple confirmó la subida y mostraba la compilación en procesamiento;
esto no significa que ya esté disponible para los grupos de prueba.
