# Cambios

## Sin publicar

- La beta permite nuevamente entrar a las familias mientras se corrige y
  valida la disponibilidad de los productos de StoreKit.

- Se prepara la versión 1.0.0 (1) para las pruebas de StoreKit.

- El acceso del administrador consulta la prueba gratuita y la compra
  permanente mediante StoreKit. Se prepararon productos locales para probar
  una hora gratuita y un desbloqueo de US$0.99.

- En **Alcancías** (iPhone) todas las tarjetas miden igual, con o sin meta. Sin
  meta dicen «Sin metas definidas».

- En el diseño infantil, **Alcancías** muestra cuatro por página y **Metas** dos
  en progreso y dos completadas, las más recientes primero. El resto se ve al
  deslizar. La etiqueta «Personal» ya no sale cortada en iPhone y el filtro
  «Compartidas» se traduce al inglés.

- En el Inicio infantil del administrador, con más de cuatro alcancías se ven
  de cuatro en cuatro y se desliza para ver el resto. Asoma el borde de la
  página siguiente.

- **Mi perfil** abre con el teclado oculto en ambos roles y diseños.

- «Montos rápidos» y «Conceptos de depósito» pasan al diseño infantil, en claro
  y oscuro. Un concepto se quita con la papelera y una confirmación. El modo
  sencillo conserva las pantallas anteriores.

- Modo oscuro según la apariencia del sistema, para administrador y miembro,
  en el diseño infantil y el modo sencillo. La apariencia clara no cambia.

- Borrar los datos de la familia deja disponibles las alcancías personales
  válidas con saldo cero y conserva su acceso privado. La sincronización
  se inicia al confirmar el borrado.

- Los formularios enfocan el primer campo disponible y muestran el teclado
  adecuado en ambos diseños. Los campos numéricos ofrecen «Listo».

- Montos rápidos configurables para depósitos, retiros y metas en ambos
  diseños. Se guardan en CloudKit y los miembros usan los de su familia.

- Respaldo privado de género, año de nacimiento y conceptos de depósito
  en iCloud, con migración local y reintentos al recuperar la conexión.

- Ajustes iniciales de familia, registro y perfil.

- La mesada semanal pasa al diseño infantil en iPhone y iPad. Lo que se guarda
  no cambia y el modo sencillo conserva su pantalla.

- «Prepara tu perfil» y «Tu avatar» pasan al diseño infantil en iPhone y iPad.
  Los datos que piden no cambian. Se documentan las dos líneas gráficas.

- Se quita el aviso de Xcode «Traditional headermap style» del proyecto y del
  objetivo de pruebas (`ALWAYS_SEARCH_USER_PATHS = NO`).

- En iPhone angosto (390 pt) las pantallas del miembro ya no enciman piezas:
  Inicio, camino de la meta, detalle de alcancía y detalle de meta. La foto del
  perfil no se repite en grande en Inicio. iPad no cambia.

- El administrador puede elegir en Mi perfil el «Modo sencillo», que recupera
  las pantallas anteriores al diseño infantil. Los datos y permisos no cambian.
  Se corrige en ese modo la tarjeta de alcancía, que en iPad vertical no
  mostraba el nombre ni el saldo.

- Se añade una herramienta reutilizable para compilar y ejecutar pruebas
  seleccionadas o completas con registros breves y caché temporal.

- Se retira el acceso y las pantallas exclusivas de la demostración. La
  bienvenida, las invitaciones y los componentes reales se conservan.

- **1.8.6 (11):** se declaran las orientaciones de iPad requeridas para
  multitarea y validación de App Store Connect.

- **1.8.6 (11), en desarrollo:** el diseño infantil llega a recuperar acceso,
  invitaciones, crear alcancía, movimiento y edición, familia y miembros,
  notificaciones, sincronización y PIN. En el iPad estas pantallas usan
  paisajes grandes, letra un poco mayor y dos columnas en horizontal, para no
  dejar tanto espacio vacío. Son cambios visuales, sin imágenes nuevas.
  Pendiente validar en dispositivos el PIN de salida, unirse a una familia y
  VoiceOver.

- **1.8.6 (11), en desarrollo:** nuevo diseño infantil en iPhone y iPad para
  ambos roles, según las maquetas aprobadas: paisajes, tarjetas de color,
  camino hacia la meta, plan por semanas y resumen al completar una meta. Se
  puede elegir un dibujo para cada meta y usar importes y conceptos rápidos.
  Los paisajes se dibujan con código y no agregan imágenes al paquete.
  Pendiente validar el dibujo de la meta entre dos cuentas en CloudKit
  Production y revisar VoiceOver y texto grande en dispositivos.

- Se completan 12 textos que faltaban en el catálogo en inglés.

- **1.8.6 (11), en desarrollo:** inicia la adaptación a iPad con bienvenida
  de dos zonas, navegación lateral en ancho amplio y listas de alcancías y
  metas adaptables. Pendiente validar todos los recorridos en iPad.

- **1.8.6 (10):** se excluyen cinco propuestas sin uso del paquete y se
  ajusta la resolución de siete ilustraciones, conservando sus originales.
  Pendiente comprobar calidad en iPhone y medir el build en TestFlight.

- **1.8.6 (10):** la celebración de metas usa animación nativa y el audio
  separado del video original. El video se conserva en el proyecto y queda
  fuera del paquete.

- El selector muestra «Inglés» en español y «English» en inglés.

- Se restablece el idioma al cerrar una familia, se solicita el año de
  nacimiento, se simplifican los avatares y se muestran indicadores de espera.
  La tarjeta de invitación se mantiene durante la sincronización y el inglés
  usa «piggy bank». Pendiente validar el recorrido real en iPhone.

- Internacionalización en curso: selector local en ambos perfiles, idioma del
  iPhone por defecto, catálogo bilingüe y mensajes dinámicos revisados. Quedan
  las pruebas visuales completas y de avisos en iPhone antes de distribuirlo.

- **1.8.6 (9):** nombre corto bajo el icono, año de nacimiento opcional,
  avatares de animales y fototeca, y selección segura de alcancías. Pendiente
  verificar los recorridos en iPhone y completar la internacionalización.

- **1.8.6 (8):** celebración a pantalla completa para ambos roles, fecha de
  nacimiento con rueda en la misma pantalla, tarjeta de invitación al inicio,
  retiro de miembros desde su ficha y fechas en la actividad reciente.
  Pendiente de prueba en iPhone y de distribución.

- **1.8.6 (7):** conecta el avatar y el apodo del administrador al registro;
  simplifica género y fecha opcional, ajusta el carrusel y muestra la fecha de
  los movimientos. Los formularios usan «Monto» y una meta del miembro
  completada muestra el video de celebración. Pendiente de prueba en iPhone.

- **1.8.6** da más espacio al texto de las tarjetas del carrusel y al
  filtro de Metas con los tamaños de accesibilidad de iOS.
  El creador confirmó su prueba en Release y el cierre del módulo 9.
  [Preparación de la primera beta](README.md#preparar-la-primera-beta-en-testflight).

- **1.8.5** consulta cambios y prepara avisos nativos cuando iOS despierta
  la app, incluso si Inicio aún no está cargado.

- **1.8.4** prioriza las anulaciones y ediciones del historial y distingue
  su confirmación en iCloud del guardado en el iPhone.

- **1.8.3** habilita **Borrar datos de la familia** para el administrador
  en Release con confirmación explícita.

- **1.8.2** amplía el reintento de iOS a toda la cola del catálogo de
  ambos roles, incluidas las correcciones.

- **1.8.1** reintenta los movimientos del administrador ante fallos
  temporales de CloudKit y solicita a iOS otra oportunidad de sincronización.

- **1.8.0** muestra la versión y el tipo de compilación en el encabezado
  de Inicio para ambos roles.

- Las pantallas de ambos roles conservan el acceso a las operaciones del
  catálogo sin conexión tras confirmar la sesión una vez. Los cambios
  se guardan localmente y se sincronizan con identificadores estables.

- El diagnóstico de fotos actualiza el estado del miembro y muestra el
  resultado de lectura en el administrador. Pendiente de prueba en iPhone.

- Corregida la apertura de **Editar meta** para presentar el formulario
  con la meta seleccionada desde el primer intento.

- La eliminación de una meta vuelve a la lista al cerrar la confirmación.
- Los formularios regresan al confirmar iCloud y actualizan la alcancía
  guardada sin esperar toda la consulta del catálogo.

- El administrador puede eliminar metas activas del catálogo.
- La publicación de la foto vuelve a intentar si cambia durante el envío.

- El saludo del miembro usa el nombre de su alcancía.
- Las tarjetas personales del administrador muestran los retratos de
  perfil, con una copia reducida desde el buzón de cada miembro.
- Se prioriza la lectura de la alcancía personal del miembro. Las
  compartidas nuevas aparecen cuando CloudKit confirma su creación.

- Se puede cambiar el nombre de una alcancía desde Mi perfil sin cambiar
  la identidad del integrante.
- El administrador ya puede elegir su foto de perfil desde la fototeca.
- Inicio puede mostrar la última copia guardada y adelanta la lectura
  de alcancías mientras iCloud termina las verificaciones.

- La sesión recordada vuelve a comprobar iCloud antes de borrar la
  selección de familia. Conserva el rol ante fallos temporales.

- Conectadas las metas del catálogo familiar en Inicio y Metas de ambos
  roles. Completar una meta descuenta su importe una sola vez.
- Conectados los banners de depósitos, gastos del miembro y metas
  confirmados en las alcancías nuevas.
- Restaurados el menú Agregar alcancía y el formulario aprobado de
  creación compartida en la sesión del administrador.

- Restaurados los enlaces al historial familiar y personal.
- Los filtros incluyen las alcancías del catálogo y el administrador
  puede editar o anular movimientos por compensación.

- Restaurados Poner dinero y Anotar un gasto en Inicio del administrador,
  con elección de alcancía real en los formularios aprobados.
- Ajustadas las pestañas Alcancías y Metas y el acceso del miembro a sus metas.

- Restauradas las tarjetas, el saldo y los formularios aprobados.
  El miembro puede enviar gastos de su alcancía personal por su buzón.

- Inicio muestra las tarjetas del catálogo. El administrador recibe su
  propia alcancía privada al abrir una familia confirmada.

- En Debug, el catálogo familiar aprovisiona una alcancía por miembro
  confirmado, guarda alcancías compartidas privadas y permite retirar
  a un miembro desde la lista de alcancías.

- Las tarjetas de ejemplo se muestran en Ver demostración. Inicio
  y Alcancías requieren un vínculo confirmado para mostrar la alcancía personal.

- El miembro confirmado puede elegir su foto de la fototeca y verla
  en Inicio y Mi perfil en ese iPhone.

- Retirado el selector manual de la alcancía personal en Debug. El
  vínculo se inicia al confirmar la membresía y conserva su historial.

- En Debug, el administrador puede borrar movimientos, metas y solicitudes
  pendientes de su familia con una confirmación. Los iPhone vinculados
  aplican el borrado al sincronizar y conservan sus membresías.

- En Debug, un fallo de red de CloudKit permite revalidar la familia
  desde Sincronización y reintenta los gastos pendientes con su mismo ID.

- En Debug, Sincronización y el permiso de banners están en Mi perfil.
- Las señales silenciosas de CloudKit pueden comprobar el historial de la
  sesión cargada. Inicio conserva los datos durante las consultas rutinarias.

- Meta y gasto manual del miembro usan solicitudes separadas en el
  buzón. El gasto confirmado conserva el mismo ID en los dos iPhone.
- Una meta completada por el miembro se confirma junto con su gasto en
  el iPhone del administrador.
- El administrador recibe por el buzón privado las metas nuevas creadas
  por el miembro de la alcancía vinculada.
- Las metas de la alcancía de Xavier creadas por el administrador se
  replican al iPhone vinculado junto con los movimientos confirmados.
- Concluido el módulo 5 para metas locales en Debug. Iniciada la prueba del
  módulo 6 con réplica privada del historial de una alcancía personal.
- Inicio de cada rol confirmado incluye un acceso a sus metas. Ver
  demostración vuelve a usar únicamente datos de ejemplo.
- Completar una meta requiere saldo suficiente y guarda un gasto con su
  nombre en el historial del flujo principal de familia.
- Las pantallas de metas en Debug guardan, editan y completan metas locales
  con saldo del libro mayor, plan semanal, permisos por rol y banners locales.
- En Debug, el administrador puede configurar un PIN de cuatro dígitos por
  miembro para proteger la salida de su sesión confirmada.
- Restaurado el recorrido original del PIN y documentada la activación
  previa desde el perfil del administrador.
- En Debug, Cerrar sesión vuelve a la bienvenida y Recuperar acceso permite
  elegir la familia. La elección se revalida al volver a abrir la app.
- Los movimientos de prueba también funcionan desde el Inicio de una
  familia confirmada, con almacenamiento separado por cuenta y familia.

- Tras verificar iCloud, Debug abre el Inicio aprobado del rol. El avatar
  lleva a Mi perfil, con acceso a Administrar familia.

- En Debug se habilitaron las notificaciones silenciosas de CloudKit y la
  actualización de familia y permisos al recibirlas.
- El libro mayor local usa los formularios, tarjetas e historiales aprobados
  de la demostración, con los mismos recorridos para los dos roles.

- Reemplazada la sección de avisos por notificaciones locales con banners
  nativos de iOS para depósitos, gastos e incorporaciones confirmadas.

- Iniciada la prueba Debug del módulo de movimientos con almacenamiento
  local, saldo derivado, correcciones y avisos de depósitos y gastos por rol.
- Añadido el aviso local al administrador al detectar una nueva aceptación
  de invitación en CloudKit.

- En Debug, el formulario de invitación vuelve a pedir solo el correo de
  iCloud. Si Apple omite el identificador, la invitación sigue siendo
  privada y la app prepara los permisos de prueba al comprobar la aceptación.

- En Debug, la invitación familiar puede incluir el buzón y el historial
  de la prueba de gastos. El cierre retira ambos accesos antes de archivar.

- La prueba Debug de gastos muestra los miembros confirmados de la familia
  y prepara dos enlaces privados al elegir a uno.

- En Debug, después de archivar una familia de prueba se puede crear otra
  con la misma cuenta de iCloud, con una zona y un identificador propios.

- En Debug, el formulario vuelve a **Mi familia** cuando el canal de
  compartición termina correctamente. El arranque recupera la última familia
  seleccionada si iCloud confirma que el acceso sigue vigente.

- Añadidos en Debug el envío de invitaciones vinculadas al correo de iCloud
  y el cierre con confirmación de la familia de prueba propia.

- Separados los accesos de administrador y miembro en sus respectivos
  recorridos de bienvenida. Añadidas la confirmación de creación de familia
  y la consulta y cancelación de invitaciones pendientes en Debug.

- Integrada la entrada por familia y rol confirmado en Debug, incluida la
  recuperación y la apertura del espacio del miembro al aceptar. El
  administrador puede consultar el resumen de invitaciones de CloudKit.

- Incorporada en Debug una prueba de familia e invitación privada de solo
  lectura mediante CloudKit, con comprobación de acceso y gestión desde el
  panel de Apple. Documentada la instalación en el segundo iPhone.

- Preparada la capacidad CloudKit y un contenedor para pruebas del módulo de identidad; la sincronización real sigue pendiente.

- Actualizado el icono de la app con fondo blanco para mejorar el contraste del cofre.

- Simplificados los textos de la aplicación y habilitado el acceso al detalle de Patines desde el inicio del miembro.

- Corregida la legibilidad con el modo oscuro del iPhone usando temporalmente la apariencia clara de la app.

- El administrador tiene una pestaña de metas reutilizada con selección de alcancía de ejemplo.

- Eliminada la barra de progreso de la tarjeta de alcancía compartida; se conserva en su meta.

- Ajustada la tarjeta compartida y reutilizado el historial familiar para sus movimientos.

- La alcancía compartida muestra el progreso de una meta y acceso a su historial de ejemplo.

- Añadidos ejemplos de alcancías propias y compartidas, con selección de miembros y consulta para miembros.

- La recuperación de ejemplo muestra un resultado y vuelve a la selección de roles.

- La bienvenida incluye un acceso de ejemplo para recuperar datos mediante iCloud.

- Los dos recorridos de bienvenida muestran un resultado satisfactorio de ejemplo.

- La bienvenida ofrece vistas de ejemplo para administrador e invitación; se simplificaron los botones del perfil.

- El menú de cambiar foto aparece anclado al botón del perfil.

- El perfil muestra un menú de ejemplo para elegir una foto o usar la cámara.

- El perfil de cada rol se abre al tocar su avatar en la pantalla principal.

- Añadido un perfil de ejemplo para ambos roles con nombre, avatar y salida de demostración.

- Añadido un formulario de ejemplo para crear una meta con nombre, monto y fecha opcional.

- Añadidos ejemplos de estados de sincronización accesibles para ambos roles.

- El detalle permite simular la finalización de una meta alcanzada sin descontar saldo.

- La meta de ejemplo permite consultar su detalle y probar la edición temporal.

- La meta de ejemplo muestra un plan semanal ilustrativo.

- La pestaña Metas muestra ejemplos activos y completados y un acceso a crear metas.

- El miembro puede consultar un historial personal de ejemplo.

- El nombre visible de la aplicación pasa a ser «Cofre de Sueños».

- La bienvenida muestra el cofre sin fondo y al 125 % de su tamaño anterior.

- La bienvenida muestra el cofre azul aprobado y un fondo azul claro.

- Añadida una vista previa de bienvenida con los caminos de administrador e
  invitación, accesible desde la selección de roles de demostración.
- La edición de movimientos vuelve al historial; el detalle de alcancía abre
  el historial filtrado y las invitaciones de ejemplo se pueden eliminar.
- El botón de invitación usa «Enviar invitación» y aclara que es demostrativo.
- Al cerrar los avisos de finalización de ejemplo, la aplicación vuelve a la
  pantalla anterior del proceso.
- La vista del miembro permite abrir un formulario de gasto de ejemplo para
  su propia alcancía, sin seleccionar otro integrante.
- La edición de depósitos usa la misma lista de conceptos que «Agregar dinero»;
  los gastos mantienen una descripción libre.
- El detalle de movimientos ofrece opciones demostrativas para editar y
  eliminar, explicando la corrección sin alterar el historial original.
- Añadido el detalle demostrativo de movimientos y una explicación visual de
  la corrección compensatoria, sin guardar cambios ni modificar saldos.
- El historial de ejemplo permite combinar filtros por integrante, movimiento
  y período, y muestra un estado cuando no hay resultados.
- Añadida la pantalla demostrativa de historial familiar, con movimientos
  identificados por integrante y agrupados por fecha.
- Añadida la pantalla de detalle de ejemplo para las alcancías de Xavier y
  Josefina, con saldo, meta y movimientos ilustrativos.
- Añadida una lista demostrativa de invitaciones pendientes, aceptadas y
  canceladas, accesible desde la pestaña «Alcancías».
- Añadida la pantalla de ejemplo para invitar a una persona, sin enviar
  invitaciones ni vincular dispositivos.
- Reducido un 40 % el tamaño visual de los símbolos de las tarjetas de alcancías.
- Las tarjetas de ejemplo del administrador muestran un símbolo en la esquina
  superior derecha, independiente del avatar del integrante.
- La creación demostrativa permite indicar saldo inicial y elegir pesos
  dominicanos o dólares estadounidenses; los importes ya no muestran «RD$».
- Añadido el formulario demostrativo para crear una alcancía propia, con
  nombre, símbolo y saldo inicial ilustrativo; no guarda datos.
- El menú para agregar una alcancía aparece junto a su botón, con iconos para
  distinguir la creación propia de la invitación.
- La pestaña «Alcancías» muestra las alcancías de ejemplo y ofrece accesos
  demostrativos para crear una propia o invitar a otra persona.
- Los formularios de depósito y gasto incluyen iconos y muestran sus detalles
  en un mensaje emergente, sin salir de la pantalla ni guardar movimientos.
- Añadida una revisión demostrativa de depósitos y gastos antes de confirmar;
  no guarda movimientos ni modifica saldos.
- Añadido el formulario demostrativo de gastos para el administrador, sin
  guardar movimientos ni modificar saldos.
- El formulario de depósito acepta solo dígitos y ofrece conceptos de ejemplo,
  con «Mesada semanal» seleccionado inicialmente.
- Añadida la pantalla demostrativa para agregar dinero con alcancía, importe,
  concepto y fecha; todavía no registra depósitos ni modifica saldos.
- Las alcancías del administrador se presentan en una lista horizontal
  desplazable, con una parte de la siguiente tarjeta visible.
- Añadido el acceso de demostración «Registrar gasto» al panel del administrador.
- Retirado el avatar de la selección de roles y añadido el nombre de la
  alcancía a los movimientos de ejemplo del administrador.
- Añadidos el avatar de Xavier a su pantalla y una alcancía de ejemplo para
  Josefina; el acceso al historial ahora usa un título general.
- Integrado el icono del cofre elegido para la aplicación de iPhone.
- Ajustado el formato Swift al límite de 100 columnas y a las reglas de saltos
  de línea y sentencias de la guía de estilo, sin cambios funcionales previstos.
- Añadido el avatar ilustrado del administrador a las pantallas de bienvenida
  y administración mediante un componente compartido de SwiftUI.
- Añadido el conjunto de imágenes `Xavier` para que la vista encuentre el
  avatar seleccionado; se conservó el conjunto anterior `Avatar`.
- Vistas iniciales para ambos roles inspiradas en los mockups, con ilustraciones
  y datos de ejemplo; las acciones aún no guardan datos.
- Primera estructura SwiftUI, selección de vista y navegación base para los
  roles de administrador y miembro, con estados vacíos de demostración.
- Proyecto corregido y compilado para el simulador de iPhone; primera apertura
  verificada en el simulador. La aplicación aún no sincroniza ni guarda datos.
- Documentados los pasos para ejecutar la app en simulador y en iPhone, la firma
  de desarrollo, la confianza del desarrollador y la advertencia de Xcode sobre
  las rutas de cabeceras.

### Pruebas automatizadas

- Se agregó el objetivo de pruebas de Xcode con comprobaciones de saldo,
  reintentos, fecha sugerida de metas y rendimiento del cálculo del saldo.
- Se documentó la ejecución del esquema y de las pruebas existentes de
  autorización.
- Se guardó una línea base de rendimiento para el simulador iPhone 17.
- Se integraron en Xcode las comprobaciones existentes y se añadieron casos de importes, permisos y fechas.
- Se añadieron pruebas locales para preferencias de notificaciones,
  deduplicación y validación de contribuciones de Cotitular.

- Preparada la compilación 1.0.0 (3) para probar StoreKit voluntariamente sin
  bloquear el acceso de familias existentes; validación en TestFlight pendiente.

- Preparada la recuperación privada del apodo y avatar del administrador y
  una imagen neutra mientras falta el perfil; pendiente esquema de Production
  y prueba de reinstalación en TestFlight.

- Preparada la compilación 1.0.0 (4) con la recuperación del perfil del
  administrador. El esquema requerido de CloudKit se desplegó a Production.

- Conectado el control de StoreKit al inicio y recuperación del administrador;
  los miembros mantienen acceso gratuito. Pendiente validar el bloqueo en TestFlight.

- Actualizadas las pantallas de acceso y prueba de StoreKit con el diseño de
  Cofre de Sueños y localización en español e inglés; diagnóstico oculto en la
  distribución pública.

- «Prueba de StoreKit» muestra los datos de cada transacción de administración y
  permite reembolsar las de Sandbox para repetir la prueba. También se abre
  desde la pantalla de compra en Debug y TestFlight. Pendiente validar en
  TestFlight.

- La pantalla de compra del administrador aparece solo al pulsar «Comenzar como
  administrador» sin acceso; con acceso se abre el Inicio. El cuadro dice 60 días
  y no repite el precio, y «Restaurar compra» también vuelve a comprobar. Build
  1.0.0 (9), subido a App Store Connect; pendiente validar en TestFlight.

- La pantalla de compra del administrador pasa al diseño infantil, en claro y
  oscuro, con un estado propio para la prueba vencida. La prueba gratuita dura
  60 días en todos los entornos. «Prueba de StoreKit» queda solo en Debug. Se
  traducen al inglés tres mensajes de compra. Compilación
  1.0.0 (10), subida a App Store Connect; pendiente validar en TestFlight.
