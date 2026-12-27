# Preparación de inglés estadounidense

## Cambios solicitados y aplicados

Se prepararon 158 traducciones preliminares con frases sencillas y una herramienta para revisar parámetros y posibles textos pendientes. La traducción completa y el selector aún no están listos. No se activó inglés para evitar pantallas mezcladas.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/              Configuración y compilación de la aplicación
Alcancia/
  Localizable.xcstrings         Catálogo de textos activos en español
```

## Mapa de archivos

- `localization/en-US-draft.json`: traducciones preliminares fuera de la app.
- `tooling/audit_localization.py`: revisión reutilizable de parámetros y posibles textos sin extraer.
- `AGENTS.md`: estado y trabajo pendiente de internacionalización.

## Cómo funciona el borrador

Ruta: localization/en-US-draft.json · style-guides: nombres claros y textos comprensibles

Cada clave identifica el texto actual en español y su valor contiene la propuesta en inglés. Los nombres y conceptos que escribe cada familia no se traducen automáticamente.

```json
{
  "Elige una alcancía": "Choose a savings jar",
  "Dinero que tienes": "Money you have"
}
```

Cuando un texto incluye `%@`, ese marcador representa un dato variable. Debe conservarse en la traducción para que, por ejemplo, el nombre de una persona aparezca correctamente.

## Comprobación reutilizable

Ruta: tooling/audit_localization.py · style-guides: funciones pequeñas y nombres descriptivos

```python
FORMAT = re.compile(r"%(?:\d+\$)?(?:@|[diuf])")
```

La herramienta compara los marcadores del original y su traducción, y busca posibles textos en las vistas Swift. Es una ayuda: no encuentra necesariamente todos los mensajes construidos dinámicamente ni sustituye la revisión de las pantallas y notificaciones.

## Pendientes

Traducir y revisar los textos restantes, adaptar mensajes dinámicos y notificaciones, probar formatos y pluralización, e incorporar un selector persistente para ambos roles que siga por defecto el idioma del iPhone. Mantener el idioma desactivado hasta verificar que los recorridos sean comprensibles y coherentes.
