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
| T10 | Reapertura de sesión | Recuperación automática y copia local protegida | Verificar identidad y arranque en iPhone | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 5,322,380 (5,302,144 de caché) (partial) | 7,181 (partial) | | In review | Pruebas locales, compilación e Inicio comprobados en iPhone 15 Pro Max. Demora real pendiente. PDF 145. Turno `01a26799-4f91-7491-9afb-1c6976c32b87`. |
| T11 | Ajustes de registro, alcancías y perfiles | Navegación, movimientos, metas, conceptos e historial | Compilar y verificar registro y libro mayor | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 11,374,014 (11,030,656 de caché) (partial) | 19,330 (partial) | | In review | Registro verificado en simulador y pruebas locales del libro mayor aprobadas. Validación de iCloud pendiente. PDF y captura 146. Turno `01a267db-5506-7131-80f0-f30e88531e0a`. |
| T12 | Botones y demostración | Estilo visual y acceso aislado en Debug | Compilar y verificar en iPhone | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 5,325,682 (5,304,192 de caché) (partial) | 4,958 (partial) | | In review | Pantalla anterior revisada en Mirror. Compilación Debug aprobada y PDF 147. Turno `01a267fd-71f2-7122-a6b5-1b264427333a`. |
| T13 | Detalle desde movimientos recientes | Navegación y estado de reversos | Verificar desde Inicio en iPhone | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 4,408,946 (4,391,680 de caché) (partial) | 3,175 (partial) | | Done | Compilación instalada y navegación verificada en iPhone 15 Pro Max. PDF 148. Turno `01a26811-078b-7b70-a857-5bd3e6eac11c`. |
| T14 | Invitaciones reales en Alcancías | Trasladar la lista y conectar CloudKit | Verificar estados en iPhone | Codex | | gpt-6.2-sol / medium | 1 (partial) | | | 5,573,426 (5,549,056 de caché) (partial) | 6,442 (partial) | | Done | Compilación instalada y lista real verificada en iPhone 15 Pro Max. La cancelación no se ejecutó. PDF 149. Turno `01a2681d-c6fc-7ae3-8932-db778511a7fd`. |
| T15 | Carga y cancelación de invitaciones | Consulta dirigida e historial de cancelaciones | Verificar compilación Debug | Codex | | | | | | | | | Done | Compilación firmada e instalada en iPhone 15 Pro Max. PDF 150. Contadores del turno principal pendientes. |
| T16 | Avatar de alcancía compartida | Selector común y autoría de CloudKit | Compilar para iOS | Codex | | | | | | | | | Done | Compilación Debug para iOS y PDF 151 verificados. Prueba entre cuentas y contadores del turno principal pendientes. |
| T17 | Acceso a alcancías compartidas | Publicación del alta y lectura del miembro | Compilar, instalar y abrir en ambos iPhone | Codex | | | | | | | | | Done | Debug firmado, instalado y abierto en ambos iPhone. PDF 152. Confirmación visual y contadores del turno principal pendientes. |
| T18 | Verificación de la foto compartida | Autoría y diagnóstico de CloudKit | Revisar Mirror, compilar e instalar | Codex | | | | | | | | | Done | Aviso observado en Mirror. Debug instalado en ambos iPhone. PDF 153. Nueva selección y contadores del turno principal pendientes. |
| T19 | Guardar foto y regresar | Formulario independiente y revisión de navegación | Compilar e instalar Debug | Codex | | | | | | | | | Partial | Compilación y arranque en simulador e instalación en XS Max verificados. El 15 Pro Max no estaba disponible. PDF 154. Contadores del turno principal pendientes. |
| T20 | Recuperar alcancía compartida | Descubrimiento de zonas y republicación | Compilar e instalar en ambos iPhone | Codex | | | | | | | | | Partial | Debug firmado e instalado en ambos iPhone. XS Max bloqueado al abrir. PDF 155. Contadores del turno principal pendientes. |
| T21 | Carga temprana de compartidas | Mostrar permisos confirmados y acortar el primer reintento | Compilar e instalar en XS Max | Codex | | | | | | | | | Partial | Debug firmado e instalado en XS Max. PDF 156. Medición del carrusel y contadores del turno principal pendientes. |
| T22 | Abrir invitación con código | Reutilizar enlace privado y confirmación de iCloud | Compilar y probar el reconocimiento de enlaces | Codex | | | | | | | | | Partial | Debug compilado y siete comprobaciones del lector aprobadas. PDF 157. Aceptación entre cuentas y contadores del turno principal pendientes. |
| T23 | Interruptores de notificaciones | Preferencias privadas por familia e inventario de avisos | Compilar y verificar persistencia | Codex | | | | | | | | | Partial | Compilación Debug y persistencia de preferencias verificadas. PDF 158. Prueba entre cuentas y contadores del turno principal pendientes. |
| T24 | Organizar perfil de administrador | Salida local, datos del perfil y alcancías por miembro | Compilar Debug | Codex | | | | | | | | | Partial | Compilación Debug y PDF 159 verificados. iPhone administrador no disponible. Contadores del turno principal pendientes. |
| T25 | Filtros y pestañas | Metas, orden de alcancías y sincronización manual | Compilar e instalar en iPhone | Codex | | | | | | | | | Partial | Debug instalado y filtros y navegación de administrador comprobados en el 15 Pro Max. PDF 160. Prueba del gesto en ambos roles y contadores pendientes. |
| T26 | Flujo real en Release | Arranque compartido, iCloud y diagnóstico solo Debug | Compilar, inspeccionar, instalar y abrir | Codex | | | | | | | | | Done | Debug y Release compilaron. Release con firma de desarrollo instalada y abierta en el 15 Pro Max. PDF 161. Contadores del turno principal pendientes. |
| T27 | Menú del perfil | Icono en el encabezado del administrador | Compilar Debug | Codex | | | | | | | | | Done | Debug compilado y cambio en la vista compartida con Release. PDF 162. Contadores del turno principal pendientes. |
| T28 | Módulo 7 y confirmación del depósito | Mostrar estado por identificador | Probar Release y aislamiento local | Codex | | | | | | | | | Done | Depósito ficticio verificado en iPhone, un solo movimiento y avisos pendiente y guardado. Pruebas locales aprobadas. PDF 163. Contadores del turno principal pendientes. |
| T29 | Mesada y avatares | Importe sugerido, acceso a metas y avatares del historial | Compilar Debug | Codex | | | | | | | | | Done | Compilación Debug verificada. PDF 164. Prueba visual y contadores del turno principal pendientes. |
| T30 | Regresar de Metas a Inicio | Mantener estable la identidad de las pestañas | Compilar e intentar instalar en ambos miembros | Codex | | | | | | | | | Partial | Debug y Release compilados. PDF 165. Instalación por red y prueba visual pendientes. Contadores del turno principal pendientes. |
| T31 | Aviso de Avatar en Xcode | Limpiar copias sin asignar | Compilar catálogo de recursos | Codex | | | | | | | | | Done | Actool compiló sin la advertencia. Originales conservados. Contadores del turno principal pendientes. |
| T32 | Perfil del miembro | Ordenar opciones y preparar la salida | Compilar Debug | Codex | | | | | | | | | Done | Debug compilado y PDF 166. Prueba en iPhone y contadores del turno principal pendientes. |
| T33 | Aplicar cambios de perfil | Botón de guardado y acceso de notificaciones del miembro | Compilar Debug | Codex | | | | | | | | | Done | Debug compiló. PDF 167. Prueba en iPhone y contadores del turno principal pendientes. |
| T34 | Avisos de sincronización | Confirmación breve y reloj por movimiento | Compilar ambas configuraciones y verificar el libro mayor | Codex | | | | | | | | | In review | Debug y Release compilados. Pruebas locales aprobadas. PDF 168. Validación entre cuentas y contadores del turno pendientes (partial). |
| M8 | Experiencia del miembro | Detalle de historial y metas compartidas | Verificar el recorrido Release entre dos cuentas | Codex | | | | | | | | | Done | El creador confirmó en ambos iPhone el gasto sin conexión sincronizado una sola vez, saldos iguales, desaparición del reloj, historial y metas. Debug y Release compilaron. PDF 169. Contadores pendientes (partial). |
| T35 | Campos y acciones de movimientos | Tamaños de texto y botones, guía de Cotitular | Compilar Debug y Release | Codex | | | | | | | | | Done | Ambas configuraciones compilaron. PDF 170 y prueba de Cotitular documentada para dos iPhone. Contadores pendientes (partial). |
| T36 | Selector de Cotitular y revisión de seguridad | Enlaces sin chevrón y destinos autorizados | Compilar Debug y Release, revisar autorización | Codex | | | | | | | | | Done | Ambas configuraciones compilaron y 13 pruebas locales de autorización pasaron. PDF 171. Revisión visual y contadores pendientes (partial). |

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
