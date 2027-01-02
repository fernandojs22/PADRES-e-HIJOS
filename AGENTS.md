# Instrucciones para agentes

## Pendiente: transferencia de datos JSON

Implementar en el perfil del administrador una opción para exportar e importar
alcancías, movimientos, metas y demás datos necesarios entre dispositivos y
entre los entornos de Debug y Release. Mantener el diseño aprobado y comprobar
la identidad y los permisos de la familia de destino. La importación debe
permitir asociar de forma explícita cada alcancía personal con el miembro
correcto, conservar la autoría y las anulaciones, y evitar duplicados al
repetirse mediante identificadores estables. Definir y validar la conciliación
de cambios, metas eliminadas y sincronización pendiente antes de escribir en
CloudKit. Compilar y probar en Debug y Release. Esta función aún no está
implementada.

## Seguimiento de StoreKit para publicación

El creador confirmó que realizó las comprobaciones pendientes indicadas para
la compilación final en TestFlight. App Store Connect tiene capturas de la
pantalla de compra y notas para el equipo de revisión en los productos de
prueba gratuita y desbloqueo. Cofre de Sueños 1.0.0 (10) y ambos productos
fueron enviados a revisión de Apple; la aprobación está pendiente. El
lanzamiento está configurado como manual y no será automático al aprobarse.
El desbloqueo está configurado en US$4.99 para Estados Unidos y República
Dominicana. La causa técnica de la persistencia anterior del desbloqueo en
Sandbox no se ha identificado.

## Estado del repositorio

La primera prueba de la aplicación está en desarrollo; existen el proyecto de
Xcode, el `README.md` y el `CHANGELOG.md`.

El alcance activo es únicamente la Fase 1: Alcancía. La Fase 2,
**Responsabilidades**, es una futura extensión y no debe implementarse ni
detallarse como trabajo activo.

## Producto de la Fase 1

La aplicación nace para apoyar al hijo del creador, que es autista, en el
aprendizaje del uso del dinero. Diseñar experiencias claras, predecibles,
accesibles y adaptables a diferentes preferencias sensoriales, sin asumir que
todas las personas autistas tienen las mismas necesidades. La app también debe
servir a otros integrantes de la familia.

Usar el azul como color principal de identidad visual, según la preferencia del
creador. En la futura descripción de la app se podrá mencionar su propósito de
apoyar a niños autistas a comprender el dinero, sin prometer resultados
terapéuticos ni atribuir el mismo significado del color a todas las personas.
La identidad debe abarcar ahorro y las futuras recompensas, sin implementar
estas últimas en la Fase 1.

Una sola aplicación iOS tiene dos roles funcionales, independientes de la edad
o parentesco. Una persona puede administrar alcancías y tener una propia:

- `administrator`: administra las alcancías autorizadas de su familia, registra
  créditos ficticios y gastos, consulta su historial y administra las metas
  de esas alcancías.
- `member`: consulta su alcancía e historial, registra gastos manuales propios,
  administra sus metas informativas y consulta las alcancías compartidas a las
  que haya sido autorizado.

Por ejemplo, el padre puede administrar las alcancías de la madre y del hijo.
El crecimiento de un hijo no requiere reemplazar su perfil ni su historial.
Los permisos corresponden a la función, no al parentesco ni a la edad.

El administrador puede crear alcancías propias, pertenecientes a una persona,
y compartidas, visibles para los miembros activos que seleccione. El
administrador autorizado puede registrar depósitos y gastos en ambas. En una
alcancía compartida los miembros seleccionados solo pueden consultar saldo e
historial por defecto. En su
alcancía propia, el titular conserva el gasto manual. Identificar visualmente
las alcancías compartidas con un pequeño icono de dos personas y proporcionar
una etiqueta accesible para VoiceOver. La interfaz no sustituye la autorización
real, que debe comprobarse para cada operación.

El administrador retira a un miembro desde **Mi perfil > Administrar
familia > Miembros y alcancías**, dentro de su ficha. Conservar la
confirmación, la validación de acceso y la protección de cambios pendientes.
El año de nacimiento es obligatorio, se muestra inicialmente el año actual y
se elige en la misma pantalla con una rueda. Se conserva el tipo fecha para
compatibilidad; al elegir un año se guarda el 1 de enero de ese año. Un perfil
antiguo conserva su fecha hasta que el usuario cambie el año; si no tiene fecha,
se muestra el año actual y se guarda al aplicar los cambios.

Solo el administrador activa **Cotitular** para un miembro confirmado en
**Mi perfil > Administrar familia > Miembros y alcancías**. Puede poner
dinero en su alcancía y registrar depósitos y gastos en las compartidas
que ya puede consultar. La familia y los historiales siguen en solo
lectura en CloudKit. La aplicación envía cada operación por el buzón
privado. Al confirmarla, el administrador verifica autoría, permiso
vigente, generación, destino y saldo. Al retirar el permiso o la
membresía, los envíos pendientes con el permiso anterior caducan.
Solo el administrador elimina metas de otra persona. El borrado se
sincroniza y conserva cualquier gasto ya registrado al completarla.

En Inicio del cotitular, **Poner dinero** y **Anotar un gasto** permiten
seleccionar su alcancía primero y luego las compartidas autorizadas.
Quitar Cotitular devuelve al miembro a sus permisos habituales al
comprobar el cambio. Las solicitudes se siguen validando contra el
permiso vigente. El creador confirmó la ronda de aceptación de Cotitular
en Release, el selector en ambos formularios y los botones sin chevrón.
La autorización de una solicitud de cotitular se decide en la misma
transacción de CloudKit que actualiza la revisión del permiso familiar.
Si la revocación se guarda primero, la solicitud antigua no se aprueba.
Si la aprobación se guarda primero, la operación puede publicarse después
una sola vez, con la generación y el saldo aún válidos.

Antes de entrar por primera vez con una familia nueva o una invitación
aceptada, pedir el apodo, género y año de nacimiento obligatorio, y ofrecer seis
avatares de animales por categoría o una foto de la fototeca. Pedir el nombre
de la familia solo al administrador. Respaldar el género y el año en la base privada de iCloud, por cuenta,
familia y rol. En el perfil, permitir elegir otra foto o un avatar de animales. Usar el apodo para
la alcancía personal. El apodo y la miniatura del miembro siguen el
buzón autorizado y se sincronizan cuando el catálogo esté disponible.

En Inicio de ambos roles, deslizar hacia abajo ejecuta la comprobación
manual y envía los cambios pendientes. En una alcancía compartida, solo
el administrador puede marcar o desmarcar miembros confirmados desde su
detalle. Guardar los cambios en la compartición privada de solo lectura
de esa alcancía. Retirar el acceso conserva la membresía familiar, las
otras alcancías y los movimientos confirmados. Se permite dejar la
alcancía compartida sin destinatarios.
Al crear una alcancía compartida, conservar el alta pendiente hasta
publicar los accesos privados. Reintentar el alta con el mismo
identificador y conservar las revocaciones vigentes. El administrador
puede volver a publicar los accesos vigentes desde el detalle. El miembro
consulta también las zonas de la familia ya compartidas con su cuenta,
verificando en iCloud el permiso privado y aceptado de solo lectura.
Mostrar las compartidas ya verificadas antes de terminar de buscar
invitaciones pendientes, fotos y permisos de cotitular. Si al abrir
Inicio aún no aparece ninguna, volver a consultar el catálogo una vez
antes de la siguiente sincronización normal.
La foto se lee
después de confirmar que el miembro puede consultar la alcancía.

El saldo siempre se deriva de créditos menos gastos. El importe, el
identificador y la autoría de un movimiento confirmado se conservan.
No persistir ni sincronizar un campo de saldo que pueda divergir del historial.
Los importes se representan en unidades menores (`Int`, por ejemplo centavos),
nunca como `Double`.

En el registro inicial, usar el apodo y avatar elegidos por el administrador
para su saludo y perfil. Mostrar el año actual por defecto sin un interruptor
previo y género mediante dos opciones; conservar la lectura de perfiles
antiguos sin selección. En Inicio del administrador, mantener su
alcancía aunque tenga saldo cero, mostrar las demás con saldo y ofrecer una
tarjeta azul de invitación antes de la propia cuando aún no hay miembros.
No ocultar esa tarjeta durante una sincronización y volver a mostrarla primero
al regresar a Inicio. Mostrar un indicador de espera al crear o cerrar una
familia. Solo tras cerrar una familia correctamente, restablecer el idioma
local al del iPhone. Los avatares muestran solo la imagen, con una etiqueta
accesible para VoiceOver. En inglés, usar «piggy bank» para alcancía.
El creador informó que instaló y probó estos ajustes en su iPhone. La etiqueta
del idioma es «Inglés» en español y «English» en inglés; se conserva `en` como
identificador interno.
Al anotar la finalización de una meta, celebrar en ambos roles a pantalla
completa con una animación nativa de SwiftUI inspirada en el video aprobado;
reutilizar el cofre aprobado y el audio separado del video proporcionado. Cerrar
al terminar y respetar Reducir movimiento. El video original se conserva en el
proyecto fuera del paquete distribuido; el audio `.m4a` se guarda en los recursos
de la app y en `design/assets/audio/`. Las cinco imágenes de propuestas se
conservan fuera del paquete y los originales de las ilustraciones optimizadas
en `design/assets/originales-antes-optimizacion/`. Conservar recursos sin
conexión y validar tamaño y calidad en un build real antes de publicar.
La compilación 1.8.6 (7) requiere validación en iPhone mediante TestFlight.

La compilación **1.8.6 (11)** con el rediseño actual para iPhone y iPad se
subió desde Organizer. Xcode confirmó la entrega con una advertencia sobre el
SDK; el procesamiento y la instalación mediante TestFlight quedan por confirmar.
El rechazo inicial por orientaciones de iPad se corrigió en la configuración.
Las 33 pruebas de Xcode y 13 de autorización pasaron antes del ajuste de
orientaciones; después se compilaron Debug y el archivo Release corregido.

La compilación optimizada **1.8.6 (10)** se subió desde Organizer y Apple
la procesó. En Pruebas internas aparece asignada, con cero instalaciones
registradas al consultar; confirmar en cada iPhone, pues las métricas pueden
demorarse. Apple indica 6.42 MB de descarga y 9.14 MB instalado para iPhone
15 Pro Max y XS Max, frente a 22.2 MB y 25.9 MB en la compilación 9. Validar
en iPhone idioma, año de nacimiento y celebración antes de distribuir más.

La compilación **1.8.6 (8)** se archivó y subió correctamente a App Store
Connect. Apple recibió el paquete para procesarlo; falta confirmar su estado
y asignarla a Pruebas internas. La sesión de App Store Connect caducó.

La compilación 1.8.6 (8) incorpora los cinco ajustes de celebración y perfil.
Debug y Release compilaron. Las 13 pruebas de autorización pasaron y la repetición final de las 15
pruebas de Xcode pasó en el simulador. Queda pendiente
validar los cambios y el video en iPhone antes de distribuir esta compilación.



El creador confirmó que la versión para iPad está lista y autorizó retirar
la demostración. La eliminación de sus rutas exclusivas se documenta en
`aprendiendo-swift/200-retirar-demostracion.pdf`; algunos tipos de ejemplo
aún se usan en componentes compartidos y no deben eliminarse sin revisión.

## Planificación por módulos: Fase 1

Inicio de ambos roles muestra la configuración y la versión del
paquete. Usar `fase.módulo.corrección` en `MARKETING_VERSION` para
identificar las compilaciones. La primera etiqueta acordada es `1.8.0`.
Contar las correcciones posteriores desde esta base y reiniciar el
último número al cambiar de módulo. Al comenzar una fase, usar
`fase.0.0`. Registrar cada corrección en el CHANGELOG. Para las betas de
la versión 1.8.6, el creador decidió mantener esa versión y aumentar el
número de build para las correcciones; el siguiente preparado es 1.8.6 (8).

### Ajustes pendientes de perfil y recuperación

La recuperación de género, año de nacimiento y conceptos usa la base privada
de iCloud, con copia protegida para cambios sin internet. Separar los datos
por cuenta, familia y rol. Migrar valores antiguos solo si falta el campo
en iCloud. Resolver conflictos por campo y tratar la lista de conceptos como
un campo. Los cambios pendientes se reintentan en la sesión activa y deben
llegar a iCloud antes de reinstalar. Validar reinstalación y aislamiento
entre cuentas y desplegar el esquema a Production antes de distribuir.

El administrador configura los montos rápidos para depósitos, retiros y
creación de metas desde Mi perfil en ambos diseños. Los catálogos se guardan
en el registro compartido de la familia en CloudKit, con escritura reservada
al administrador. Cada lista admite hasta cuatro montos enteros positivos y
distintos. Los montos se muestran en la moneda de la alcancía y no amplían
los permisos del miembro. Guardar requiere conexión. La copia de la última
lista confirmada se conserva por cuenta, familia y rol para el uso sin conexión.
Validar recuperación tras reinstalar y acceso entre cuentas antes de distribuir.

Los formularios de ambos diseños usan el teclado correspondiente al dato y
dan foco al primer campo disponible al entrar. En **Mi perfil**, ambos
roles abren la pantalla sin activar el teclado y pueden tocar el campo
para editarlo. Si el flujo requiere elegir
una alcancía o activar la mesada primero, el foco espera esa acción. No mover
el foco automáticamente con VoiceOver activo. Los teclados numéricos
ofrecen «Listo». Queda pendiente comprobar estos recorridos en dispositivos.
Ver los PDF 202 y 207 a 209.

### Pruebas automatizadas de la app

El esquema compartido **Alcancia** incluye el objetivo **AlcanciaTests**.
Las comprobaciones iniciales cubren la fecha sugerida, los reintentos y el
saldo con almacenamiento temporal en memoria. XCTest mide el cálculo del
saldo con 1.000 movimientos. Xcode también ejecuta las comprobaciones
existentes de `Pruebas/` para sesión, PIN, fotos, perfil, libro mayor,
metas y réplicas locales. Las pruebas de autorización del paquete
`security/authorization` se ejecutan por separado. La validación real
de CloudKit, los avisos y TestFlight sigue requiriendo dispositivos y
cuentas de prueba. La ejecución se explica en el README.

Para reducir trabajo repetido, usar `tooling/verify_project.py` y elegir
la comprobación proporcionada al cambio. El modo `full` ejecuta las dos
compilaciones, la suite completa y autorización; conserva la firma para las
pruebas del simulador. La caché y los registros son temporales.

Después de cambios grandes en el código o la arquitectura, ejecutar la
suite completa del esquema **Alcancia**, incluida la prueba de
rendimiento, y las pruebas del paquete `security/authorization`.
Compilar Debug y Release según las convenciones del proyecto. Registrar
los resultados e indicar cualquier comprobación bloqueada o pendiente.

### Validación pendiente de CloudKit y avisos

Las pruebas locales verifican preferencias y deduplicación de avisos
desactivados, familia inactiva y validación básica de contribuciones de
Cotitular. El creador no tiene los iPhone disponibles por ahora. Quedan
pendientes la automatización y la validación con dos cuentas de iCloud,
una familia de prueba y los dispositivos disponibles para cada caso:

- Revocar Cotitular antes y después de confirmar una contribución
  concurrente. Verificar el permiso vigente, la generación, el destino,
  el saldo y que una solicitud aprobada se publique una sola vez.
- Registrar gastos y depósitos sin conexión, reabrir la app y reconectar.
  Comprobar reintentos, persistencia de la cola, confirmación sin
  duplicados y convergencia de saldos e historiales entre cuentas.
- Verificar creación, edición, finalización y eliminación de metas entre
  administrador y miembro, incluido el gasto al completar una meta.
- Comprobar invitación, recuperación, revocación y aislamiento entre
  familias y cuentas, incluidos enlaces reenviados a cuentas no invitadas.
- Verificar banners de incorporación, depósitos, gastos y metas según el
  destinatario y las preferencias. Comprobar la deduplicación y la entrega
  en primer y segundo plano con permisos de iOS habilitados.
- Repetir los casos aplicables en TestFlight con CloudKit Production y
  registrar el resultado individual de cada prueba.

Estas pruebas remotas no quedan cubiertas por las comprobaciones locales.

### Señales de sincronización en los roles

Inicio presenta el saldo y los movimientos disponibles mientras comprueba
iCloud. Al registrar un gasto, el miembro recibe un aviso breve «Gasto
anotado». En actividad reciente e historial, un reloj con etiqueta de
VoiceOver distingue cada movimiento local hasta que su identificador
aparezca en el historial confirmado. Los datos de diagnóstico y la cola
se consultan en **Mi perfil > Sincronización**. Inicio muestra un acceso
directo a esa pantalla si hay cambios rechazados que el usuario pueda
revisar. Los avisos rutinarios del administrador duran 2.5 segundos.

### Módulo 9 cerrado en Release

El creador confirmó que probó Release 1.8.6 y aprobó el cierre del módulo.
La primera beta debe repetir la matriz con dos cuentas de prueba en
CloudKit Production. Registrar los resultados por caso antes de ampliar
la distribución.
[Matriz de aceptación](README.md#validar-el-módulo-9-en-release).
[Preparación de TestFlight](README.md#preparar-la-primera-beta-en-testflight).

La compilación **1.8.6 (7)** se archivó y subió correctamente a App Store
Connect el 25 de diciembre de 2026. Apple completó el procesamiento y se asignó al grupo Pruebas internas;
la instalación aún no se ha confirmado. Pruebas familiares sigue pendiente. La guía con
capturas está en `Configuracion/testflight-build-1.8.6-7.md`.

La primera beta 1.8.6 (6) se subió a TestFlight con el esquema desplegado
en CloudKit Production. Tras completar el cumplimiento de exportación,
se asignó al grupo **Pruebas internas**, con distribución manual.
Apple aprobó la beta para el grupo externo **Pruebas familiares** y se
enviaron cuatro invitaciones. La validación con dos cuentas sigue
pendiente.

El 27 de diciembre de 2026 se subió la compilación 1.8.6 (9) a App Store
Connect. La exportación confirmó CloudKit y notificaciones en Production.
El creador confirmó que Apple terminó de procesarla y que él realizó las
Pruebas internas. No se detallaron los resultados de cada caso de la matriz
entre cuentas.

Josefina y Fernando Xavier están en **Pruebas internas** y App Store
Connect confirmó que ambos instalaron 1.8.6 (7). Tras esa comprobación,
se retiraron solamente del grupo **Pruebas familiares**; sus cuentas y el
acceso interno permanecen activos.

El 21 de diciembre de 2026, el creador confirmó que pudo crear una
familia nueva y entrar a **Inicio** como administrador en la beta
1.8.6 (6) de TestFlight, tras corregir el esquema de CloudKit Production.
Esta prueba confirma el alta del administrador. Sigue pendiente probar
la aceptación de la invitación familiar y la sincronización con una
segunda cuenta en Production.

Desde 1.8.6, las tarjetas del carrusel y el filtro de Metas se apilan
con los tamaños de accesibilidad de iOS. Los tamaños normales conservan
la composición horizontal aprobada. La matriz de la beta conserva la
comprobación de texto grande y los anuncios de VoiceOver.

Una señal silenciosa de CloudKit puede consultar el catálogo de la familia
seleccionada aunque la pantalla del rol no esté cargada. Revalidar cuenta
y familia y usar la misma lógica de avisos y deduplicación de Inicio.
Solicitar a iOS otra oportunidad ante un fallo transitorio. La entrega
depende de cuándo iOS despierte la app.

Al guardar un movimiento, iniciar el envío desde la cola persistente y
solicitar a iOS tiempo para terminarlo si la app pasa a segundo plano.
La sincronización compartida continúa al salir de Inicio. En el
administrador, priorizar los movimientos del catálogo antes de descargar
el resto de los datos. Conservar el identificador de cada envío y el
reloj hasta su confirmación. Si iOS interrumpe el envío o el usuario
fuerza el cierre, conservar la operación para el siguiente intento.
Tras un fallo temporal de CloudKit, reintentar con una pausa en la
ventana disponible y solicitar a iOS otra oportunidad en segundo plano.
Validar cuenta, familia, destino y generación antes de publicar.
El reintento programado procesa toda la cola persistente del catálogo
del rol activo con las mismas reglas que la sincronización manual.
Reconciliar la cola local desde la sesión activa para preservar
cambios guardados durante un reintento.
Al editar o anular un movimiento del catálogo, priorizar la escritura
junto con depósitos y gastos. Mantener el detalle mientras se confirma
en iCloud. Tras una espera acotada, indicar que el cambio sigue en la
cola si aún no se confirmó. Evitar una segunda corrección del mismo
movimiento mientras haya una pendiente.

### Módulo 8 cerrado en Release

El miembro puede abrir el detalle de los movimientos de su alcancía y de
las compartidas autorizadas desde el historial. El detalle es de solo
lectura, conserva el reloj mientras el movimiento esté pendiente y deja
de mostrar sus datos cuando el movimiento desaparece del historial
autorizado. En **Metas**, indicar de qué alcancía compartida viene cada
meta y reservar la creación y edición del miembro para su alcancía
personal. Conservar los permisos vigentes de cotitular para movimientos.

El creador confirmó la prueba de aceptación en Release con el iPhone
administrador y el iPhone de Xavier como miembro. El gasto registrado
sin conexión se sincronizó una sola vez al reconectar, los saldos
coincidieron y el reloj de pendiente desapareció. También confirmó el
funcionamiento del historial y las metas. Ver
[la prueba de aceptación](README.md#validar-el-recorrido-del-miembro).

### Módulo 7 cerrado para la prueba funcional en Release

El 12 de diciembre de 2026, en Release con CloudKit Development, se probó
un depósito ficticio de $1 en la alcancía propia del administrador.
El saldo pasó de $0 a $1, el aviso cambió de **Pendiente de sincronizar**
a **Depósito guardado** y el historial de la alcancía mostró el depósito
una sola vez. Las pruebas locales de movimientos verificaron la
separación de historiales. La matriz de aislamiento con dos familias
en iCloud queda en la validación del módulo 9.

Volver a la pantalla anterior al guardar un depósito y mostrar el estado
del movimiento en esa sesión. Marcarlo como guardado al ver su mismo
identificador en el historial confirmado. Mantener la advertencia de
dinero ficticio en el formulario.
En **Poner dinero**, sugerir el importe configurado si el concepto es
**Mesada semanal** y la fecha del depósito coincide con su día. Conservar
el importe si lo escribe el usuario. El miembro crea metas desde
**Metas**. En el historial, mostrar la foto de la alcancía del movimiento
si está disponible. Las compartidas usan el símbolo elegido como
alternativa. Usar únicamente las fotos y datos autorizados.

### Cierre de los cambios previos al módulo 7

El creador confirmó el 12 de diciembre de 2026 que probó los cambios
anteriores al módulo 7 en Debug. Esa tanda está cerrada. El recorrido
funcional se comparte con Release desde esta integración. Conservar la
validación en TestFlight como parte de la preparación de publicación.

En el perfil del administrador, los datos de saludo, género y fecha
de nacimiento quedan arriba. El género y el año se respaldan en la
base privada de la cuenta. **Cerrar sesión** se muestra antes de **Borrar datos de la
familia** y vuelve a Bienvenida sin esperar la comprobación de iCloud.
En **Administrar familia**, **Miembros y alcancías** reúne el nombre
de cada alcancía personal, Cotitular y los códigos. El cierre de
familia queda al fondo de **Administrar familia**.

Los dos roles guardan género y fecha con **Aplicar cambios**. El
administrador guarda también el nombre para el saludo con ese botón.
El miembro edita el nombre de su alcancía junto con género y fecha
en la parte superior de Mi perfil. **Cerrar sesión** queda al fondo.
Al abrir el perfil, comprobar el PIN por adelantado. Reutilizar solo
una confirmación reciente de ausencia de PIN de la misma cuenta y
familia. Ante cambios de cuenta, señales de iCloud o una comprobación
vencida, volver a consultar. Mantener el PIN y el límite de intentos
si están activos. El detalle de familia del miembro oculta **Acceso
a gastos**.

En el administrador, **Metas** abre con **Todas** como filtro. Para crear
una meta desde ese filtro, se debe elegir su alcancía. En el carrusel y
en **Alcancías**, mostrar primero la propia del administrador, luego las
de miembros y por último las compartidas, con orden alfabético dentro
de cada grupo. El selector **Tipo de alcancía** filtra los dos últimos
grupos. Tocar una pestaña vuelve a su raíz. Deslizar hacia abajo en
cualquier pestaña disponible ejecuta la sincronización manual.


El administrador puede configurar el monto y el día de la mesada semanal
por alcancía. Al crear una meta, ambos roles sugieren la fecha de hoy
más las semanas que resulten de dividir el importe pendiente entre la
mesada semanal, redondeando hacia arriba. El importe pendiente es el
monto de la meta menos el saldo disponible, con mínimo cero. El
administrador puede aplicar esta misma sugerencia al editar y se
recalcula al cambiar el importe objetivo. Conservar la fecha guardada
al abrir la edición y respetar la fecha que se elija manualmente en
el formulario. La mesada no registra un
depósito automático. El iPhone del miembro programa un recordatorio local
a las 9:00 a. m. del día configurado para su alcancía personal, una vez
confirmada la configuración y con permiso de notificaciones.

El orden siguiente expresa dependencias, no fechas comprometidas. Cada módulo
se considera terminado cuando cumple sus criterios y sus pruebas aplicables.

1. **Fundamentos y diseño:** definir navegación, componentes accesibles,
   localización y estructura de la app. Resultado: una aplicación iOS ejecutable
   con vistas base para ambos roles y estados de carga, error y contenido vacío.
2. **Identidad y familia:** un administrador vincula los perfiles y dispositivos
   de los integrantes. «En familia» es la configuración de Apple, no algo que
   el usuario deba crear de nuevo en la app. Resultado:
   una sesión identifica usuario, permisos y familia, con invitación y
   revocación comprobadas. Investigar la relación posible con «En familia» de
   Apple; no asumir que la app puede leer o importar automáticamente el grupo.
   Validar también los requisitos de las cuentas infantiles de Apple.
3. **Autorización y privacidad:** aplicar permisos para cada operación, aislar
   familias y alcancías y definir minimización, eliminación y recuperación de datos.
   Resultado: las pruebas rechazan acceso cruzado y acciones fuera del rol,
   incluso si se altera el cliente. Ver `security/AGENTS.md` y el
   [diseño y pruebas del módulo 3](security/modulo-3-autorizacion-privacidad.md).
4. **Movimientos y saldo:** implementar créditos ficticios del administrador,
   gastos manuales del titular, historial y correcciones compensatorias. Resultado: el
   saldo se calcula desde el libro mayor, los importes se validan y los
   reintentos no duplican movimientos. Definir antes de implementar si se
   permiten gastos superiores al saldo y cómo resolver operaciones simultáneas.
5. **Metas de ahorro:** crear, consultar, editar y completar metas propias con
   nombre, objetivo y fecha opcional. Resultado: el progreso refleja el saldo
   disponible y queda claro que ninguna meta reserva fondos; varias metas pueden
   mostrar progreso basado en el mismo saldo. Completar exige saldo
   suficiente y registra un gasto por el importe y nombre de la meta.
   El administrador podrá administrar las metas de las alcancías autorizadas,
   tanto propias como de miembros o compartidas. Los miembros consultan las metas de las alcancías compartidas.
6. **Sincronización y compartición básica:** evaluar e integrar CloudKit con el modelo
   de autorización elegido; manejar invitaciones, cambios, desconexión,
   reintentos y conflictos. Resultado: los movimientos y metas autorizados se
   reflejan entre los iPhone vinculados sin duplicados ni acceso cruzado. No
   presentar operaciones pendientes como confirmadas.
7. **Experiencia de administración:** seleccionar miembro, consultar saldo e
   historial y registrar un crédito con confirmación. Resultado: el administrador
   opera solo las alcancías autorizadas y entiende que el dinero es ficticio.
8. **Experiencia del miembro:** consultar saldo e historial propios, registrar un
   gasto manual y administrar metas. Resultado: el miembro ve sus datos y las alcancías compartidas
   autorizadas en modo consulta, y recibe confirmación clara del estado de cada operación.
9. **Calidad y primera prueba:** probar reglas de saldo, permisos, correcciones,
   sincronización entre cuentas, accesibilidad y escenarios sin conexión.
   Resultado: documentar resultados y limitaciones; al iniciar la primera prueba
   crear `README.md` y `CHANGELOG.md` en la raíz.

Cuando el administrador registre un depósito en la alcancía de un miembro,
este deberá recibir una notificación en su dispositivo que le informe del
aporte. Diseñar un mensaje claro con el importe y el concepto cuando sea
apropiado, respetando la privacidad en la pantalla bloqueada y las preferencias
de notificación. Solicitar el permiso del sistema y ofrecer una alternativa
comprensible si está desactivado. Enviar la notificación únicamente cuando el
depósito esté confirmado y el destinatario autorizado, evitando duplicados en
reintentos; no prometer entrega inmediata. La entrega entre dispositivos
depende de implementar y validar identidad, permisos y sincronización, y aún
no está implementada en la demostración. Para depósitos en una alcancía
compartida, todos los miembros asociados y autorizados deberán recibir el
aviso, sujeto a sus permisos y preferencias de notificación. La recepción de
gastos por correo queda fuera de la Fase 1.

El administrador debe recibir una notificación del sistema en dos casos.
Al incorporarse un miembro, la app programa un banner de iOS cuando CloudKit confirme el
cambio de invitación pendiente a aceptada. Al llegar un gasto nuevo del
miembro al buzón y validarse su autoría y alcance, el aviso debe indicar
si el gasto aún está pendiente de confirmación. Usar el identificador
estable de la aceptación o solicitud para evitar avisos duplicados y
respetar las preferencias de notificación y la privacidad en la pantalla
bloqueada. En el módulo 4, definir y probar el evento de gasto con datos
locales. En el módulo 6, integrar y comprobar la entrega remota de ambos
avisos, también con la app cerrada. Tratar las notificaciones de CloudKit
como señales para consultar los cambios y verificar sus estados. Evitar
prometer entrega inmediata. Estos avisos no son criterio de cierre del
módulo 3. La implementación inicial usa notificaciones locales del sistema
en Debug. Pedir permiso para mostrar banners y sonido, y respetar la
configuración de iOS. Mantener el título genérico. Incluir el nombre de
la alcancía y, si corresponde, la meta en el cuerpo, visible según la
configuración de vistas previas de iOS. Omitir importes. No usar una sección «Avisos» dentro
de la app para estos eventos. La entrega remota queda pendiente.

En el módulo 4, probar localmente los avisos al administrador por un nuevo
gasto del miembro y al miembro por un depósito. La primera implementación
registra movimientos ficticios en un libro mayor local en el simulador. Una
operación que reduzca el saldo por debajo de cero se rechaza, incluidas las
correcciones. Una corrección del administrador crea un movimiento inverso
vinculado al original. La política de concurrencia entre dispositivos se
validará al integrar la sincronización.

Usar los diseños aprobados en los recorridos funcionales de ambos roles.
La navegación de demostración y sus pantallas exclusivas se retiraron de
Debug y Release; conservar los componentes compartidos por los flujos reales.
Para regresar a Bienvenida desde una sesión activa, usar **Cerrar sesión**.
Antes de publicar, validar acceso, invitaciones, recuperación y sincronización
con una compilación distribuida mediante TestFlight en CloudKit Production.

Después de verificar una membresía en iCloud, abrir el **Inicio** aprobado
del rol. El administrador abre **Mi perfil** desde el icono de menú
superior derecho y el miembro desde su avatar. **Administrar familia**
abre la familia confirmada y permite cerrar la familia propia.
En **Alcancías > Ver invitaciones**, el administrador puede invitar,
consultar los estados reales y cancelar una invitación pendiente al
deslizar hacia la izquierda y confirmar. Las aceptadas muestran la
membresía. Para revocar esa membresía, usar el retiro de miembro.
Mostrar las cancelaciones confirmadas como filas grises con una X y
el destinatario. Cada cancelación se conserva en el iPhone administrador
por cuenta y familia. Una nueva invitación al mismo correo tiene su
propia fila pendiente y pasa a verde al aceptarse.
El miembro consulta su rol y acceso de solo lectura. Mantener la validación de CloudKit en esas
operaciones y separar las acciones de invitación de ejemplo de una sesión
confirmada.

En el primer acceso y después de **Cerrar sesión**, volver a la bienvenida
y solicitar **Recuperar acceso** para consultar las familias autorizadas.
Con una familia confirmada se puede entrar tras esa consulta. Con varias,
el usuario elige. Recordar la última elección y abrirla al reanudar solo
tras comprobar que iCloud mantiene el acceso. Cerrar sesión limpia esa
elección local, conserva los movimientos, las invitaciones y la cuenta de
iCloud, y no solicita una compra. En la lista, mostrar el rol y una
referencia estable para distinguir familias.

Vincular la última familia y el rol a la cuenta de iCloud que los
confirmó. Un aviso de cambio de estado de CloudKit vuelve a comprobar
la identidad y el acceso. Conservar la selección durante fallos
temporales. Mantener Inicio con la copia local si el iPhone confirma la
identidad guardada o CloudKit confirmó la misma cuenta antes de un fallo
temporal de membresía, sin habilitar operaciones remotas hasta validarla.
Un cambio de cuenta comprobado invalida la copia. Volver
a Bienvenida tras cerrar sesión, confirmar que la cuenta cambió o salió,
o comprobar que la familia dejó de estar autorizada.

**Pendiente de confirmar en el iPhone 15 Pro Max.** La corrección ya está
instalada y el arranque normal en Inicio se verificó. Cuando vuelva a
ocurrir una demora real de iCloud, comprobar que Inicio conserva las
alcancías guardadas si se reconoce la misma cuenta, que la app reintenta
automáticamente y que los envíos esperan la confirmación de la membresía.

Procurar que la sincronización y los banners lleguen con la menor demora
que permita iOS. Usar notificaciones silenciosas para solicitar una lectura
de CloudKit en segundo plano y volver a consultar al abrir la app. El
sistema decide cuándo concede tiempo de ejecución. Mostrar como pendientes
los cambios sin confirmar y contemplar el cierre forzado, la desconexión y
la agrupación de notificaciones. Los banners describen eventos verificados
y se deduplican. El módulo 6 integra los movimientos reales entre cuentas y
verifica los tiempos de entrega con dos iPhone.

En el módulo 5, avisar al miembro cuando su saldo alcance por primera vez
el importe objetivo de una meta activa y cuando marque esa meta como
completada. Son eventos distintos. Evitar avisos duplicados al recargar o
reintentar. La meta activa no reserva saldo. Al completarla, la app
registra el gasto de su importe.
Integrar la entrega remota donde corresponda en el módulo 6.

### Avisos nativos por rol

En **Mi perfil > Configurar notificaciones**, el administrador puede
activar o desactivar cada aviso para su familia en las secciones
**Administrador** y **Miembro**. La sección Miembro aplica a los
miembros cuando sincronizan. En el perfil del miembro solo se muestra
**Abrir Configuración de iOS**. Cada iPhone conserva su permiso de iOS.
Los avisos existentes están activos por defecto. Desactivar la mesada
cancela el recordatorio semanal cuando el iPhone del miembro recibe el
cambio. La columna vacía identifica los avisos sin implementar.

| Rol que ejecuta la acción | Acción o evento | Destinatario previsto | Aviso implementado |
| --- | --- | --- | --- |
| Administrador | Enviar o cancelar una invitación | Confirmación dentro de la app | |
| Administrador | Retirar un miembro | Confirmación dentro de la app | |
| Administrador | Crear, renombrar, cambiar la foto o eliminar una alcancía | Confirmación dentro de la app | |
| Administrador | Conceder acceso a una alcancía compartida | Miembro autorizado | |
| Administrador | Poner dinero en una alcancía personal o compartida | Titular o miembros con acceso | Depósito recibido |
| Administrador | Anotar un gasto para un miembro | Titular | |
| Administrador | Editar o anular un movimiento | Miembro afectado | |
| Administrador | Crear, editar, completar o eliminar una meta ajena | Miembro afectado | |
| Administrador | Configurar el día de la mesada semanal | Titular de la alcancía | Recordatorio de mesada |
| Administrador | Configurar PIN, cotitular o catálogo de conceptos | Confirmación dentro de la app | |
| Miembro | Aceptar una invitación | Administrador | Un miembro se unió |
| Miembro | Anotar un gasto propio o, como cotitular, en una compartida autorizada | Administrador | Gasto de un miembro |
| Miembro | Poner dinero como cotitular en su alcancía o una compartida autorizada | Administrador | |
| Miembro | Crear o editar una meta propia | Confirmación dentro de la app | |
| Miembro | Alcanzar saldo suficiente para una meta propia | Miembro | Saldo suficiente para una meta |
| Miembro | Completar una meta propia | Miembro y administrador | Meta completada al miembro y gasto asociado al administrador |
| Miembro | Cambiar la foto o el nombre de su alcancía | Confirmación dentro de la app | |
| Ambos | Cambiar el perfil, consultar saldos o historial, sincronizar o cerrar sesión | Estado dentro de la app | |
| Administrador | Cerrar la familia o borrar sus datos | Confirmación dentro de la app | |

### Estado del módulo 2

La implementación del recorrido de identidad está completa en Debug. Se
confirmó la aceptación de una invitación privada entre dos cuentas de iCloud
y, con la compilación actualizada, la entrada y la recuperación manual del
administrador en el iPhone 15 Pro Max. Se puede avanzar al módulo 3. La
validación final queda abierta. El creador informó que ya probó la entrada
como miembro con la versión actualizada en el XS Max. Falta registrar la
recuperación desde una instalación limpia y los casos
de revocación y aislamiento que falten, incluido el enlace reenviado a una
cuenta no invitada. Completar estas verificaciones antes de usar datos
familiares reales. Consultar el [plan de validación][module-2-validation].

[module-2-validation]: security/modulo-2-validacion-identidad.md

### Módulo 3 concluido para Debug

El creador confirmó que compartió los enlaces del buzón y del historial
desde el iPhone administrador y que ambos llegaron al XS Max. Informó
que el recorrido del buzón funcionó y que el intento de modificar el
historial ficticio devolvió «iCloud rechazó el cambio al historial
ficticio». Ese rechazo es el resultado esperado para el permiso de
solo lectura.

En el iPhone administrador se comprobó que repetir la confirmación del
gasto ya guardado no agregó otro movimiento. La prueba posterior verificó
el ingreso con un solo enlace en el XS Max. El creador también confirmó
el cierre de la familia de prueba y la pérdida de acceso a la familia,
al buzón y al historial en el XS Max. Con esto se dan por comprobadas las
dos pruebas de cierre acordadas para el prototipo Debug. Verificar por
separado la recuperación en instalación limpia y los casos de enlace
anterior, enlace reenviado y aislamiento que sigan abiertos antes de usar
datos reales. Consultar el
[registro del módulo 3](security/modulo-3-autorizacion-privacidad.md).

Pedir al administrador solo el correo de la Cuenta de Apple. Compartir un
enlace privado de iCloud y, cuando su formato lo permita, incluir el código
del mismo enlace. En Bienvenida, **Tengo una invitación** acepta ese código
o el enlace completo y abre la confirmación de la invitación validada.
**Recuperar acceso** consulta las familias ya aceptadas. Si CloudKit reconoce el correo y omite
el identificador, dejar que Apple verifique la cuenta al abrir el enlace.
Cuando se incluya la prueba de gastos, asociar la configuración pendiente
al participante exacto y a su familia. Habilitar ambos accesos después de
comprobar la aceptación y el identificador, y mostrar el estado pendiente
hasta completar el proceso. El miembro usa **Unirme a la familia** y la
app gestiona internamente las comparticiones adicionales. Los reintentos
usan el mismo enlace. Registrar un gasto usa el permiso ya vigente.

Separar la escritura del buzón y la lectura del historial. La confirmación
del administrador valida la autoría y la pertenencia a la familia y debe
ser idempotente. La escritura general con controles de interfaz queda
como alternativa para evaluar con datos ficticios. La versión Debug usa
el formulario de correo, sin selector ni pantalla de diagnóstico.

### Módulo 4 concluido para pruebas locales en Debug

El creador confirmó la aceptación en el simulador desde las pantallas
aprobadas. El libro mayor local conserva la validación de saldo insuficiente.
El módulo 6 deberá vincular las alcancías con los miembros confirmados y
validar entre dos iPhone que el depósito se refleja en el saldo del miembro
y que su gasto confirmado aparece en el historial del administrador.
Ver el [resultado de aceptación](README.md#resultado-de-aceptación-del-módulo-4).

### Módulo 5 concluido para pruebas locales en Debug

El creador confirmó la aceptación del módulo 5 en las pantallas de los
roles confirmados. La sincronización entre dos cuentas y sus avisos
remotos quedan en el módulo 6.

Las vistas aprobadas del Inicio de cada familia confirmada guardan metas
en el mismo almacén local que el libro mayor. El administrador abre la
pestaña **Metas** desde **Ver metas de ahorro** y el miembro desde
**Ver mis metas**. La tarjeta **Mi meta** lleva al detalle. En esta prueba
se usan las alcancías existentes de
Debug. El administrador administra sus metas y las de las alcancías de
miembros o compartidas. El miembro escribe metas propias y consulta las
compartidas autorizadas. Revalidar la sesión y el rol al escribir.

El importe se guarda en centavos. El formulario acepta unidades enteras.
Cada meta activa usa todo el saldo disponible de su alcancía para calcular
lo que falta. Si tiene fecha vigente, dividir lo que falta entre las semanas
restantes, contar una semana parcial como completa y redondear el aporte al
centavo superior. Si la fecha es hoy, usar un solo aporte. Si venció o falta,
mostrar cómo elegir otra fecha. Habilitar **¡Logré mi meta!** solo cuando
el saldo iguale o supere el objetivo. Volver a comprobar el saldo al
guardar. Crear un gasto **Meta completada: [nombre]** por el importe de la
meta en la misma transacción que registra su finalización. Reintentar
conserva un solo gasto. La corrección compensatoria del gasto ajusta
el historial y conserva el estado de la meta. No generar cargos
retroactivos para metas completadas con una compilación anterior.

El primer saldo suficiente queda registrado incluso si más tarde baja.
También se puede alcanzar la meta al crearla con saldo suficiente o al
reducir su objetivo. Los avisos locales de saldo suficiente y de completar
como miembro son independientes y se deduplican por meta y evento. La
sincronización de metas entre cuentas y sus avisos remotos van al módulo 6.
Consultar las [pruebas del módulo 5](README.md#prueba-local-de-metas).

### Módulo 6 cerrado en Debug

El creador confirmó la prueba de borrado de una alcancía compartida desde
el iPhone administrador. Con esa confirmación se cierra el módulo en
Debug. El [README conserva el procedimiento técnico de verificación](README.md#verificación-final-de-sincronización-en-debug).
La matriz de regresión sin conexión y las pruebas de entrega de
avisos con la app cerrada se mantienen en el módulo 9.

Una sesión recordada con la misma identidad local abre las pantallas
normales del rol sin esperar iCloud. Para las alcancías del catálogo,
guardar primero en el iPhone los depósitos, gastos, metas, correcciones,
nombres y nuevas alcancías compartidas según los permisos de cada rol.
Mostrar los cambios pendientes en el saldo e historial del dispositivo.
El miembro guarda cambios sin conexión únicamente en su alcancía personal.
Las acciones de cotitular requieren haber comprobado el permiso y las
compartidas se excluyen de la copia sin conexión.

La cola se aísla por cuenta, familia, rol y generación del historial.
Revalidar acceso y saldo antes de aplicar el cambio remoto, usar el
mismo identificador en cada reintento y retirar del pendiente solo
tras leer su confirmación. Informar si un cambio no puede conciliarse.
Los avisos del sistema requieren cambios confirmados. Mantener en línea
las invitaciones, los cambios de miembros, el cierre y el reinicio de la
familia. Si cambia la cuenta o se confirma la pérdida del acceso,
retirar la sesión local. La revocación remota se detecta al reconectar.

La primera prueba usa la alcancía personal de Xavier y una cuenta de
miembro confirmada. La app inicia la vinculación al detectar la aceptación
de ese miembro en la sesión del administrador. Vincular por identidad
verificada dentro de la familia y conservar el vínculo al recuperar acceso.
Publicar un historial vacío para una alcancía recién vinculada. El esquema
legado admitía una alcancía personal sincronizada por familia. Con varios
miembros confirmados antes del primer vínculo o datos anteriores sin
asignar, dejar la vinculación pendiente y conservar los datos. Publicar
únicamente los movimientos
y las metas del administrador para esa alcancía en la zona privada de historial
compartida en solo lectura con ese miembro. Verificar familia activa,
cuenta, destinatario y permiso de la zona antes de cada intercambio.
Las invitaciones conservan el recorrido de un solo enlace.
La compartición de la familia mantiene a sus miembros en solo lectura.
La app omite el panel de Apple que permite editar esos permisos. Al
comprobar la familia como su propietario, restaurar el permiso privado
de los miembros aceptados que una versión anterior dejó con edición
o cotitularidad, conservando la aceptación y los accesos del buzón.
Solo el administrador comprueba la lista completa de la zona. El miembro
valida su permiso de solo lectura tras comprobar que su cuenta coincide
con el destino vinculado. Recuperar su acceso con el enlace ya preparado.
Mostrar por separado el permiso pendiente y el historial aún no publicado.
El creador confirmó en el XS Max que, tras recuperar el acceso, se
importó el depósito publicado desde el iPhone administrador y subió el
saldo del miembro.

El identificador del movimiento se conserva al importarlo y el saldo
se calcula desde el historial local. Rechazar una copia que altere u
omita movimientos ya confirmados o deje saldo negativo. Reintentar sin
duplicar y mostrar el estado pendiente si CloudKit o el historial local
requieren revisión. Esta prueba usa un solo iPhone administrador como
origen. Las metas del administrador se sincronizan por identificador y
versión en la misma operación que sus movimientos. Una finalización
confirmada del administrador se importa junto con su gasto. Conservar
las ediciones locales del miembro en metas activas sin reemplazarlas por
otra edición remota. Al concluir la importación, actualizar la lista
desde SwiftData y mostrar las cantidades publicadas y recibidas en cada
rol. El creador confirmó que la meta existente de Xavier apareció en el
XS Max.

Enviar por el buzón privado las metas nuevas que el miembro creó en su
alcancía personal, incluidas las guardadas antes de actualizar. Validar
la familia, el creador y el último autor que devuelve CloudKit. Aceptar
solo creaciones, conservando el identificador y su alcancía. La
publicación del administrador confirma la meta al miembro sin crear una
copia adicional. Procesar el buzón antes del historial y conservar las
metas importadas si la publicación posterior queda pendiente.
Mantener las ediciones posteriores del miembro en su dispositivo hasta
integrar su reconciliación. Enviar los gastos manuales y la finalización
de metas con su gasto asociado por el buzón. Confirmar la finalización
y su gasto en una transacción cuando coincidan la meta, el importe y
el saldo disponible. El administrador
confirma los gastos cuyo saldo y autoría se validen. Cuando el miembro
importa el historial confirmado, reconoce los gastos propios por UUID
sin descontarlos de nuevo. Las demás alcancías siguen pendientes.
El administrador exige la autoría de CloudKit para importar una
solicitud. Usar registros separados por tipo y UUID en el buzón
autorizado, conservando el historial de solo lectura. Rechazar una
identidad que no corresponda. Mostrar saldo del historial en iCloud y
gastos solo locales para explicar las diferencias entre dispositivos.
En la prueba física del 7 de diciembre de 2026, el creador confirmó
que ambos saldos coincidieron después de sincronizar la finalización
de Too. En el 15 Pro Max se observaron $138 disponibles y el débito
de $10.
Mantener **Sincronización** como diagnóstico temporal en **Mi perfil**.
Inicio conserva los datos visibles durante una comprobación rutinaria
y aplica los cambios guardados. Mantener **Comprobar ahora** para la
prueba y reservar el panel detallado para Debug.

Una señal silenciosa de CloudKit validada consulta el buzón y el historial
de la sesión confirmada si su espacio está cargado. Al abrir la app, volver
a comprobarlos. Preparar los avisos si iOS permite ejecutar la consulta
en segundo plano. Avisar al administrador después de confirmar un gasto
del miembro. Avisar al miembro del depósito guardado, su primer saldo
suficiente y la meta que completó. Deduplicar por identificador y evento.
Mantener los títulos genéricos y gestionar el permiso en **Mi perfil**.
Medir la latencia y los banners con dos iPhone. Consultar la
[guía de metas sincronizadas del README][sync-goals].

Si una consulta de acceso falla temporalmente por red, conservar la última
lectura de la familia en esa sesión confirmada y volver a validar los
permisos antes de escribir o sincronizar. Una revocación confirmada o un
cambio de cuenta invalidan esa lectura. Guardar el gasto con el mismo
identificador durante los reintentos, verificar que solo exista una vez
en ambos historiales y preparar el aviso después de confirmarlo.

[sync-goals]: README.md#sincronizar-las-metas-de-la-alcancía-vinculada

Mostrar las alcancías guardadas en la sesión confirmada. Al confirmar una
membresía nueva, aprovisionar una alcancía personal con saldo cero.
Guardar las compartidas en una zona privada separada con solo los
miembros seleccionados como participantes de lectura. El administrador
puede registrar movimientos en ambas. Al retirar un miembro, borrar
su alcancía personal del catálogo y revocar su acceso a las compartidas
sin afectar a otros miembros. El historial legado se conserva bajo la
cuenta propietaria, fuera del acceso revocado.

Desde **Mi perfil > Conceptos de depósito**, el administrador puede
agregar o quitar conceptos para sus formularios. Conservar **Mesada
semanal** y los conceptos de movimientos anteriores. Guardar esta
preferencia en el iPhone por cuenta y familia. Inicio muestra el
recuento de cambios pendientes. Consultar los detalles técnicos en
**Mi perfil > Sincronización**. Tocar la foto en Mi perfil abre la
fototeca en ambos roles.

Mostrar en Inicio las tarjetas de las alcancías que la sesión puede
consultar. Aprovisionar una alcancía personal privada del administrador,
por cuenta y familia, con saldo inicial cero. Mantener su zona fuera de
las comparticiones de los miembros.

El Inicio del administrador muestra **Poner dinero** y **Anotar un gasto**
debajo del carrusel. Reutilizar los formularios aprobados con los destinos
reales del catálogo y conservar la alcancía del esquema anterior cuando
está vinculada. Mantener la composición de las pestañas **Alcancías** y
**Metas** y el acceso a metas desde el Inicio del miembro.

En el perfil real, el administrador puede cambiar el nombre de las
alcancías autorizadas y el miembro el de su propia alcancía. El nombre
elegido es una propiedad de la alcancía. El integrante, su rol, su
identidad de iCloud y su historial conservan sus datos. El miembro
envía la solicitud por el buzón y el administrador confirma al
verificar la autoría. Ambos roles pueden elegir una foto de perfil
desde la fototeca. La foto se conserva en el iPhone por cuenta,
familia y rol. El saludo del miembro usa el nombre de su alcancía.
Compartir una miniatura de la foto del miembro con el administrador
mediante su buzón privado. Validar el autor y limitar el retrato a
la cuenta y familia correspondientes.
El administrador cambia el avatar de una alcancía compartida desde
el icono de cámara en su detalle. Mostrar una vista previa y un botón
**Guardar foto** propio. Mantener el avatar anterior hasta la confirmación
de iCloud y volver a Inicio tras guardar. Guardar la foto no requiere
modificar los accesos. Publicar la miniatura en la zona privada de esa
alcancía y comprobar su autoría contra el propietario de la compartición.
Los miembros autorizados ven la foto en la tarjeta y el detalle y
mantienen acceso de solo lectura.

Con una sesión confirmada, mostrar en Inicio la última copia de las
alcancías mientras iCloud las comprueba. Aislar la copia por cuenta,
familia y rol. En el dispositivo del miembro conservar solo la propia,
y consultar los permisos de las compartidas en iCloud antes de mostrarlas.
Identificar la copia como guardada y esperar confirmación para editar
o emitir avisos. Separar la lectura temprana de tarjetas del trabajo
posterior de mantenimiento de CloudKit. Cargar primero la alcancía
propia del miembro y buscar a la vez compartidas autorizadas. Incorporar
la tarjeta de una alcancía nueva cuando CloudKit confirme la creación,
sin esperar otra actualización completa del catálogo.

El vínculo **Ver todos los movimientos** abre el historial familiar
aprobado. Usar sus filtros de alcancía, tipo y período con datos de
la sesión confirmada. Los detalles de alcancía abren el historial
filtrado. El miembro consulta desde Inicio los movimientos de su alcancía
y de las compartidas autorizadas. La creación de metas se ofrece en la
pestaña **Metas** y el detalle de la alcancía conserva las existentes.
Solo el administrador puede editar concepto y fecha conservando el
movimiento, su importe y su autoría. Anular añade un reverso. Cambiar el
importe guarda el reverso y el reemplazo juntos, con validación del saldo.

El catálogo nuevo conserva el flujo de un único enlace de invitación.
El miembro usa el formulario aprobado para anotar gastos en su
alcancía personal. Enviar cada gasto a un buzón separado y verificar
identidad, autoría y saldo antes de confirmar en el historial de lectura.
Mantener los diseños aprobados en Inicio,
las tarjetas, el carrusel y los formularios al conectar el catálogo.
En **Alcancías**, usar el menú anclado de **Agregar alcancía**, el
formulario aprobado para la compartida y el formulario de correo para
invitar. Resolver el alta de la alcancía de cada integrante a partir de
su membresía confirmada. Gestionar las invitaciones desde **Alcancías >
Ver invitaciones**.

Conectar **Metas** de ambos roles y la tarjeta **Mi meta** al catálogo
confirmado. El miembro modifica sus metas personales por el buzón
privado y consulta metas de compartidas autorizadas. Confirmar el gasto
y la finalización en una sola revisión de la alcancía. Presentar como
enviadas las solicitudes que esperan publicación.

Preparar los banners desde los movimientos y metas confirmados del
catálogo, deduplicados por evento, alcancía y registro. Avisar a los
miembros solo de depósitos en alcancías autorizadas y de eventos de
sus metas personales. El administrador recibe el aviso de los gastos
confirmados del miembro. En Inicio del miembro, mostrar la actividad de
su alcancía personal. El detalle de una compartida conserva su historial. El procesamiento en segundo plano depende de
iOS. Validar la entrega remota y los nuevos registros entre cuentas
de Development.

### Borrado de datos de la familia

Solo el administrador autenticado puede borrar los datos de la familia
activa en Debug y Release, desde **Mi perfil > Borrar datos de la familia**
y con confirmación explícita. El borrado abarca movimientos, metas,
alcancías compartidas y solicitudes pendientes. Vaciar las alcancías
personales válidas, conservando su identidad, su configuración y el
acceso privado de solo lectura del titular. Mostrar el catálogo personal
confirmado al terminar el borrado e iniciar enseguida la sincronización
para aprovisionar los buzones y las alcancías que falten. Conservar
las membresías, las invitaciones y el PIN, así como los datos de otras
familias. Aplicar la generación nueva cuando cada dispositivo sincronice.
Reanudar un borrado interrumpido y rechazar la publicación de datos de una
generación anterior. Queda por verificar la reconstrucción con dos cuentas
de prueba actualizadas. Ver el PDF 210.
La eliminación de integrantes y el cierre de la familia son acciones
separadas.

### Cierre de una familia

En Debug, **Mi perfil > Administrar familia > Cerrar familia de prueba**
marca un estado de cierre que bloquea nuevas escrituras. Retirar primero
las comparticiones del buzón y del historial, y después archivar la familia
y retirar su compartición. Si se interrumpe, **Completar cierre** reanuda el
trabajo. Conservar las otras familias vigentes a las que la cuenta pertenezca.

Permitir que la misma cuenta cree otra familia desde **Bienvenida > Comenzar
como administrador**. Cada familia sucesora empieza con zona, identificador,
historial e invitaciones propios. Para el flujo de producto, conservar el
acceso del administrador autorizado al historial archivado y definir la
retención y el tratamiento de operaciones pendientes y copias locales. El
borrado definitivo será una acción separada con confirmación explícita.

### PIN del miembro en Debug y cambio de familia

El padre o adulto responsable puede ayudar al miembro a aceptar la
invitación en su iPhone con la Cuenta de Apple del miembro. Usar un
PIN opcional de cuatro dígitos por miembro y familia, configurado en
**Mi perfil > Administrar familia > Miembros y alcancías** por el
administrador autorizado. Verificarlo al cerrar sesión o volver a la
bienvenida desde el espacio del miembro. Mientras haya una sesión de miembro
activa, conservar los enlaces de invitación pendientes hasta salir. Mantener
la entrada habitual automática tras comprobar la membresía.
Tras cinco intentos fallidos, aplicar una pausa local de un minuto por
cuenta y familia. Permitir que el administrador autorizado cambie o desactive
el PIN. La app consulta el registro de protección al pedir y al confirmar
el código. Si iCloud no puede confirmar el estado, conservar la sesión y
permitir reintentar. El PIN protege la salida voluntaria dentro de la app.
CloudKit sigue verificando la identidad, el rol, los permisos y la revocación.
El alcance actual es Debug. El creador confirmó que la primera
implementación funcionó en el XS Max después de habilitar el PIN en el
iPhone del administrador. Restaurar ese diseño de almacenamiento por
miembro y familia. Registrar por separado la comprobación posterior a la
reinstalación y los demás escenarios de aceptación.

Después de eliminar y reinstalar la app, mostrar **Recuperar acceso >
Comprobar mi acceso** y consultar las membresías vigentes con la misma
Cuenta de Apple en iCloud. Si la protección sigue habilitada, volver a
aplicarla al recuperar la sesión. El PIN no bloquea la eliminación de la
app ni restablece una membresía revocada.

En Debug, una cuenta puede administrar una familia propia activa y ser
miembro de otras familias. Puede crear otra propia tras cerrar la anterior.
Mantener ese límite como propuesta para la primera versión y dejar pendiente
la administración simultánea de varias familias propias. Al ofrecer
**Cambiar de familia**, mostrar cada familia con su rol confirmado y
recordar la última selección. La edad no cambia la membresía existente.
Una persona que crece puede conservar su historial como miembro y crear su
propia familia cuando habilite la administración según el modelo de pago.
StoreKit habilita la función y CloudKit confirma el rol en cada familia.

## Adaptación de Cofre de Sueños a iPad

La [galería de propuestas](design/mockups/ipad/index.html) reúne las
maquetas del flujo de alcancías para revisión. Preservar los permisos
y los recorridos aprobados de ambos roles. Proponer navegación lateral
en ancho amplio y una sola columna en ancho reducido. Reusar los
recursos y las maquetas que apruebe el creador cuando comience la
implementación de iPad. La revisión del administrador usa capturas de
una sesión real de Release en iPhone. Incluye una nueva composición de
Bienvenida y el acceso a **Mi perfil** mediante el avatar del panel
izquierdo. La revisión del miembro dispone de sus capturas reales y propuestas en
`design/mockups/ipad/miembro/`. La implementación iPad está en curso: primero
habilitar la familia de dispositivos, bienvenida adaptable, barra lateral y
raíces de Alcancías y Metas para ambos roles. Conservar sin cambios el flujo
iCloud y validar navegación, rotación, multitarea, texto grande y VoiceOver
en simulador y dispositivos antes de darla por terminada. El
[instructivo para iPhone](manuales/cofre-de-suenos-iphone.pdf) reúne
los recorridos de la Fase 1 con capturas de pruebas.

La segunda ronda de maquetas, con estilo más infantil, está en
`design/mockups/ipad/propuestas-infantiles/` (diez pantallas por rol) y en
`design/mockups/iphone/propuestas-infantiles/` (nueve por rol). El creador las
aprobó el 27 de diciembre de 2026 y están implementadas en la app para ambos
dispositivos. Decisiones de esa implementación:

- Las piezas comunes viven en `Alcancia/Design/`: colores y botones, paisajes,
  avatares sin fondo, camino de la meta, formularios y navegación. Reusarlas en
  las pantallas nuevas.
- **Peso:** los paisajes se dibujan con `Canvas` y los avatares usan los
  archivos existentes; el fondo blanco se quita al mostrarlos, con memoria
  limitada. No agregar fondos PNG.
- **Navegación:** barra flotante en iPhone y iPad vertical; panel lateral en
  iPad horizontal. `NavigationBottomInset` reserva el espacio de la barra.
- **Dibujo de la meta:** `symbol` es un campo opcional del catálogo familiar.
  Las metas anteriores se leen igual y usan el dibujo que sugiere su nombre.
  Solo se aceptan los dibujos de la lista de la app. Una versión anterior que
  edite una meta en el catálogo puede descartar el dibujo elegido.
- **Conceptos:** el depósito admite un concepto escrito con «Otro», de una línea
  y hasta 120 caracteres. Los permisos no cambian.
- **Movimiento:** el confeti de meta completada es la única animación continua.
  Con Reducir movimiento activo se conserva la regla anterior: la meta se
  completa sin abrir la celebración.

El 27 de diciembre de 2026 el creador pidió maquetas para las pantallas que
faltaban, rellenar mejor las de iPad e implementarlas. Ya usan este estilo:
recuperar acceso, tengo una invitación, unirse, crear alcancía, detalle y
edición de un movimiento, familia, miembros, permisos y PIN, nombres,
invitaciones, notificaciones, sincronización y cierre de sesión con PIN.

- `Design/DreamPage.swift` es la base de estas pantallas: una columna en
  iPhone; en iPad, cabecera de paisaje, letra un poco mayor y dos columnas en
  horizontal. Mide su propio ancho, también dentro de hojas, y las hojas usan
  página alta en iOS 18 o posterior.
- Son cambios de presentación. No cambian permisos, sincronización ni datos.
- El diseño anterior que aún queda se lista en «Las dos líneas gráficas».
  Queda pendiente validar en dispositivos reales VoiceOver, texto
  grande, multitarea, el PIN de salida y la sincronización del dibujo entre dos
  cuentas.

### Modo sencillo del administrador

El 28 de diciembre de 2026 el creador pidió un interruptor en Mi perfil del
administrador para pasar del modo infantil (por defecto) al modo sencillo, que
son las pantallas anteriores al diseño infantil (commit `cc3717f`).

- Las pantallas anteriores están en `Alcancia/Classic/`, con el prefijo
  `Classic`. Comparten modelos, sincronización y permisos con el modo infantil.
  Un cambio funcional en las pantallas del administrador debe aplicarse en los
  dos diseños.
- La preferencia `administratorSimpleMode` es local de cada equipo. El miembro
  y las pantallas anteriores a entrar en la familia no cambian.
- El 28 de diciembre se probó en el simulador `iPad - Padre`, en vertical y
  con sesión de iCloud: cambio de modo en los dos sentidos, Inicio, Alcancías,
  Metas y Mi perfil. Las copias usan `classicCardStyle()` y en iPad vertical
  tarjetas de alcancía más anchas para que quepan nombre y saldo.
- Pendiente probar el modo sencillo en iPad horizontal y en iPhone del
  administrador, y sus registros de dinero y gastos.

### Las dos líneas gráficas (regla del creador, 29 de diciembre de 2026)

No cambiar ni mezclar ninguna sin que el creador lo pida.

**Línea infantil (por defecto, todos).**

- Cada pantalla usa `DreamPage`, `DreamEntryPage` o `DreamScreen`. No usar
  `Form`, `List` ni `PrimaryActionButtonStyle` en pantallas nuevas.
- Fondo crema `Palette.background`, texto `Palette.ink`, azul como color
  principal y colores solo de `Palette`. Letra redondeada con `dreamFont`.
- Contenido en tarjetas `dreamCard`, campos `dreamField` y botones
  `DreamButtonLabel` con `DreamPressStyle`.
- Cabecera de paisaje (`DreamBanner`) con la mascota o el personaje. Paisajes
  con `Canvas`, sin fondos PNG.
- iPhone en una columna sin piezas encimadas; iPad con dos en horizontal.

**Línea básica o «Modo sencillo» (solo administrador).**

- Vive en `Alcancia/Classic/`, con las pantallas anteriores al diseño infantil,
  `Form`/`List`, `classicCardStyle()` y `PrimaryActionButtonStyle`.
- No llevarle paisajes, mascota ni componentes `Dream`. Solo cambia su función
  cuando cambia la del modo infantil.

Las pantallas anteriores a entrar en la familia, entre ellas «Prepara tu
perfil» y «Tu avatar», usan la línea infantil. Aún tienen el aspecto antiguo en
modo infantil la foto y los accesos de una alcancía compartida. La mesada
semanal, los montos rápidos y los conceptos de depósito usan la línea infantil;
el modo sencillo conserva sus propias copias en `Classic/`.

### Carrusel del Inicio (31 de diciembre de 2026)

En el Inicio infantil del administrador se muestran como máximo cuatro
tarjetas por página (2 × 2; en iPad horizontal, 4 en fila). Con más, se desliza
y asoma el borde de la siguiente. Así los botones y la actividad no bajan.

### Carrusel en Alcancías y Metas (31 de diciembre de 2026)

Usa `DreamPager` (`Design/DreamCards.swift`), igual que el Inicio: pasa de
página cuando no caben y asoma el borde de la siguiente.

- Alcancías: cuatro por página (en iPad horizontal, en fila). Con páginas,
  «Agregar alcancía» y «Ver invitaciones» van debajo, también en iPad.
- En iPhone todas las tarjetas miden igual: la meta va en una línea bajo el
  saldo y, sin meta, dice «Sin metas definidas». Si el nombre es largo, la
  etiqueta «Personal» o «Compartida» se cambia por su icono.
- Metas: dos en progreso y dos completadas por página, las más recientes
  primero. Las metas familiares no guardan fecha de creación: el orden de las
  que están en progreso es el más reciente dentro de cada alcancía.

### iPhone angosto (29 de diciembre de 2026)

El creador reportó, con una captura del iPhone 13 de su hijo, piezas encimadas.

- En iPhone, saldo, personaje y mascota van en franjas separadas. Una foto sin
  recorte solo se muestra pequeña, arriba.
- En caminos de menos de 500 pt, los importes van en una franja propia debajo.
- En Detalle de meta, el porcentaje va encima del camino, no sobre él.
- Al cambiar un paisaje, revisarlo a 390 pt con una foto como avatar. Pendiente
  confirmar en el iPhone 13 real.

## Fase 2: Responsabilidades

En el rol Miembro, la pestaña **Tareas** abre el listado diario con la
etiqueta **Lo que me toca hoy**. Allí, el miembro puede marcar las
responsabilidades que ya cumplió.

Las [maquetas de Responsabilidades](design/mockups/fase-2/README.md)
recogen recorridos propuestos del miembro y del administrador.

Se reserva para una futura experiencia compartida entre padres e hijos con
tareas, metas familiares y recompensas: el padre podrá crear actividades y
aprobar recompensas, y el hijo podrá registrar su cumplimiento. La experiencia
deberá ser clara y adaptable a las preferencias y capacidades de cada persona,
sin presumir que todos los niños responden igual a un sistema de incentivos.

Las imágenes de `IMAGENES DE REFERENCIAS/app recomenpsas/` inspiran un catálogo
de actividades cotidianas, como leer, cuidar una mascota o ayudar en casa, y
recompensas como elegir una actividad, compartir tiempo en familia o recibir
un regalo. La propuesta del creador contempla dos modalidades alternativas
para recompensar una actividad: dinero ficticio o tiempo adicional de pantalla.
El administrador configurará un máximo mensual de dinero y un máximo semanal
de tiempo de pantalla; una matriz distribuirá los valores entre las actividades
según su esfuerzo y duración. El miembro podrá elegir la modalidad, de acuerdo
con las reglas familiares que se definan. Los puntos que aparecen en las
referencias no son una tercera moneda aprobada.

La experiencia debe apoyar el desarrollo gradual de autonomía y habilidades
cotidianas, con pasos claros, apoyos visuales opcionales y tareas adaptables a
las capacidades, preferencias y necesidades sensoriales de cada persona.
El tiempo de pantalla adicional debe distinguirse del tiempo habitual acordado
en familia. Los detalles de cálculo, selección, límites y ajustes entre períodos
se definirán al planificar la fase, sin prometer integración automática con
controles de dispositivos.

El video `IMAGENES DE REFERENCIAS/v09044g40000ck5mtfbc77u1u9pem0c0.MP4`
inspira una cuponera de experiencias o premios personalizados. En las escenas
observadas, un niño recibe cupones para opciones como un helado, una actividad
con sus padres o preparar una receta; algunos presentan condiciones de uso. En
la futura app se podrá explorar una versión digital en la que la familia vea y
utilice un máximo de tres cupones al mes, por experiencias como ir a la playa,
la piscina o la plaza. La manera de otorgarlos, el período exacto del límite,
su vigencia y su posible relación con tareas o dinero quedan por decidir; no
asumir que todos se obtienen por tareas.

### Propuesta de producto: trofeos y medallas

La Fase 2 contempla un álbum personal **Mis logros**. Las imágenes de
`Trofeos o medallas/` inspiran la cuadrícula, las categorías y los
distintos niveles por actividad. Diseñar iconos propios con la paleta
azul de Cofre de Sueños. Mostrar las medallas ganadas, el progreso del
siguiente logro y el requisito de las demás con texto legible. Celebrar
con una confirmación breve y permitir omitir animaciones y sonidos.

El catálogo inicial define **100 medallas** para 20 actividades, en dos
tandas de 50, con niveles por 1, 5, 10, 20 y 30 días acumulados.
La tabla por categorías sirve como banco de ideas para futuras
ampliaciones. Si lleva tres días hacia el siguiente logro, mostrar
**3 de 5 días**.

| Categoría | Actividades con cinco medallas cada una |
| --- | --- |
| Mi cuarto | Hacer la cama, guardar la ropa, ordenar el escritorio, guardar juguetes o materiales |
| Me preparo | Preparar la mochila, elegir la ropa, preparar la botella de agua, preparar lo necesario para una salida |
| Ayudo en casa | Poner la mesa, recoger mis utensilios, separar la ropa para lavar, doblar y guardar prendas |
| Cuido y aprendo | Regar una planta, ayudar a alimentar a la mascota, leer un rato, preparar una merienda con el apoyo acordado |
| Aprendo sobre dinero | Anotar un gasto, anotar un ahorro para una meta, comparar dos precios, practicar una compra acompañada |

Contar días acumulados, con una fecha válida por actividad, para que
descansos y cambios de rutina no borren el progreso. Contar actividades
confirmadas según las reglas familiares y evitar dobles conteos cuando
se reintente la sincronización. La familia elige qué actividades activar
y puede adaptar las tareas. Reconocer los logros con el apoyo acordado.
Evitar clasificaciones entre miembros. Las medallas son reconocimientos
visuales independientes del dinero ficticio, el tiempo de pantalla y
la cuponera. Esta propuesta queda como planificación de la Fase 2.

#### Primeras 50 medallas

Leer un libro cuenta por los días de lectura, incluso si el libro sigue
en curso. En las dos rutinas combinadas, ambos pasos cuentan como un
solo día cuando se completan en la misma fecha.

| Actividad | Día 1 | Día 5 | Día 10 | Día 20 | Día 30 |
| --- | --- | --- | --- | --- | --- |
| Tocar piano | Mi primera nota | Cinco días de música | Mis dedos van al ritmo | Música en casa | Mi gran concierto |
| Estudiar electrónica | Mi primera chispa | Cinco días de circuitos | Voy conectando ideas | Un mundo de circuitos | Misión electrónica cumplida |
| Estudiar matemáticas | Mi primer reto de números | Cinco días con los números | Detective de números | Los números son mis aliados | Mi gran reto matemático |
| Estudiar programación | Mi primera línea | Cinco días de código | Ideas en código | Voy creando con código | Misión código cumplida |
| Fregar los platos | Mi primer plato limpio | Cinco días de platos limpios | Burbujas al rescate | Mi cocina brilla | Estrella de los platos |
| Leer un libro | Abrí un libro | Cinco días de aventuras | Entre páginas | Un mundo de historias | Mi viaje entre libros |
| Hacer la cama y abrir las ventanas | Mi cuarto despierta | Cinco días con aire fresco | Mi cuarto listo | Luz y aire en mi cuarto | Mi gran rutina de la mañana |
| Preparar la mochila y la merienda | Listo para salir | Cinco días con todo listo | Mochila y merienda listas | Todo en su lugar | Misión mochila cumplida |
| Jugar juegos de mesa con mis padres | Nuestra primera partida | Cinco días de juego en familia | Nos toca jugar | Muchas tardes de juego | Mi mesa de campeones |
| Comparar dos precios | Mi primera comparación | Cinco días comparando precios | Detective de precios | Elijo con calma | Estrella de las compras |

#### Siguientes 50 medallas

Revisar el avance de una meta cuenta aunque el saldo siga igual.

| Actividad | 1 día | 5 días | 10 días | 20 días | 30 días |
| --- | --- | --- | --- | --- | --- |
| Regar una planta | Mi primer riego | Cinco días de gotitas | Mi planta está feliz | Manos verdes | Guardián del jardín |
| Practicar taekwondo | Mi primer saludo | Cinco días de taekwondo | Mis pasos ganan ritmo | Practico con equilibrio | Estrella del taekwondo |
| Doblar y guardar ropa | Mi primera prenda doblada | Ropa en su lugar | Ya le sé al doblez | Mi ropa lista | Estrella del doblez |
| Poner la mesa | Mi primer puesto | La mesa está lista | Manos a la mesa | Todos a comer | Estrella de la mesa |
| Ordenar el escritorio | Abrí espacio | Cada cosa en su lugar | Mi rincón despejado | Listo para crear | Mi rincón brillante |
| Hacer un dibujo | Mi primer trazo | Cinco días de color | Ideas en papel | Mi galería crece | Mi gran exposición |
| Caminar al aire libre | Mi primer paseo | Cinco días de paseo | Camino y descubro | Rutas por explorar | Gran explorador |
| Jugar béisbol con papá | Mi primer juego con papá | Cinco días de béisbol | Jugamos en equipo | Tardes de pelota | Nuestro gran equipo |
| Montar bicicleta | Mi primer paseo en bici | Cinco días sobre ruedas | Pedaleo con confianza | Rutas en bicicleta | Estrella sobre ruedas |
| Revisar el avance de una meta de ahorro | Miré mi meta | Mi meta a la vista | Sigo mi progreso | Mi plan de ahorro | Guardián de mi meta |

#### Cinco trofeos especiales propuestos

1. **Mi mañana en marcha**. Lograr 5 días en cada una de las rutinas
   de cama y ventanas, y mochila y merienda.
2. **Inventor de ideas**. Lograr 5 días en electrónica y 5 en programación.
3. **Explorador curioso**. Lograr 5 días en matemáticas, lectura y piano,
   en cada actividad.
4. **Juntos en la mesa**. Lograr 10 días de juegos de mesa con mis padres
   y 5 días fregando los platos.
5. **Mi cofre de talentos**. Ganar la medalla de 5 días en cinco
   actividades distintas que elija el miembro.

### Referencias de producto: autonomía y tareas

Los siguientes ejemplos son orientativos, no obligaciones ni una lista cerrada.
Elegirlos con el niño y adaptarlos a su interés, capacidades y necesidades; la
edad por sí sola no determina el apoyo requerido. Ofrecer pasos concretos,
apoyos visuales opcionales y reconocer el progreso con la ayuda acordada, sin
exigir perfección. Ajustar la supervisión ante calor, cuchillos, productos de
limpieza o animales.

| Área | Actividad de ejemplo | Primer paso posible |
| --- | --- | --- |
| Organización | Preparar la mochila | Seguir una lista de tres objetos. |
| Organización | Elegir y preparar la ropa | Elegir entre dos opciones adecuadas. |
| Pertenencias | Guardar juguetes o materiales | Guardar una categoría en su lugar. |
| Dormitorio | Hacer la cama | Acomodar primero la almohada. |
| Comidas | Preparar una merienda | Reunir ingredientes con acompañamiento. |
| Comidas | Poner la mesa | Colocar plato, vaso y cubiertos con apoyo visual. |
| Comidas | Recoger utensilios | Llevarlos al lugar acordado. |
| Ropa | Separar ropa para lavar | Usar recipientes identificados. |
| Ropa | Doblar y guardar prendas | Comenzar con toallas o camisetas. |
| Hogar | Regar una planta | Utilizar una medida de agua acordada. |
| Mascotas | Ayudar a alimentarlas | Medir la porción con supervisión. |
| Planificación | Preparar una lista para una salida | Revisar juntos qué llevar. |
| Dinero | Comparar dos precios | Identificar cuál cuesta más y cuál menos. |
| Compras | Participar en una compra pequeña | Elegir un producto y practicar el pago acompañado. |
| Aprendizaje | Tocar Piano | platicar con el piano y avanzar en sus lesiones. |

### Referencia de producto: matriz de recompensas

Propuesta para discutir al planificar, no fórmula definitiva. Asignar pesos
ajustables del 1 al 4 según tiempo y esfuerzo para cada persona; una tarea breve
puede requerir más esfuerzo por sus pasos o aspectos sensoriales. Los pesos no
deben cambiar automáticamente solo porque una tarea se vuelva más fácil.

| Peso | Referencia orientativa | Ejemplo |
| --- | --- | --- |
| 1 | Breve y conocida | Regar una planta. |
| 2 | Algunos pasos | Preparar la mochila con una lista. |
| 3 | Más tiempo o coordinación | Doblar y guardar una pequeña cantidad de ropa. |
| 4 | Actividad nueva o de varios pasos | Preparar una merienda con el apoyo acordado. |

Ejemplo ilustrativo: cuatro actividades diarias de pesos 1, 2, 3 y 4 durante
cinco días suman 50 unidades de peso por semana. En un mes hipotético de cuatro
semanas suman 200; con un máximo de $2,000 ficticios, cada unidad equivale a
$10. Con un máximo de 100 minutos adicionales por semana, cada unidad semanal
equivale a dos minutos.

| Peso | Dinero por actividad, en el ejemplo | Tiempo adicional, en el ejemplo |
| --- | --- | --- |
| 1 | $10 | 2 minutos |
| 2 | $20 | 4 minutos |
| 3 | $30 | 6 minutos |
| 4 | $40 | 8 minutos |

Cada realización recibiría una modalidad alternativa, no ambas. Si se combinan
elecciones entre actividades, cada recompensa contaría contra el límite de su
modalidad. Al diseñar el cálculo real, considerar el calendario y las actividades
previstas de cada período, redondeo, tareas no realizadas, cambios de calendario
y límites para evitar excederlos. Los importes y minutos aquí son ejemplos, no
una recomendación universal ni valores predeterminados aprobados.

Considerar que el miembro vea la modalidad y valor antes de completar una tarea;
mostrar pasos sencillos, diferenciar tiempo habitual y adicional, y presentar
los cupones con imágenes y descripciones claras. Queda por decidir si el límite
de tres cupones mensuales se refiere a los entregados, los canjeados o ambos, y
si los no utilizados vencen o se acumulan. No condicionar automáticamente los
cupones al cumplimiento de tareas.

### Referencias para las decisiones de producto

- [CDC: apoyos e intervenciones para personas autistas](https://www.cdc.gov/autism/treatment/).
  Describe apoyos como rutinas visuales y demostraciones. Orienta el diseño de
  instrucciones claras y apoyos opcionales, adaptados a cada persona; no implica
  que una estrategia funcione igual para todos ni una promesa terapéutica.
- [AAP: tareas apropiadas para niños](https://www.healthychildren.org/English/family-life/family-dynamics/communication-discipline/Pages/Chores-and-Responsibility.aspx).
  Recomienda ajustar las responsabilidades a las capacidades, acompañar el
  aprendizaje y no esperar perfección. Orienta la selección gradual de tareas
  y el reconocimiento del progreso con la ayuda acordada.
- [AAP: plan familiar para el uso de medios](https://www.healthychildren.org/English/family-life/Media/Pages/How-to-Make-a-Family-Media-Use-Plan.aspx).
  Propone acuerdos familiares personalizados para equilibrar el uso de medios
  con otras actividades. Orienta la distinción entre el tiempo habitual y los
  minutos adicionales; los valores de la matriz son ejemplos, no límites
  recomendados por la AAP.

Estas referencias son inspiración, no una especificación ni una planificación
aprobada. Sus reglas, módulos y relación con el saldo se definirán cuando se
planifique esa fase; no asumir que una recompensa genera automáticamente un
crédito. No implementar estas funciones durante la Fase 1.

## Fase 3: Mi bolsillo

Planificación futura. En la misma aplicación, la pestaña **Bolsillo**
ayudará al miembro a saber qué dinero lleva y a practicar cómo pagar y
comprobar la devuelta. Los registros de **Bolsillo** se mantienen
separados del saldo ficticio de **Alcancía**. El efectivo disponible y
los gastos con tarjeta también se consultan por separado.

1. **Efectivo.** Registrar cuántos billetes y monedas lleva el miembro
   por denominación. Al escribir el precio, sugerir qué entregar con el
   efectivo disponible, priorizando el pago exacto. El miembro puede
   indicar qué entregó y qué billetes o monedas recibió de devuelta.
   Mostrar la devuelta esperada y avisar si difiere de la recibida.
   Al confirmar, descontar lo entregado y sumar la devuelta recibida.
2. **Tarjeta.** Registrar manualmente las compras hechas con una tarjeta,
   incluida una adicional entregada por el administrador. Si se
   configura un límite, mostrar cuánto queda del límite según los gastos
   anotados. Los registros son informativos. La app no procesa pagos ni
   solicita datos de la tarjeta.

Para el ingreso del precio, usar un importe grande y un teclado numérico.
Usar controles `+` y `−` para ajustar las cantidades de billetes y
monedas. La [referencia de calculadora](pagos/IMG_0025.WEBP) inspira la
jerarquía del importe y la sencillez de los controles. Las
[maquetas de Efectivo y sus recursos](design/mockups/fase-3/README.md)
quedan como referencia para cuando se inicie esta fase.

## Arquitectura prevista

- Consultar la [guía de CloudKit del README](README.md#configurar-cloudkit-para-pruebas)
  para reproducir la configuración del equipo, la firma y la consulta desde un
  iPhone. Para diagnósticos, usar un contenedor de desarrollo y una copia de la
  app con su propio identificador, asociado explícitamente al contenedor. Usar
  pruebas de solo lectura cuando baste para comprobar conectividad y reservar
  los datos ficticios para las pruebas que requieran escrituras.
- La firma de desarrollo para iPhone y la lectura de prueba desde la app
  temporal están verificadas. Registrar nuevas comprobaciones y sus límites en
  [el plan del módulo 2](security/modulo-2-validacion-identidad.md). Validar por
  separado la integración en la app principal, la compartición, la revocación y
  el aislamiento entre cuentas antes de usar datos familiares reales.
- Objetivo: iPhone con SwiftUI y concurrencia moderna de Swift.
- Nivel básico: alcancías, movimientos y metas familiares sin suscripción ni
  cuenta de Firebase. La descarga y el acceso como miembro serán gratuitos.
  Administrar requiere el desbloqueo de pago único descrito más abajo.
  Usar almacenamiento local y evaluar CloudKit para
  compartir y sincronizar entre cuentas iCloud. CloudKit usa internet e iCloud;
  no implica conexión directa entre dispositivos. Las operaciones sin conexión
  se muestran pendientes hasta confirmarse y sincronizarse.
- «En familia» es la configuración de Apple del usuario. Investigar qué puede
  aprovecharse sin suponer acceso automático a la lista de integrantes. Las
  invitaciones y su aceptación en CloudKit son independientes de pertenecer al
  grupo de Apple. No exigir que el usuario cree otra familia en la app; la app
  podrá necesitar una agrupación interna y una vinculación explícita.
- Flujo propuesto de bienvenida: ofrecer «Comenzar como administrador» y
  «Tengo una invitación». Para vincular integrantes, evaluar una invitación
  privada mediante el sistema de compartir de Apple, con un enlace enviado por
  Mensajes o correo y aceptado por la cuenta autorizada. Preferir que el enlace
  facilite la incorporación sin pedir el correo del administrador; un código
  manual es una alternativa por diseñar, no una función automática de CloudKit.
  El nombre o apodo identifica visualmente a la persona y no sustituye su
  identidad. El administrador introduce el correo asociado a la cuenta de
  Apple del invitado antes de compartir el enlace. Consultar esa cuenta con
  CloudKit y usar el nombre o contacto que devuelva para las invitaciones
  pendientes. Validar el recorrido al instalar
  la app después de recibir el enlace y los requisitos de cuentas infantiles.
  Si CloudKit reconoce el correo y omite el identificador, se puede preparar
  un solo enlace privado para esa cuenta. Apple verifica al destinatario al
  abrirlo. La app del administrador habilita después el buzón y el historial
  para el participante aceptado. El miembro usa el mismo enlace y la app
  indica que los permisos siguen pendientes mientras se completa la operación.
  El recorrido se verificó en Debug con dos cuentas de Apple. Antes de usar
  datos reales, completar los casos abiertos del plan de validación.
- Recuperación propuesta para el nivel básico: al reinstalar o restaurar un
  iPhone, ofrecer de forma visible y discreta «Ya usé la app / Recuperar acceso».
  La persona debe tener iniciada en iCloud la misma cuenta de Apple utilizada
  anteriormente; la app comprobará su disponibilidad y recuperará los datos
  confirmados y las alcancías compartidas cuyo acceso siga vigente. No exigir
  cuenta de Firebase con registro propio ni contraseña de la app. Diseñar estados de carga,
  errores, cuenta distinta, acceso revocado y recuperación de participantes;
  validar específicamente cuentas infantiles y reinstalación en dispositivos.
  El creador acepta que los cambios locales aún no sincronizados podrían perderse
  al formatear, pues espera que los dispositivos tengan internet con frecuencia;
  no garantizar sincronización inmediata ni presentar cambios pendientes como
  confirmados. La disponibilidad de iCloud, autorización segura y recuperación
  siguen sujetas a pruebas técnicas; la demostración actual no recupera datos.
- Autorización: la interfaz no es un control de seguridad. Cada operación
  sensible requiere autorización del lado de confianza antes de escribirse.
  CloudKit desde el cliente no sustituye una política de roles de grano fino.
- Antes de desarrollar, realizar una prueba técnica de CloudKit para validar
  privacidad, autorización e inmutabilidad: un participante con escritura
  puede modificar o eliminar registros compartidos. Si no se satisfacen los
  requisitos, evaluar un componente de confianza gratuito o acordar un cambio
  explícito de reglas; no afirmar que la seguridad ya está resuelta.
- Modelos mínimos: `Family`, `FamilyMember`, `PiggyBank`, `LedgerEntry` y
  `SavingsGoal`; relacionar permisos e identidades con la familia y alcancía.
- Almacenamiento local recomendado para los módulos de persistencia: una base
  privada SQLite, por ejemplo `CofreDeSuenos.sqlite`. Guardar alcancías,
  depósitos, gastos y metas como registros relacionados, con importes enteros
  en unidades menores y saldo derivado de los movimientos. Validar el motor
  antes de implementarlo. CloudKit compartirá y sincronizará registros
  autorizados (`CKRecord`) sin copiar el archivo SQLite entre dispositivos.
  Si se añade exportación, usar `.csv` para el historial tabular y `.json`
  para una copia estructurada con alcancías, movimientos y metas. La
  exportación no forma parte de la prueba actual.
- `LedgerEntry` contiene identificador, alcancía propietaria, tipo, importe en
  unidades menores, descripción, fecha de creación y autor. Nunca se edita ni
  se elimina para corregir un movimiento: se crea un movimiento compensatorio.
- `SavingsGoal` contiene nombre, importe objetivo, fecha objetivo opcional y
  estado. La meta activa no reserva fondos. Al completarla se registra
  un gasto en su alcancía.
- El futuro registro de gastos desde un correo del padre no pertenece a esta
  fase. Si se diseña después, debe entrar por una integración autenticada en el
  servidor, nunca por lectura directa y sin validar del correo en la app.

## Modelo de pago

- Incidente de la beta 1.0.0 (1): StoreKit informó que los productos no
  estaban disponibles y bloqueó el acceso de un administrador existente.
  La compilación 1.0.0 (2) retira temporalmente la pantalla obligatoria de
  compra. Investigar la disponibilidad de productos, validar compra y
  recuperación antes de volver a activar el control de acceso. No eliminar
  datos locales ni de CloudKit durante el diagnóstico.
- La compilación 1.0.0 (2) se subió y se asignó a «Pruebas internas».
  La duplicación del iPhone se desconectó por uso del dispositivo antes de
  instalarla. Queda por confirmar la familia y los datos en el iPhone.
- App Store Connect muestra que es necesario actualizar la información de
  la entidad legal antes de firmar el acuerdo de apps de pago. El titular
  debe revisar ese requisito. Es una posible causa de la indisponibilidad
  de productos y aún no se ha confirmado como causa única.

- La compilación 1.0.0 (1) se subió a App Store Connect con la advertencia
  conocida del SDK y se asignó al grupo «Pruebas internas» de TestFlight.
  Falta confirmar la instalación y las transacciones en dispositivos.
- Se crearon en App Store Connect dos productos no consumibles en estado
  «Prepare for Submission», con disponibilidad seleccionada para todos los
  territorios. La prueba tiene precio cero y el desbloqueo US$0.99 para la
  beta. Ese precio es la configuración real del producto y debe revisarse
  antes de publicar; después se estableció US$4.99. La ficha de la prueba utiliza un nombre sin duración; la beta indica
  explícitamente una hora. Falta verificar compras y restauración y
  completar los datos necesarios para revisión de Apple.
- Para la próxima prueba de StoreKit, el creador eligió la versión 1.0.0
  con compilación 1. Confirmar que App Store Connect acepte esa combinación
  antes de distribuirla, pues ya existen compilaciones beta 1.8.6.
- Pendiente de validación: StoreKit para la prueba y el desbloqueo del
  administrador. La prueba dura 60 días en todos los entornos y el precio
  definitivo es US$4.99.
- `AdministratorPurchaseStore` consulta productos, verifica transacciones
  y ofrece restauración. El archivo
  `Configuracion/Administrador-pruebas.storekit` describe los productos
  locales. El acceso de administrador consulta StoreKit y los miembros
  conservan su entrada. Falta configurar y verificar los productos de App
  Store Connect y ejecutar
  compras y restauraciones de prueba antes de considerar terminado StoreKit.
- Pendiente de preparación para publicar: el creador informó que la Mac
  Intel no permite actualizar a Xcode 27.3. Planea adquirir una Mac
  compatible antes de abril de 2027, cuando Apple exige el SDK de iOS 27
  o posterior para nuevas subidas. Volver a compilar y probar con Xcode 27
  antes de distribuir el nuevo archivo.
- El creador confirmó que probó un gasto sin conexión en TestFlight y que
  apareció una sola vez en ambos dispositivos después de reconectar. Faltan
  los demás casos individuales de la validación entre cuentas.

- Distribuir una sola app de descarga gratuita en App Store. Cobrar al
  administrador por habilitar la administración básica. Los miembros de
  cualquier edad se unen gratis mediante una invitación válida y conservan
  las funciones que corresponden a su rol sin compra ni suscripción.
- Al elegir «Comenzar como administrador», comprobar primero si la cuenta
  ya tiene una compra vigente o una prueba activa. A quien pueda iniciar una
  prueba, ofrecer **60 días gratis** de administración. Antes de que acepte,
  mostrar la duración, qué funciones dejarán de estar disponibles al vencer
  y el precio localizado del desbloqueo permanente. El precio objetivo del
  pago único es **US$4.99** en la tienda de Estados Unidos.
- Motivación interna del precio: US$4.15 hace referencia al 15 de abril,
  cumpleaños del hijo del creador. Mantener esta explicación únicamente en
  `AGENTS.md`, fuera de la interfaz, las notificaciones y cualquier otro
  contenido de la app o de su ficha pública en App Store.
- Configurar la prueba gratuita y el desbloqueo permanente como compras
  integradas no consumibles separadas. Cuando venza la prueba, ofrecer el
  desbloqueo. Cobrar únicamente si el adulto confirma esa compra mediante
  StoreKit. Habilitar la administración tras verificar la transacción
  correspondiente. Mantener «Tengo una invitación» y la recuperación del
  acceso de miembros sin pantalla de compra.
- Desde la compilación 10 la prueba dura 60 días en todos los entornos, también
  en Sandbox y TestFlight. Hasta la 9 duraba una hora en pruebas. El precio
  definitivo es US$4.99. El vencimiento se comprueba con pruebas de fechas.
- Ofrecer «Restaurar compra» para el administrador que reinstala o cambia
  de dispositivo con la cuenta que compró en App Store. La compra habilita
  la función de administrar, no el acceso a una familia concreta. CloudKit
  confirma por separado la cuenta, la familia y el rol. Una licencia vigente
  permite crear otra familia después de cerrar la anterior sin volver a pagar.
  El flujo gratuito de miembros no depende de compartir compras con «En familia».
- Los estados pendiente, cancelado y revocado de una compra requieren
  tratamiento explícito. Mantener la recuperación de datos y el acceso por
  invitación sujetos a sus permisos y evitar borrar datos por un cambio de
  licencia. Antes del lanzamiento, verificar si App Store Connect permite
  el precio de US$4.99 configurado en App Store Connect, mostrar siempre el precio
  que devuelve StoreKit y probar el vencimiento, la compra y la restauración. No habilitar cobros
  durante la prueba de identidad.
- La compra única de administración y la futura suscripción avanzada son
  productos distintos. Consultar las [reglas de Apple][app-store-purchase]
  y la [documentación de StoreKit][storekit-purchase].

[app-store-purchase]: https://developer.apple.com/app-store/review/guidelines/#in-app-purchase
[storekit-purchase]: https://developer.apple.com/in-app-purchase/

## Funciones avanzadas futuras

- Ofrecer opcionalmente mediante suscripción un panel web y registro de gastos
  por Alexa. La alcancía básica debe seguir disponible sin suscripción. Evaluar
  StoreKit y el alcance de la suscripción para el grupo familiar.
- **Planificación: Firebase sustituye a Supabase** como candidato para las
  funciones avanzadas y la futura interoperabilidad con Android. Conservar la
  experiencia básica de Apple con CloudKit, sin registro ni suscripción
  avanzados. La sincronización adicional se activa solo con consentimiento y
  cuando el administrador contrata la función correspondiente.
- En Apple, el administrador se registra con correo al habilitar el servicio
  avanzado. Una familia con administrador y miembros Android usaría Firebase
  como backend. Para la primera combinación multiplataforma, el administrador
  de iPhone invita al miembro Android, quien inicia sesión con Google. Los
  miembros no pagan una suscripción propia. La combinación administrador
  Android con miembro iPhone queda para una decisión posterior.
- **Propuesta sin puente dependiente del administrador:** en el modo avanzado,
  cada dispositivo autorizado se comunica directamente con Firebase;
  Firebase Authentication, Cloud Firestore y funciones del servidor verifican
  identidad, permisos, operaciones y estado confirmado. El iPhone administrador
  no necesita estar encendido ni ejecutar la app después de la activación y la
  migración inicial. Definir cómo vincular de forma segura a cada miembro de
  iPhone sin registro adicional visible y cómo recuperar o revocar su acceso.
- CloudKit mantiene el funcionamiento básico Apple sin la suscripción avanzada.
  En modo avanzado, Firebase sería la autoridad confirmada entre plataformas y
  CloudKit debe seguir actualizándose con los cambios confirmados, para conservar
  una copia activa y posibilitar el retorno al modo básico. La propagación a
  CloudKit puede estar pendiente; no presentar ambas copias como sincronizadas
  hasta verificarlo. Mantener la lectura y escritura multiplataforma de Firebase
  sin depender del iPhone administrador una vez concluida la migración.
- Investigar la escritura autorizada de Firebase a las bases privadas y
  compartidas de CloudKit mediante servicios web y autorización del propietario,
  incluidos permisos, renovación, revocación y restricciones de Apple. La
  documentación de Apple distingue los servicios autenticados por usuario;
  no asumir que una clave de servidor concede acceso permanente a datos
  privados. Como alternativa, evaluar un dispositivo Apple autorizado que
  publique los cambios en CloudKit cuando esté disponible: esto retrasaría la
  actualización de CloudKit, pero no debe bloquear Firebase. Ninguna de las
  alternativas está validada; definir manejo de conflictos, seguridad y
  recuperación antes de prometer sincronización continua.
- **Opciones pendientes para reflejar Firebase en CloudKit:**
  1. Investigar servicios web de CloudKit con autorización explícita del
     propietario, renovaciones y pruebas de escritura en las zonas privadas y
     compartidas reales. `CKFetchWebAuthTokenOperation` genera credenciales
     de corta duración y un solo uso; no asumir que garantizan un puente de
     servidor autónomo. Ver la documentación oficial de Apple:
     https://developer.apple.com/documentation/cloudkit/ckfetchwebauthtokenoperation
  2. Evaluar un dispositivo Apple autorizado como publicador de operaciones
     confirmadas. El modelo actual mantiene el historial del miembro en solo
     lectura; permitir que otro dispositivo publique exigiría rediseñar y
     probar explícitamente autorización, revocación y validación, sin relajar
     la seguridad por comodidad. No suponer que basta con instalar la app.
  3. Como último recurso, el iPhone del administrador publicaría la cola a
     CloudKit cuando tenga conectividad y tiempo de ejecución. Si no está
     disponible, Firebase continúa para los dispositivos autorizados y CloudKit
     queda desactualizado hasta una sincronización confirmada.
  **Investigación documental de la opción 1:** no se encontró un mecanismo
  oficial documentado que garantice escritura desatendida e indefinida de
  Firebase en la base privada de CloudKit sin una sesión autorizada del usuario.
  La referencia histórica de servicios web de Apple describe la clave
  servidor a servidor para la base pública, no como acceso a las bases privadas:
  https://developer.apple.com/library/archive/documentation/DataManagement/Conceptual/CloudKitWebServicesReference/SettingUpWebServices.html
  La base privada requiere autenticación de usuario. Apple documenta que el
  token de `CKFetchWebAuthTokenOperation` es de corta duración y de un solo
  uso; no confundirlo con otros tokens o sesiones web:
  https://developer.apple.com/documentation/cloudkit/ckfetchwebauthtokenoperation
  La referencia web archivada describe una sesión web de 30 minutos o de dos
  semanas al elegir mantener la sesión; estos valores no prueban renovación
  automática ni constituyen garantía actual para otros mecanismos. CloudKit JS
  documenta acceso privado de usuarios autenticados, no una integración
  permanente automática de Firebase:
  https://developer.apple.com/documentation/cloudkitjs/cloudkit.database
  La guía de herramientas de desarrollo de Apple describe otro tipo de token
  de usuario de vida corta y autenticación interactiva; no extrapolar sus
  permisos a un backend de producción:
  https://developer.apple.com/icloud/cloudkit/automating/
  Conclusión: opción 1 no demostrada para uso autónomo continuo. Pendiente un
  prototipo con cuentas ficticias, revisión de la documentación vigente y, si
  procede, consulta a Apple sobre renovación, revocación, zonas compartidas,
  permisos, retención y uso en producción. No guardar contraseñas de Apple ni
  exponer datos familiares en la base pública para eludir esta limitación.
  Mientras tanto, Firebase puede servir a los clientes autorizados de forma
  independiente; la actualización de CloudKit mediante un dispositivo Apple
  autorizado puede demorarse y debe permanecer claramente pendiente.
  **Investigación documental de la opción 2:**
  - Otro iPhone, iPad o Mac del administrador con su misma cuenta de Apple
    podría actuar como propietario y publicar en CloudKit sin ampliar los
    permisos de los miembros. Requiere diseñar la app compatible y validar
    cuenta, acceso a Firebase y operación en ese dispositivo; no implica
    compartir credenciales del administrador con otras personas. No garantiza
    disponibilidad si todos sus dispositivos están apagados o sin ejecución.
  - Con la arquitectura actual, otro miembro usa su propia cuenta de Apple y
    recibe el historial en solo lectura. Su buzón de escritura es independiente
    y no le autoriza a modificar el historial. No puede actualizar ese historial
    directamente sin cambiar permisos o rediseñar la compartición.
  - Apple indica que quien tiene escritura en una compartición puede modificar
    o borrar los registros incluidos, con la excepción de que solo el propietario
    puede borrar la raíz de una jerarquía compartida. Un control en pantalla o
    verificar que el dato vino de Firebase no restringe por sí solo lo que
    CloudKit permite a un participante con escritura:
    https://developer.apple.com/documentation/cloudkit/ckshare/participant
  - Una zona de publicación separada y de mínimo alcance podría limitar qué
    registros se exponen, pero el publicador conservaría escritura sobre lo
    compartido. La autoría, integridad, operaciones falsas o borradas, revocación,
    validación, reparación y relación con los historiales existentes requieren
    diseño y pruebas. No se ha demostrado una alternativa que conceda escritura
    segura al historial manteniendo los mismos permisos de solo lectura.
  - Firebase puede seguir atendiendo dispositivos autorizados mientras la
    publicación a CloudKit espera. Una cola persistente debe preservar ID,
    generación, orden, estado de confirmación y reintentos idempotentes. Si
    Firebase y CloudKit difieren, no anunciar que CloudKit está actualizado ni
    volver al modo básico hasta conciliar o informar el estado.
  - Las notificaciones de segundo plano no garantizan ejecución o entrega;
    probar aplicación abierta, segundo plano, cierre forzado, dispositivo
    apagado, reconexión y caducidad/revocación de permisos. Apple lo advierte en:
    https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app
  Recomendación provisional: primero evaluar un segundo dispositivo del mismo
  administrador. Usar un miembro publicador solo tras una revisión de seguridad
  y pruebas específicas; reservar el iPhone administrador como último recurso.
  **Investigación y propuesta de la opción 3: puente del administrador.**
  - Firebase confirma y valida cada operación antes de incorporarla a una
    cola durable de publicación por familia, con identificador estable,
    generación, secuencia o dependencia, destino y estado. La operación
    confirmada y su entrada de cola deben crearse de forma atómica dentro de
    Firebase; el puente no altera un movimiento ya confirmado ni publica
    datos de una generación anterior o una familia sin autorización.
  - El iPhone del administrador, usando su identidad y permisos de propietario
    de CloudKit y su sesión autorizada en Firebase, consulta la cola al abrir la
    app y cuando iOS conceda ejecución. Antes de publicar revalida cuenta,
    membresía, generación y destino. Aplica el identificador original a la zona
    correcta, comprueba el resultado y solo entonces registra el acuse en
    Firebase. Firebase y CloudKit no comparten una transacción: si se interrumpe
    después de publicar y antes del acuse, el reintento verifica el mismo ID y
    contenido sin duplicar. Un ID igual con contenido distinto exige revisión.
  - Si el iPhone está apagado, sin internet, sin sesión válida o iOS no ejecuta
    la app, Firebase sigue disponible para los clientes autorizados y conserva
    los cambios no acusados según una política de retención por definir.
    CloudKit queda atrasado; los clientes que solo lean CloudKit pueden ver datos
    antiguos. Al restablecer acceso, el puente recupera los pendientes, respeta
    el orden y las dependencias por alcancía y concilia sin reproducir duplicados.
    No borrar datos confirmados ni prometer recuperación de información local
    que se haya perdido antes de enviarse.
  - Solicitar notificaciones silenciosas y tareas de actualización en segundo
    plano es una optimización, no un plazo ni entrega garantizados. Al abrir,
    recuperar conectividad o recibir una oportunidad del sistema, reintentar;
    iOS puede limitar la ejecución y el cierre forzado debe probarse. Para
    fallos transitorios aplicar espera creciente y respetar `retryAfterSeconds`
    cuando CloudKit lo informe. Ante acceso revocado, cuenta cambiada, borrado,
    conflicto, cuotas o error permanente, detener lo afectado y mostrar una
    acción comprensible; no reintentar indefinidamente como si fuera temporal.
  - Mostrar por separado «confirmado en Firebase» y «pendiente en CloudKit»;
    mantener diagnóstico discreto para administración. No volver al modo básico
    ni afirmar respaldo actualizado antes de conciliar y verificar. Definir
    retención, eliminación, permisos de servicio y recuperación de la cuenta.
  - Lo existente en Fase 1 contiene una cola local de CloudKit, tiempo breve
    de ejecución, tareas de actualización y reintentos de red, pero **no** un
    puente Firebase-CloudKit. Reutilizar solo tras verificar cobertura; no
    afirmar que los reintentos ya sincronizan Firebase.
  - Validar con datos ficticios: iPhone apagado, sin red o cerrado por el usuario;
    reconexión; interrupción entre escritura y acuse; duplicados; cambios
    concurrentes; borrados; revocación y cambio de cuenta; restauración, límite
    de retención y cancelación del servicio. Registrar tiempos observados sin
    prometer entrega inmediata. Referencias oficiales:
    https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app
    https://developer.apple.com/documentation/cloudkit/ckerror/retryafterseconds
    https://firebase.google.com/docs/functions/firestore-events
  **Decisión aceptada:** usar el iPhone del administrador como puente principal
  para publicar en CloudKit, sin bloquear el funcionamiento multiplataforma de
  Firebase. Si dispone de otro dispositivo Apple propio con la misma cuenta y
  una app compatible, utilizarlo como respaldo opcional del puente, sujeto a
  desarrollo y pruebas, sin exigir ese dispositivo ni compartir credenciales. Ambos dependen de que algún dispositivo propietario tenga red
  y tiempo de ejecución; CloudKit puede quedar atrasado. Mantener la opción 1
  solo como investigación, pues el acceso autónomo y renovable a datos privados
  no está demostrado. No conceder escritura al historial de un miembro para
  esta función sin rediseño y revisión de seguridad.
  Pendientes previos a implementación: elegir y probar la migración y la
  vinculación segura de dispositivos; cola en Firebase, identificadores,
  acuses e idempotencia entre servicios; concurrencia, borrados y cambios de
  permisos; estado de atraso y resolución de fallos; pruebas de iPhone apagado,
  cierre forzado y reconexión; política de retención y salida de la suscripción;
  estimación de costos y validación de credenciales o consulta a Apple para la
  opción 1. Ninguna opción promete ejecución continua o sincronización inmediata.
  En todos los casos conservar cola durable por familia, identificadores
  estables, acuses y reintentos idempotentes; exponer el retraso sin dar por
  sincronizada una escritura fallida. Antes de implementar, verificar credenciales
  renovables, permisos reales, revocación, conflictos, cierres, costos y retorno
  al modo básico. No prometer ejecución continua ni sincronización inmediata.
- Los cambios sin conexión se guardan como pendientes; el servidor valida saldo,
  pertenencia, autorización e idempotencia antes de confirmarlos. Resolver
  operaciones simultáneas y explicar rechazos. Las notificaciones y ejecución
  en segundo plano dependen de iOS y Android; no prometer entrega inmediata.
- La arquitectura, costos, invitaciones, recuperación y permisos de cuentas
  infantiles siguen sujetos a planificación y pruebas; no implementarlos aún.
- **Migración propuesta de CloudKit a Firebase:**
  1. El administrador inicia sesión, acepta la copia de datos y crea una
     migración identificable por familia y generación. Conservar CloudKit y
     comprobar espacio, red, acceso y respaldo antes de comenzar.
  2. Sincronizar las colas accesibles y obtener un corte verificable de los
     registros confirmados y permisos. Mantener los cambios nuevos en cola
     durante el cambio de autoridad; no asumir que la interfaz impide escribir
     desde clientes antiguos. Enumerar miembros, alcancías, movimientos,
     correcciones, metas, ajustes, fotos autorizadas y eliminaciones vigentes.
  3. Subir por lotes reanudables a un área aislada de Firebase, preservando
     identificadores, fechas, importes enteros, autorías y relaciones. Usar una
     clave estable por familia y operación. Repetir el mismo identificador no
     duplica; contenido distinto con igual identificador produce conflicto.
  4. Comparar identidades, relaciones, registros y saldos derivados por
     alcancía, incluyendo borrados y permisos. Revisar los cambios posteriores
     al corte con cursores por zona de CloudKit y repetir la conciliación.
     No activar Firebase si faltan registros, hay errores o discrepancias.
  5. Publicar un cambio de generación y autoridad solo cuando el servidor
     confirme las comprobaciones y los clientes compatibles. Conservar CloudKit
     sin borrarlo. Desde entonces el servidor valida las nuevas operaciones;
     no ejecutar dos libros mayores independientes como autoridad.
  6. Un dispositivo desconectado o una versión antigua no bloquean para
     siempre la planificación, pero no se considera reconciliado: al volver
     debe verificar familia y generación, enviar su cola con el identificador
     original y someter cada operación a validación. Conservar y explicar
     rechazos o conflictos; no afirmar que se recuperan datos locales borrados.
  7. Si se interrumpe antes del cambio, reanudar o cancelar preservando la
     fuente. Después de activar Firebase, no revertir simplemente al estado
     antiguo: planificar una reconciliación inversa verificable y conservar
     ambas copias. La activación, reversión, compatibilidad de versiones y el
     tratamiento de buzones tardíos siguen sujetos a diseño y pruebas.
  Probar interrupciones, reintentos, cambios durante la copia, dispositivos
  sin conexión, revocaciones, saldos concurrentes y divergencias antes de
  ofrecer la migración. No prometer ausencia absoluta de pérdida.
- Diseñar y probar la cancelación y el retorno al nivel básico: conservar y
  recuperar el historial completo, conciliar operaciones pendientes, evitar
  escrituras divergentes y no borrar datos por cancelar. Definir exportación,
  retención y acceso antes de ofrecer la suscripción; no prometer una transición
  automática hasta verificarla.
- Alexa requerirá una skill, vinculación de cuenta y autorización; comprobar los
  requisitos de OAuth, idiomas, regiones y dispositivos infantiles al diseñarla.
  El panel web y Alexa no forman parte de la implementación activa de Fase 1.

## Planificación modular: Firebase y compatibilidad multiplataforma

**Estado: planificación; sin implementación autorizada todavía.** El inicio
del módulo 1 de Firebase queda pendiente. Mantener la
experiencia básica Apple con CloudKit. El modo multiplataforma usa Firebase
como autoridad confirmada; el iPhone del administrador publica los cambios en
CloudKit y otro dispositivo propio con la misma cuenta puede servir de respaldo
opcional. Ningún dispositivo puente garantiza ejecución continua.

1. **Alcance y decisiones:** definir activación y suscripción, consentimiento,
   datos incluidos, costos y límites de familias solo Android. Resultado: reglas
   aprobadas, casos de uso y criterios medibles sin afectar el modo básico Apple.
2. **Proyecto y entornos Firebase:** preparar proyectos aislados de desarrollo y
   producción, controles de acceso, presupuestos, alertas y configuración sin
   secretos en la app. Resultado: ambientes separados y configuración verificable.
3. **Identidad y familia:** el administrador Apple vincula su cuenta por correo;
   el administrador Android usa Firebase; el miembro Android acepta una
   invitación e inicia sesión con Google. Diseñar el vínculo seguro del miembro
   iPhone sin registro visible adicional. Resultado: membresías recuperables y
   revocables; cuentas infantiles y consentimiento aún por validar.
4. **Modelo y autorización:** diseñar familia, miembros, alcancías, movimientos,
   correcciones, metas, fotos y permisos. Reglas de Firebase y funciones de
   servidor validan acceso, autoría y operaciones. Resultado: aislamiento
   entre familias, menor privilegio, auditoría y pruebas negativas.
5. **Operaciones y saldo:** validar depósitos, gastos y metas en el servidor;
   conservar importes enteros, identificadores estables, historial y saldo
   derivado. Resultado: reintentos idempotentes, control de concurrencia y
   respuesta clara ante saldo insuficiente o rechazo.
6. **Migración desde CloudKit:** copiar a un área aislada, preservar identidades
   y registros, comparar datos y saldos, conciliar pendientes y cambiar la
   autoridad solo al completar las verificaciones. Resultado: proceso reanudable
   y plan de reversión; dispositivos antiguos o desconectados se reconcilian al
   volver. No borrar la fuente ni prometer pérdida imposible.
7. **Puente Firebase–CloudKit:** crear una cola durable con acuses y reintentos;
   el iPhone propietario publica y verifica en CloudKit. Diseñar el respaldo
   opcional de otro dispositivo propio, coordinación entre puentes y protección
   ante ejecuciones simultáneas. Resultado: no duplicar y distinguir Firebase
   confirmado de CloudKit pendiente, sin depender del puente para Firebase.
8. **Clientes y experiencia sin conexión:** conectar las pantallas aprobadas de
   iPhone al modo avanzado y definir el futuro cliente Android, con una cola
   local y sincronización al recuperar conexión. Resultado: operaciones
   pendientes claras, autorización por rol y ausencia de datos cruzados.
   Administrador Android con miembro iPhone queda para decisión posterior.
9. **Activación, recuperación y cancelación:** vincular el acceso avanzado a
   suscripción según las reglas de cada plataforma, restaurar acceso, conservar
   datos y diseñar conciliación inversa antes de volver al modo básico. Resultado:
   comportamiento aprobado ante vencimiento, cancelación y cambios pendientes.
10. **Calidad y lanzamiento gradual:** ejecutar pruebas unitarias, integración,
    seguridad y dispositivos reales: redes intermitentes, puente apagado,
    duplicados, revocación, cuentas infantiles y recuperación. Medir costos y
    tiempos sin prometer entrega inmediata. Resultado: matriz aprobada antes de
    habilitar el servicio a familias reales.

El desarrollo y el orden final están sujetos a decisión. Alexa, el panel web y
la adaptación iPad se planifican por separado; Firebase no los implementa por sí
solo. Antes de tocar código, revisar `security/AGENTS.md` y ejecutar las pruebas
completas tras cambios grandes.

## Internacionalización pendiente

El creador solicitó español dominicano e inglés de Estados Unidos, con el
idioma inicial del iPhone y un selector persistente en ambos perfiles. El
selector y un catálogo bilingüe están implementados. Se revisaron las 27
expresiones identificadas y se añadieron traducciones para estados, errores y
confirmaciones. La auditoría automática no sustituye la validación visual de
todos los recorridos en ambos roles y los avisos reales en iPhone; completar esa
validación antes de distribuir la funcionalidad. Los mensajes de error que
entrega iOS o iCloud pueden mantener el idioma del sistema. Validar pluralización,
fechas y moneda en ambos idiomas. Conservar los nombres y conceptos escritos por
la familia sin traducirlos como etiquetas. El nombre bajo el icono sigue siendo
«Mis sueños».

`localization/en-US-draft.json` conserva las traducciones, y
`tooling/audit_localization.py` revisa parámetros y posibles literales sin
extraer. Sus resultados requieren revisión manual y no abarcan todos los
mensajes dinámicos. El catálogo activo es `Alcancia/Localizable.xcstrings`.

En Inicio, los formularios del administrador requieren elegir alcancía si hay
más de una disponible. Con una sola, se selecciona automáticamente; aplicar
la misma regla al crear metas. Las vistas abiertas desde una alcancía mantienen
su destino explícito. No permitir guardar un movimiento con una selección
inexistente o retirada.

## Interfaz y activos

Modo oscuro (31 de diciembre de 2026): la app sigue la apariencia del sistema
en ambos roles y en las dos líneas gráficas. La apariencia clara no cambia.

- Usar solo colores de `Palette` o `ClassicPalette`, que ya traen los dos
  valores. Un color nuevo se crea con `Color(light:dark:)`.
- `surface` es el fondo de tarjetas; no usar `.white` como fondo.
- Con texto blanco encima, usar `inkFill`, `blueFill` o `coralFill`. `ink` y
  `blue` son para texto y bordes, porque se aclaran de noche.
- Las sombras usan `Palette.shadow`. El modo sencillo usa `classicTint()`.
- `DarkAppearanceTests` exige un contraste de 4.5 a 1. Ver el PDF 211 y
  `design/mockups/fase-1/modo-oscuro-*.png`.
- Revisado con la familia de prueba como administrador en iPad: Inicio, perfil,
  familia, miembros, alcancías e invitaciones; Inicio también en horizontal y
  con textos grandes. El resto se revisó con datos de ejemplo.
- Pendiente: el miembro con una familia vinculada y los dispositivos reales.

Los mockups de Fase 1 están en `design/mockups/fase-1/` y los activos reutilizables
en `design/assets/`. Son referencias visuales, no una especificación final ni
una fuente de verdad de texto o accesibilidad. Mantener experiencias distintas:

Para cambios de pantallas, obtener una captura real de la app ejecutándose en el
simulador, guardarla en `design/mockups/fase-1/` y mostrarla en el chat. No
presentar imágenes generadas como capturas ni sustituir la interfaz por una
interpretación inventada. Si no es posible obtener una captura, comunicarlo.

- Administrador: selección de miembro, crédito ficticio e historial autorizado.
- Miembro: saldo disponible, gasto manual, movimientos propios y metas.

Los mockups existentes son ejemplos iniciales de padre e hijo; deben actualizarse
cuando se retome el diseño para representar también miembros adultos.

El avatar identifica al perfil de la persona; el símbolo identifica su alcancía
y puede mostrarse en la esquina superior derecha de su tarjeta. Más adelante,
la configuración del miembro permitirá elegir o cambiar su imagen de perfil.
En la sesión confirmada de ambos roles, permitir elegir la foto con el
selector nativo de iOS. Mostrarla en Inicio y Mi perfil. Conservar
la foto anterior si se cancela o falla la selección. El administrador
ve el retrato autenticado de cada miembro en la tarjeta de su alcancía
personal. Conservar el símbolo de las alcancías compartidas.

Usar símbolos de SF cuando un icono del sistema sea suficiente. Todo recurso
raster nuevo debe guardarse como archivo individual dentro de `design/assets/`
y en una ubicación apropiada del proyecto `Alcancia/`, sin sobrescribir activos
existentes. Las alternativas de iconos se guardan en `design/assets/icons/` y
`Alcancia/AssetsPropuestas/Iconos/`; solo integrar un icono en el catálogo de la
app cuando el creador haya elegido una opción.

## Convenciones al comenzar el desarrollo

- Usar `README.md` para configurar, ejecutar, verificar y resolver problemas
  de la app. Usar `AGENTS.md` como memoria del proyecto: planificación,
  decisiones, definiciones, estado y pendientes de los módulos. Al cerrar un
  módulo, registrar el estado en la memoria y enlazar el procedimiento o
  la evidencia técnica desde el README.
- `CLAUDE.md` es el archivo de agente de Claude y resume este documento.
  Cuando un cambio amerite actualizar `AGENTS.md` y afecte lo que se resume
  allí, actualizar también `CLAUDE.md` en la misma tarea.

[usage-log]: logs/llm-usage.md
[usage-guide]: LLM_USAGE_METRICS.md

- Antes de entregar cambios en la app de iOS, compilar Debug y Release
  e informar el resultado de ambas configuraciones. Si una compilación
  está bloqueada, indicar la causa.
- Guardar las herramientas de automatización reutilizables en `tooling/`.
  Parametrizar rutas y entradas para que puedan ejecutarse desde Terminal y
  documentar sus dependencias y ejemplos en [el manual](tooling/README.md).
  Reutilizar o ampliar una herramienta existente antes de crear otro script
  para reducir trabajo repetido y consumo de tokens.
- Registrar el uso de modelos por módulo en [el registro de consumo][usage-log]
  según [la guía de métricas][usage-guide]. Usar el registro local de Codex
  y `tooling/codex_usage.py` para consultar solo los metadatos y contadores
  necesarios. Incluir pruebas, correcciones y reintentos en el mismo módulo.
  Dejar vacíos los valores desconocidos, marcar los acumulados incompletos
  como `partial` y cerrar el módulo con evidencia verificable.
- Para los PDF nuevos, guardar el Markdown en `aprendiendo-swift/fuentes/`,
  generar el documento con `tooling/generate_pdf.py` y revisar las páginas
  con `tooling/render_pdf.py`. Usar bloques `diff` para los ajustes a
  código existente y bloques sin `diff` para fragmentos totalmente nuevos.
  Los scripts específicos de informes anteriores se conservan como referencia.
- Para cada cambio de código o configuración (incluidos Swift y JSON), crear en
  `aprendiendo-swift/` un PDF que explique en
  español, con claridad profesional y nivel intermedio, qué cambió, por qué,
  los fragmentos de código relevantes, su funcionamiento, pruebas y límites.
  Incluir pantallas cuando aporten valor y distinguir mockups de capturas reales.
  Al inicio, incluir una sección «Cambios solicitados y aplicados» que interprete
  y reformule con claridad lo pedido y realizado, sin copiar literalmente el
  mensaje original ni sus posibles errores. Distinguir cualquier solicitud que
  no se haya aplicado y explicar su estado. Después, mostrar un árbol visual
  limitado al proyecto de Xcode. En el árbol, indicar junto al nombre de cada
  archivo o carpeta relevante una descripción breve de su función, como en el
  PDF 33. Incluir también un mapa con la función de cada elemento relevante.
  Identificar cada explicación y bloque
  de código con su ruta de proyecto,
  en un tamaño de letra discretamente menor que el texto principal.
  No generar un PDF cuando el único cambio sea crear una imagen.
  En los PDF, para cambios o ajustes sobre código existente, mostrar las
  líneas eliminadas en rojo y tachadas, y las líneas añadidas en verde. Los
  archivos nuevos y los bloques de código completamente nuevos que no cambian
  código anterior se presentan en negro. Identificar junto a cada comparación
  o bloque nuevo la guía de estilo y la regla aplicada, sin añadir esas
  referencias al código fuente.
  Usar un nombre descriptivo nuevo y conservar las guías anteriores.
- Cumplir `style-guides/swift.md` para Swift, `style-guides/json.md` para
  intercambios JSON y `style-guides/markdown.md` para documentación.
- Usar nombres de dominio claros en inglés dentro del código; el texto de la
  interfaz se localiza y se mantiene en español dominicano como primer idioma.
- Diseñar para Dynamic Type, VoiceOver, contraste suficiente y entradas de
  importes accesibles.
- Tras completar un proceso y cerrar su mensaje de resultado, regresar a la
  pantalla anterior. En operaciones reales, hacerlo solo después de confirmar
  el resultado; conservar la pantalla y explicar errores o estados pendientes.
- Escribir pruebas para el cálculo de saldo, aislamiento de familia/alcancía,
  permisos de rol, idempotencia y movimientos compensatorios antes de integrar
  CloudKit.
- Antes de añadir un endpoint, una regla de compartición o una migración de
  esquema, leer `security/AGENTS.md`.

### Prueba aislada de StoreKit en la beta 1.0.0 (3)

El creador confirmó que recuperó su familia y sus datos en 1.0.0 (2).
App Store Connect mostró activos el acuerdo de apps de pago, la cuenta
bancaria y los dos formularios fiscales. La prueba de compra es voluntaria
para el administrador desde Mi perfil; no bloquea la familia existente ni
modifica la entrada de miembros. La prueba de sandbox dura una hora; el
producto de desbloqueo está configurado en US$0.99 y debe revisarse antes de
publicar. La ficha de prueba usa un nombre sin duración; la app explica que la beta dura una hora.
Validar disponibilidad, vencimiento, compra y restauración en TestFlight antes
de activar el control obligatorio. Apple administra el tiempo de propagación.

El build 1.0.0 (3) se archivó y subió a Apple. Al consultarlo figuraba
«Processing»; aún no estaba asignado a Pruebas internas. Debug y Release
compilaron y pasó la prueba automatizada de duración de StoreKit. La compra,
el vencimiento real, la restauración y la visibilidad del enlace en TestFlight
siguen pendientes de validación en el iPhone.

El creador instaló 1.0.0 (3) y observó la prueba activa, pero no apareció el
botón de desbloqueo y la pantalla indicó que las compras aún no están
disponibles. App Store Connect muestra el producto de desbloqueo en
«Prepare for Submission», disponible en todos los territorios y con precio
US$0.99 en República Dominicana. Falta identificar por qué StoreKit no lo
devuelve y repetir la compra y restauración; no presentar esto como resuelto.

El creador confirmó que, después de aproximadamente una hora, el producto
«Desbloquear administrador» apareció a US$0.99 en TestFlight. También indicó
que, tras borrar y reinstalar la app, se reconoció su compra. La prueba de
vencimiento de una hora y la comprobación específica del botón Restaurar
compra siguen pendientes de confirmación explícita.

### Recuperación de perfil en la beta

El creador informó que al reinstalar TestFlight no recuperó año, apodo ni
avatar del administrador. Se comprobó que `FamilyPrivatePreferences` existe
en Development pero no en Production. El esquema pendiente incluye ese tipo,
`quickAmounts` y cambios de índices y roles; revisar antes de publicarlo. El
código conserva el apodo y el retrato del administrador en un registro
privado separado por cuenta y familia, y usa una imagen neutra mientras no hay foto.
La recuperación real y la copia del perfil previa a reinstalar siguen pendientes
de comprobarse. No se pueden recuperar datos que nunca llegaron a iCloud.

La corrección compiló en Debug y Release y las dos pruebas locales de
preferencias pasaron. La publicación del esquema y la validación en TestFlight
quedan pendientes de aprobación y ejecución.

Con autorización del creador, CloudKit confirmó el despliegue completo del
esquema a Production. Incluyó `FamilyPrivatePreferences`, el campo
`quickAmounts`, índices y cambios de roles revisados. La recuperación en un
usuario real sigue pendiente; no borrar la app antes de confirmar el respaldo.

La beta 1.0.0 (4), con la recuperación de perfil, se archivó y se subió a
App Store Connect. La última consulta mostró «Processing»; la asignación a
Pruebas internas y la validación en dispositivos quedan pendientes.

El creador indicó que el botón «Restaurar compra» funcionó. La compra ya se
había reconocido tras reinstalar; queda pendiente una prueba independiente de
restauración y vencimiento desde una cuenta sandbox sin compras. Al intentar
administrar la cuenta sandbox, iOS mostró «No se puede conectar» y el reintento
repitió el error. No se ha identificado la causa ni se ha borrado el historial.
El creador informó que compartió el build 1.0.0 (4) en Pruebas internas.

### Control de acceso de StoreKit

El creador confirmó en TestFlight, con una cuenta Sandbox nueva, la prueba de
una hora, su vencimiento, la compra de US$0.99 y la restauración después de
reinstalar. También recuperó apodo, año de nacimiento y avatar. Para utilizar
la cuenta Sandbox en TestFlight, cerró sesión únicamente en Contenido y compras.

El acceso del administrador requiere una prueba vigente o desbloqueo verificado,
tanto al comenzar como al recuperar una familia; el miembro entra gratuitamente.
El bloqueo conserva los datos. La entrada vigente se describe en «Entrada y
pantalla de compra del administrador». Está
pendiente validar el bloqueo real y el acceso del miembro en la nueva beta. Antes
de publicar, validar la disponibilidad de los productos. Los 60 días rigen en
todos los entornos desde la compilación 10.
Debug y Release compilaron y pasaron dos pruebas automatizadas de duración y
vencimiento. La nueva versión todavía no se ha subido a TestFlight.

### Precio definitivo de StoreKit

App Store Connect mostró que el producto de prueba es gratuito y no consumible;
la app calculaba entonces 60 días en producción y una hora en Sandbox; desde la
compilación 10 son 60 días en todos los entornos.
El 1 de enero de 2027 se buscó US$4.15 entre todos los precios adicionales del
producto de desbloqueo con Estados Unidos como base y no apareció. Los valores
adyacentes disponibles son US$4.09 y US$4.19. No se cambió el precio de
prueba de US$0.99; queda pendiente que el creador elija el precio definitivo y
validar el funcionamiento de producción y los productos antes de publicar.

El creador eligió US$4.99 como precio definitivo. El 1 de enero de 2027 se
configuró y verificó en App Store Connect como precio vigente del desbloqueo
para Estados Unidos y República Dominicana. Apple calcula precios por región.
Este importe reemplaza el objetivo anterior de US$4.15; su motivación personal
permanece registrada solo como antecedente. El producto continúa en preparación
para envío y la prueba de 60 días en producción sigue pendiente de validación.

Las pantallas de prueba y desbloqueo de StoreKit usan las tarjetas, el cofre y
los botones adaptables de Cofre de Sueños. Desde la compilación 10 «Prueba de
StoreKit» existe solo en Debug; no reemplaza la pantalla de compra ni la
restauración. Validar visualmente ambos idiomas,
modos de color, tamaños accesibles y estados en dispositivos antes de publicar.
Debug y Release compilaron tras el rediseño y las tres pruebas focalizadas de
StoreKit pasaron; falta la validación visual y funcional en dispositivos.

### Diagnóstico y reembolso de prueba de StoreKit

El 1 de enero de 2027 el creador informó que, tras borrar el historial Sandbox,
TestFlight seguía mostrando «Administración desbloqueada». Con su aprobación,
«Prueba de StoreKit» lista las transacciones del desbloqueo y de la prueba:
`environment`, `id`, `originalID`, fechas, `ownershipType`, `revocationDate` y
si siguen en `currentEntitlements`.

- «Reembolsar compra de prueba» aparece solo en transacciones verificadas, sin
  revocar y con `environment == .sandbox`. No habilitarlo para producción.
- El acceso no cambió: `refresh()` ya descarta las transacciones revocadas del
  desbloqueo y de la prueba.
- **Desde la compilación 10, por pedido del creador, el diagnóstico solo existe
  en Debug.** `AdministratorPurchaseDiagnostics.swift` y sus enlaces están dentro
  de `#if DEBUG`, así que su código no se compila en Release. En TestFlight solo
  las compilaciones 8 y 9 permiten ver el diagnóstico y reembolsar.
- En Debug la pantalla de compra también abre el diagnóstico, porque un
  reembolso puede retirar el acceso a Mi perfil.
- Para repetir la prueba gratuita hay que reembolsar las dos compras.
- La compilación 1.0.0 (8), con este diagnóstico, se subió a App Store Connect
  el 1 de enero de 2027, con CloudKit y avisos en Production. Xcode solo advirtió
  que desde abril de 2027 hará falta el SDK de iOS 27. Falta confirmar que Apple
  terminó de procesarla.
- Pendiente validar el reembolso en TestFlight con la compilación 9. La causa de que persistiera el
  desbloqueo no está confirmada.

### Entrada y pantalla de compra del administrador

El 1 de enero de 2027 el creador pidió estos cambios a partir de `IMG_0012.PNG`.
El build 1.0.0 (9) los incluye y se subió ese día a App Store Connect, con
CloudKit y avisos en Production. Xcode solo repitió la advertencia sobre el SDK
de iOS 27. Falta confirmar que Apple terminó de procesarlo.

- La compra aparece solo tras pulsar «Comenzar como administrador» y comprobar
  que no hay acceso. Una familia de administrador recordada y sin acceso abre
  Bienvenida, sin borrar la sesión recordada (`noAccess` en
  `AdministratorPurchaseGate`). También ocurre si la prueba vence en uso.
- Con acceso, «Comenzar como administrador» consulta iCloud una vez y abre el
  Inicio si la cuenta confirmada es dueña de exactamente una familia. Sin
  familia ofrece crearla; si iCloud falla, queda «Comprobar mi acceso».
- En «Recuperar acceso», la familia propia sin compra lleva a la pantalla de
  compra. Las familias invitadas entran gratis.
- El cuadro dice siempre «Prueba gratis de 60 días» y no repite el precio, que
  queda en el botón. Desde la compilación 10 dura 60 días también en Sandbox.
- «Restaurar compra» es el único botón de comprobación: llama a
  `AppStore.sync()`, refresca los derechos y recarga los productos aunque la
  sincronización falle. No llamar a `AppStore.sync()` automáticamente, porque
  puede pedir la contraseña. Apple exige conservar la restauración.
- Pendiente validar en TestFlight la compra, la restauración, la entrada con una
  familia real de iCloud y el acceso gratuito de un miembro con invitación.

### Diseño infantil de la compra y prueba de 60 días

El 1 de enero de 2027 el creador pidió un diseño infantil para la pantalla de
compra, retirar el enlace de StoreKit de Release y activar los 60 días. Están en
la compilación 1.0.0 (10), subida ese día a App Store Connect a las 12:36 p. m.,
con CloudKit y avisos en Production. Xcode solo repitió la advertencia 90725
sobre el SDK de iOS 27. Falta confirmar que Apple terminó de procesarla.

- `AdministratorPurchaseScreen.swift` usa `DreamEntryPage`: paisaje con el cofre
  y dos personajes, condiciones de la prueba, tres funciones del administrador y
  los botones. Una columna en iPhone y dos en iPad horizontal. No agrega activos.
- La prueba vencida tiene tarjeta rosada, recuerda que los datos siguen guardados
  y deja el desbloqueo como botón principal.
- El precio viene de StoreKit y aparece solo en «Desbloquear por …».
- `trialEnd(purchased:)` suma 60 días a `originalPurchaseDate` en cualquier
  entorno. Una prueba de una hora ya vencida en TestFlight vuelve a estar activa
  hasta cumplir 60 días desde su inicio.
- El control de acceso está en `AdministratorPurchaseGate.swift` y no cambió.
- La pantalla es única para todos, porque aparece antes de elegir el diseño. El
  modo sencillo no cambió.
- Capturas en `design/mockups/fase-1/infantil10-compra-admin-*`. En el iPad con
  iOS 18.5 los productos no cargaron; la captura «botones-ejemplo» usa botones
  fijos de una copia temporal, solo para revisar la distribución.
- Pendiente validar en TestFlight con la 10: los 60 días, la compra, la
  restauración, la entrada con una familia real, el acceso gratuito de un
  miembro y que no aparezca «Prueba de StoreKit».

### Distribución inicial y privacidad DSA

Por decisión del creador, la disponibilidad inicial excluye los 27 países de la
Unión Europea para proteger su dirección personal; se podrán añadir más adelante
tras revisar los datos públicos y los requisitos aplicables. App Store Connect
confirmó 148 países o regiones disponibles al publicar, entre ellos República
Dominicana y Estados Unidos, y los 27 países de la UE como no disponibles. La
incorporación automática de futuros territorios quedó desactivada. La app no
se publicó ni se envió a revisión con este cambio. El estado DSA seguía en
revisión; antes de ampliar a la UE, revisar dirección, teléfono y correo que
Apple mostrará y considerar un apartado postal verificable.

**Pendiente antes de habilitar los 27 países de la Unión Europea:** sustituir
la dirección personal que Apple publicaría por un apartado postal verificable,
aportar la documentación que Apple solicite y confirmar que la nueva dirección
quede verificada. Revisar también el teléfono y correo públicos antes de
ampliar la disponibilidad.
