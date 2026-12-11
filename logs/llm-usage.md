# Registro de consumo LLM

Formato de [LLM_USAGE_METRICS.md](../LLM_USAGE_METRICS.md). Las filas T son
módulos transversales. Se registró el trabajo de tooling, métricas y los turnos recientes de M6.
Queda pendiente reconstruir los períodos anteriores de la app.

Fuente: contadores del JSONL local de Codex, sesión
`01a222d2-9919-79c0-8a5a-f4e8dc58ce6c`. Las marcas de tiempo del origen
están en UTC. El plan y el coste se dejan vacíos hasta contar con datos
verificables para este proyecto.

| # | Module | Key deliverables | Done when | Agent | Agent Plan | Model / effort | Runs | Agent time | Elapsed time | Input tokens | Output tokens | Est. cost | Status | Evidence / notes |
|---|---|---|---|---|---|---|---:|---:|---:|---:|---:|---:|---|---|
| T1 | Herramientas para PDF | Generación y revisión reutilizables | Generar y revisar el manual y un informe | Codex |  | gpt-6.2-sol / medium | 1 | 2.4 min | 2.4 min | 1,488,014 (1,477,632 de caché) | 5,235 |  | Done | Manual 126 y ambos comandos verificados. Turno `01a25c0d-76b2-7cc2-ad12-46c5ae2306d2`. |
| T2 | Registro de consumo LLM | Extractor y registro por módulo | Extraer las métricas y registrar evidencia | Codex |  | gpt-6.2-sol / medium | 1 | 2.1 min | 2.1 min | 1,227,876 (1,220,096 de caché) | 3,942 |  | Done | Extractor probado con turno cerrado y activo. Manual 127. Turno `01a25c13-872a-7252-aaf2-55f91187f5d8`. |
| M6 | Sincronización y uso sin internet | Sincronización, retratos y alcancías compartidas | Aceptación de cierre en Debug | Codex | | gpt-6.1-terra / medium, gpt-6.2-sol / low, gpt-6.2-sol / medium | 12 (partial) | | | 32,488,205 (31,907,200 de caché) (partial) | 51,420 (partial) | | Done | Cierre confirmado por el creador. Los turnos medidos se enumeran abajo. |
| T3 | Ajustes de pantallas de ambos roles | Inicio, historial, carrusel, avisos y retiro | Compilar y revisar en iPhone | Codex | | gpt-6.2-sol / medium | 2 | | | 7,693,455 (7,667,200 de caché) (partial) | 10,253 (partial) | | In review | PDFs 132 y 133. Turnos `01a2617f-377d-7ae0-8044-950070170b25`, `01a26190-ee68-7483-bd21-2f2b6fec035e`; medición abierta. |
| T4 | Ajustes previos al módulo 7 | Textos, bienvenida y mesada | Revisar en iPhone | Codex | | gpt-6.2-sol / medium | 2 | | | 6,554,793 (6,539,008 de caché) (partial) | 8,546 (partial) | | In review | Compilación iOS correcta. PDFs 135 y 136. Turnos `01a26251-14e4-77b0-b10f-2c11e55f6d05`, `01a2625d-7c07-78e3-bd05-d3d13d5a3264`; medición abierta. |

### Cobertura de M6

Los totales son parciales: falta reconstruir los turnos anteriores del módulo
y cerrar la medición del turno en curso. El estado Done se refiere al módulo
en Debug.

- Foto inicial: `01a258ae-6777-72e1-9ae2-17b5229db858`.
- Consulta sin red: `01a25be9-fbb2-7e62-984c-78464a8a6ad4`.
- Consulta sin red en ambos roles: `01a25bf6-1a96-7fc1-9084-62bb60141b7e`.
- Operaciones sin red: `01a25c2e-7d4c-7723-a20f-d395d8e10e4f`.
- Conexión de Xcode: `01a25c69-aa62-7a63-833d-c903f7e748c3`.
- Foto actual del miembro: `01a2613d-c412-7763-b357-96398c1948f0`.
- Autoría de la foto: `01a26144-4b82-7223-bde4-91be3f486735`.
- Documentación de CloudKit: `01a2614d-b156-7092-87e1-760b33e9a488`.
- Diagnóstico interrumpido: `01a26151-fcb7-7783-9f8a-c8acb1520755`.
- Eliminación de alcancía compartida: `01a26159-06ef-75a1-b421-1cd7ac364a03`.
- Cierre en Debug: `01a2615c-e512-7b13-9fcd-8995641d592d`.
- Verificación documental y de métricas: `01a26164-4395-7f13-99e1-9b0961378681`.
