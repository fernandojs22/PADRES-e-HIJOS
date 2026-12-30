# Herramienta de verificaciones

## Cambios solicitados y aplicados

Se creó una herramienta para evitar repetir los pasos de compilación y pruebas. Permite ejecutar únicamente la comprobación relevante o la revisión completa después de cambios grandes. Conserva los registros y reutiliza la compilación temporal cuando está disponible.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/       Proyecto y esquema de la aplicación
Alcancia/                 Código funcional de iPhone y iPad
AlcanciaTests/            Pruebas locales y de rendimiento
security/authorization/   Pruebas de autorización
```

## Herramienta nueva

Ruta: tooling/verify_project.py · style-guides/python.md: nombres claros y funciones pequeñas

El programa construye comandos de Xcode y Swift, ejecuta cada paso en secuencia y guarda su salida en una carpeta temporal. Para las pruebas de Xcode conserva la firma necesaria para iniciar CloudKit. Un fallo devuelve un código distinto de cero y muestra las últimas líneas del registro.

```python
if mode in ('build', 'full'):
    result.extend(builds)
if mode in ('test', 'full'):
    result.append(('xcode-tests', tests))
if mode in ('security', 'full'):
    result.append(('authorization', security))
```

## Uso y límites

Ruta: README.md y tooling/README.md · style-guides/markdown.md: instrucciones reproducibles

El modo `build` compila Debug y Release. `test` permite ejecutar toda la suite o seleccionar una prueba; `security` ejecuta autorización. `full` realiza los tres pasos sin filtrar pruebas. Usa `--plan` para revisar los comandos antes de ejecutarlos. Los ejemplos y la selección del simulador están en el README.

Las verificaciones completas siguen siendo obligatorias para cambios grandes. La caché puede desaparecer cuando el sistema limpie sus archivos temporales; el tiempo depende de Xcode y del simulador. Ninguna prueba local confirma por sí sola la sincronización entre cuentas reales.

## Verificación

Se comprobaron la sintaxis, los planes de ejecución y el rechazo de parámetros incompatibles. Se ejecutó la herramienta en modo `security`; las 13 pruebas de autorización pasaron. No se volvió a ejecutar la suite completa porque este cambio no altera el código de la app.
