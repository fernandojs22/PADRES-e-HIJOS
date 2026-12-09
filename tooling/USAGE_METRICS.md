# Registrar el consumo de Codex

## Cambios solicitados y aplicados

El registro del proyecto sigue la guía LLM_USAGE_METRICS.md. Una herramienta
resume los contadores por turno y permite completar una fila por módulo sin
copiar la conversación ni volver a leerla dentro del modelo.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj  Proyecto de iOS ajeno a la medición de tokens
```

## Mapa de archivos

- `tooling/codex_usage.py` calcula los totales de los turnos seleccionados.
- `logs/llm-usage.md` conserva las filas de los módulos del proyecto.
- `LLM_USAGE_METRICS.md` define las columnas y las reglas de medición.

## Consultar los contadores desde Terminal

Ruta: tooling/codex_usage.py · Guía Python, línea de comandos y funciones con propósito definido

Desde la raíz del repositorio, indica el archivo local de sesión y uno o más
identificadores de turno. Este comando usa Python 3.11 o posterior y solo
necesita la biblioteca estándar.

```sh
python3 tooling/codex_usage.py /ruta/sesion.jsonl ID_TURNO_1 ID_TURNO_2
```

La herramienta lee la diferencia entre los contadores acumulados de inicio
y fin. El total de entrada incluye la parte leída de caché. El total de
salida incluye el razonamiento registrado por Codex. Los segundos de agente
suman la duración de los turnos. Los segundos transcurridos incluyen la
espera entre turnos. El registro usa UTC para las marcas de tiempo.

## Actualizar la fila de un módulo

Copia las cifras a logs/llm-usage.md. Incluye las correcciones y reintentos
del módulo. Si faltan datos, deja la celda vacía o añade partial al total
incompleto. Usa un cero únicamente cuando lo mida el registro. Los costes
de los ejemplos de la guía pertenecen a otro proyecto. Calcula un coste
estimado solo cuando tengas una base verificable para este proyecto.

El turno en curso solo aparece como parcial. Una vez finalizado, vuelve a
consultarlo y actualiza la misma fila. Antes de marcar Done, anota la
prueba, el commit o el PR que acredita el resultado.

## Comprobación

El extractor se ejecutó con un turno cerrado y con el turno en curso. El
primero devolvió los tiempos y el segundo marcó los totales como parciales.
