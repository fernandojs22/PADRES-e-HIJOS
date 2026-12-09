# Registro de consumo LLM

Formato de [LLM_USAGE_METRICS.md](../LLM_USAGE_METRICS.md). Las filas T son
módulos transversales. Esta primera carga cubre el trabajo de tooling y
métricas. Queda pendiente reconstruir los módulos anteriores de la app.

Fuente: contadores del JSONL local de Codex, sesión
`01a222d2-9919-79c0-8a5a-f4e8dc58ce6c`. Las marcas de tiempo del origen
están en UTC. El plan y el coste se dejan vacíos hasta contar con datos
verificables para este proyecto.

| # | Module | Key deliverables | Done when | Agent | Agent Plan | Model / effort | Runs | Agent time | Elapsed time | Input tokens | Output tokens | Est. cost | Status | Evidence / notes |
|---|---|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---|---|
| T1 | Herramientas para PDF | Generación y revisión reutilizables | Generar y revisar el manual y un informe | Codex |  | gpt-6.2-sol / medium | 1 | 2.4 min | 2.4 min | 1,488,014 (1,477,632 de caché) | 5,235 |  | Done | Manual 126 y ambos comandos verificados. Turno `01a25c0d-76b2-7cc2-ad12-46c5ae2306d2`. |
| T2 | Registro de consumo LLM | Extractor y registro por módulo | Extraer las métricas y registrar evidencia | Codex |  | gpt-6.2-sol / medium | 1 | 2.1 min | 2.1 min | 1,227,876 (1,220,096 de caché) | 3,942 |  | Done | Extractor probado con turno cerrado y activo. Manual 127. Turno `01a25c13-872a-7252-aaf2-55f91187f5d8`. |
| M6 | Sincronización y uso sin internet | Cola en iPhone y sincronización al reconectar | Prueba en modo avión con ambos roles y sin duplicados | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 7,689,671 (7,639,936 de caché) (partial) | 21,515 (partial) | | In progress | Solo se contabilizó el turno actual. Compilación e instalación en 15 Pro Max y prueba local de reglas; falta validar sin red en ambos iPhone. Turno `01a25c2e-7d4c-7723-a20f-d395d8e10e4f`. |
