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
| T5 | Acceso, cotitulares y metas | Recuperación, permisos, operaciones y borrado | Validar con dos cuentas iCloud | Codex | | gpt-6.2-sol / medium | 4 (partial) | | | 16,408,444 (16,247,424 de caché) (partial) | 20,902 (partial) | | In review | PDFs 137 a 140. Recuperación confirmada por la familia. Turnos `01a26270-a4ca-7263-a52c-e665a1307b80`, `01a26274-1d2e-7060-8039-86fa679e4304`, `01a2627d-bf3e-73c1-88aa-e8a7e892c888` y `01a26280-a905-7a63-abc4-81471b1b1508`. |
| T6 | Botones de detalle de alcancía | Estilo compartido con Inicio | Compilar y revisar en simulador | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 3,646,013 (3,621,504 de caché) (partial) | 4,595 (partial) | | Done | Debug compiló. Botones verificados en el simulador, captura 141 y PDF 141. Turno `01a262b6-cc77-79f2-9809-07d29c829b1a`. |
| T7 | Release sin demostración | Retirar acceso y registrar requisito de iCloud | Verificar el arranque Release en simulador | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 1,517,188 (1,512,192 de caché) (partial) | 2,004 (partial) | | Done | Release compiló. Captura y PDF 142. Turno `01a262ca-3f93-7fc0-b882-70743513f5c5`. |
| T8 | Cotitular en Inicio y registro | Selector de alcancías, perfil y avatar inicial | Probar revocación y reincorporación entre iPhone | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 3,184,954 (3,157,632 de caché) (partial) | 10,926 (partial) | In review | Debug compiló para iOS y Simulator. Perfil y avatares verificados en Simulator. PDF 143. Turno `01a262d0-364f-7433-9bf1-d1804704dc87`. |
| T9 | Sincronización de Inicio y accesos | Gesto y permisos por alcancía | Probar cambios entre iPhone | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 1,668,473 (1,654,784 de caché) (partial) | 6,323 (partial) | | In review | Compilación iOS Debug y PDF 144. Turno `01a262e0-bf82-7441-bedc-73eb72b58b73`. |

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
