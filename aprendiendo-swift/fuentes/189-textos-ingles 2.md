# Ampliación del borrador en inglés

## Cambios solicitados y aplicados

Se amplió el borrador a 398 frases en inglés estadounidense, incluyendo controles de las pantallas, avisos y plantillas con valores variables. Aún faltan integrar y comprobar todos los textos y el selector de idioma; el inglés no está activado en la app.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/               Proyecto y configuraciones de compilación
Alcancia/Localizable.xcstrings   Catálogo activo en español
```

## Mapa de archivos

- `localization/en-US-draft.json`: propuestas en inglés para textos y notificaciones.
- `tooling/audit_localization.py`: ayuda a localizar textos pendientes y validar sus parámetros.
- `AGENTS.md`: recoge el avance y las tareas pendientes.

## Traducciones y valores variables

Ruta: localization/en-US-draft.json · style-guides: textos claros y nombres descriptivos

Los valores `%@` representan información que la app incorpora, por ejemplo el nombre de una alcancía. Los marcadores deben conservarse en el orden correcto al conectar cada mensaje.

```diff
+  "Poner dinero": "Add money",
+  "Anotar un gasto": "Record spending",
+  "Retirar a %@": "Remove %@"
```

## Auditoría de traducciones

Ruta: tooling/audit_localization.py · style-guides: funciones pequeñas y nombres claros

```diff
-    missing = sorted(candidates - set(catalog))
+    missing = sorted(candidates - set(draft))
```

La comparación usa el borrador para identificar qué literales todavía no tienen una propuesta. La herramienta también revisa que las plantillas conserven sus marcadores. No sustituye la revisión manual de expresiones Swift, mensajes dinámicos y notificaciones.

## Pendiente

Conectar las traducciones, terminar los mensajes variables, añadir el selector persistente en ambos perfiles y revisar los recorridos en inglés y español, incluidas fechas, notificaciones y textos introducidos por la familia.
