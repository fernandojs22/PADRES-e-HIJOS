# Instrucciones para Claude

Este archivo se creó a partir de `AGENTS.md`, el archivo de agente que usa
Codex. `AGENTS.md` es la memoria completa del proyecto: planificación,
decisiones, estado y pendientes. Aquí queda lo esencial para trabajar.

## Relación con `AGENTS.md`

- Antes de cambiar una función, buscar su sección en `AGENTS.md` y leerla.
  Es un archivo largo: usar los títulos para ir a la parte necesaria.
- Cuando un cambio amerite actualizar el agente, actualizar **siempre los dos
  archivos** en la misma tarea: el detalle en `AGENTS.md` y, si afecta lo que
  se resume aquí, también `CLAUDE.md`.
- Si los dos archivos se contradicen, vale `AGENTS.md`. Corregir este.
- Volver a leer `AGENTS.md` justo antes de editarlo, porque Codex también
  escribe en él.

## Qué es el proyecto

**Cofre de Sueños** (proyecto de Xcode `Alcancia`) es una app de iOS en SwiftUI
que funciona como alcancía familiar con dinero ficticio. Nació para apoyar al
hijo del creador, que es autista, a aprender a usar el dinero, y también sirve
al resto de la familia. La experiencia debe ser clara, predecible, accesible y
adaptable a preferencias sensoriales. No prometer resultados terapéuticos.

Hay dos roles, que dependen de la función y no de la edad ni del parentesco:

- **Administrador:** crea alcancías personales y compartidas, registra
  depósitos y gastos, administra metas, miembros y permisos.
- **Miembro:** consulta su alcancía e historial, anota sus gastos, administra
  sus metas y ve las compartidas autorizadas. Con el permiso **Cotitular**
  también puede poner dinero en la suya y registrar depósitos y gastos en las
  compartidas autorizadas.

## Fases y alcance

1. **Alcancía:** es el único alcance activo.
2. **Responsabilidades:** tareas, recompensas y medallas. Solo planificación.
3. **Mi bolsillo:** efectivo, devuelta y gastos con tarjeta. Solo planificación.

Firebase, Android, el panel web y Alexa también son planificación. No
implementarlos sin autorización del creador. La adaptación a iPad está en curso.

Estado y pendientes al crear este archivo (27 de diciembre de 2026); confirmar
los vigentes en `AGENTS.md`:

- Módulos 7, 8 y 9 cerrados en Release. La última compilación registrada en
  TestFlight es 1.0.0 (10): prueba de 60 días en todos los entornos, pantalla de
  compra infantil y «Prueba de StoreKit» solo en Debug. Falta validar allí la
  compra, la restauración y la entrada del administrador y del miembro. El
  reembolso de prueba solo se puede validar con la 1.0.0 (9).
- Pendiente la validación entre dos cuentas de iCloud en CloudKit Production.
- La app sigue el modo oscuro del sistema. Usar colores de `Palette` o
  `ClassicPalette`, nunca `.white` como fondo: reglas en «Interfaz y activos»
  de `AGENTS.md`. Falta probarlo en dispositivos reales.
- Pendiente la revisión visual de los dos idiomas.
- El diseño infantil aprobado está implementado en iPhone y iPad. Sus piezas
  comunes están en `Alcancia/Design/`; reusarlas y no agregar fondos PNG.
  Las pantallas pendientes usan `Design/DreamPage.swift` (una columna en
  iPhone, dos en iPad horizontal). La foto y los accesos de la alcancía
  compartida conservan el diseño anterior.
- Hay dos líneas gráficas, infantil (`Design/`) y sencilla (`Classic/`). No
  cambiarlas ni mezclarlas: reglas en «Las dos líneas gráficas» de `AGENTS.md`.
- El administrador puede elegir en Mi perfil el «Modo sencillo», con las
  pantallas anteriores de `Alcancia/Classic/`. Un cambio funcional en sus
  pantallas debe aplicarse en los dos diseños.

## Reglas del producto que no se deben romper

- El saldo siempre se calcula como créditos menos gastos. No guardar ni
  sincronizar un campo de saldo.
- Guardar los importes como `Int` en unidades menores (centavos), nunca `Double`.
- El historial es un libro mayor: corregir con un movimiento compensatorio, sin
  editar ni borrar el original.
- Cada operación lleva un identificador estable. Un reintento no la duplica.
- La interfaz no es un control de seguridad: comprobar cuenta, familia, rol,
  permiso vigente y destino en cada operación.
- Mostrar como pendiente lo que iCloud aún no confirma.
- Tratar los datos familiares e infantiles como sensibles. No incluir
  analítica, publicidad ni SDK de terceros sin revisión explícita, ni exponer
  secretos o datos personales en registros o capturas.
- Usar datos ficticios en las pruebas.

Antes de tocar permisos, comparticiones, sincronización, un endpoint o el
esquema de datos, leer `security/AGENTS.md`.

## Dónde está cada cosa

| Ruta | Contenido |
| --- | --- |
| `Alcancia/` | Código Swift, recursos y catálogo de idiomas |
| `Alcancia/Design/` | Piezas visuales comunes: paisajes, tarjetas y navegación |
| `AlcanciaTests/`, `Pruebas/` | Pruebas automatizadas |
| `security/` | Reglas de seguridad, validaciones y paquete `authorization` |
| `design/` | Maquetas y activos |
| `localization/` | Traducciones al inglés |
| `style-guides/` | Guías de Swift, JSON y Markdown |
| `tooling/` | Herramientas reutilizables y su manual |
| `aprendiendo-swift/` | PDF que explican cada cambio |
| `README.md` | Configurar, ejecutar, verificar y resolver problemas |
| `CHANGELOG.md` | Registro de correcciones |

## Compilar y probar

Requiere una Mac con Xcode. Cambiar el simulador por uno instalado.

```sh
xcodebuild test -project Alcancia.xcodeproj -scheme Alcancia \
  -destination 'platform=iOS Simulator,name=iPhone 17'
swift test --package-path security/authorization
```

- Antes de entregar cambios en la app, compilar **Debug y Release** e informar
  ambos resultados. Si algo está bloqueado, decir la causa.
- Ejecutar las dos suites completas después de cambios grandes.
- CloudKit entre cuentas, los avisos y TestFlight se validan en dispositivos
  reales. No darlos por probados con las pruebas locales.

## Al hacer cambios

- Seguir las guías de `style-guides/`. Usar nombres en inglés en el código.
- Escribir la interfaz en español dominicano, con traducción a inglés de
  Estados Unidos en `Alcancia/Localizable.xcstrings`.
- Cuidar Dynamic Type, VoiceOver, contraste y Reducir movimiento. El azul es el
  color principal.
- Para cambios de pantallas, mostrar una captura real del simulador y guardarla
  en `design/mockups/fase-1/`. No presentar imágenes generadas como capturas.
- No sobrescribir activos existentes. Integrar un icono solo cuando el creador
  lo haya elegido.
- Registrar cada corrección en `CHANGELOG.md`. La versión sigue
  `fase.módulo.corrección`; en las betas de 1.8.6 solo aumenta el build.
- Por cada cambio de código o configuración, crear un PDF en español en
  `aprendiendo-swift/`, con su Markdown en `aprendiendo-swift/fuentes/`.
  El formato exacto está en «Convenciones al comenzar el desarrollo» de
  `AGENTS.md`.
- Registrar el uso de modelos por módulo en `logs/llm-usage.md` según
  `LLM_USAGE_METRICS.md`. `tooling/codex_usage.py` solo lee registros de Codex;
  dejar vacíos los valores que no se conozcan.
- Reutilizar o ampliar lo que hay en `tooling/` antes de crear otro script.
