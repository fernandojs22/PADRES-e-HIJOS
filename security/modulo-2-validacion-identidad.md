# Módulo 2: validación de identidad y vinculación

Estado: creación y aceptación de una invitación privada confirmadas entre dos
cuentas en Debug. El creador informó que la ronda posterior de pruebas
funcionó. El arranque en Debug, la aceptación y la recuperación ya usan la
familia y el rol confirmados por CloudKit. La entrada y la recuperación
manual del administrador se verificaron en el iPhone 15 Pro Max. El 6 de
diciembre de 2026 el creador informó que probó la entrada actualizada
como miembro en el XS Max. Queda documentar la recuperación desde una
instalación limpia y los casos de aislamiento.
Xcode reconoce la membresía y el proyecto tiene configurados CloudKit y un
contenedor para pruebas. El 5 de diciembre de 2026 se comprobó que el contenedor
aparece en CloudKit Console en el entorno de desarrollo y que el perfil de firma
generado incluye ese contenedor. La compilación del simulador pasó y el archivo
de permisos es válido; la compilación para iPhone quedó detenida en la firma,
sin resultado confirmado. En una comprobación posterior, la compilación y la
verificación de firma para iPhone pasaron. Se instaló y ejecutó en el iPhone
una aplicación temporal independiente para consultar iCloud y un registro de
prueba inexistente sin escribir datos. En el primer intento, la cuenta iCloud
estaba disponible, pero el servidor rechazó el identificador de la app temporal
a pesar de que el contenedor figuraba asociado en Apple Developer. Al cerrar y
volver a abrir la misma app en el iPhone, CloudKit respondió que el registro no
existía, como se esperaba. Esto confirma el acceso de lectura al contenedor de
desarrollo desde la app temporal. La causa del primer rechazo sigue sin
confirmarse. La compilación Debug de Cofre de Sueños incorpora ahora el
recorrido de prueba. Se verificaron la compilación firmada, la instalación y el
arranque en un iPhone 15 Pro Max y un iPhone XS Max.

En el iPhone 15 Pro Max, la prueba inicial falló en la identificación de la
cuenta con `CKError.badContainer` (5). Al seleccionar explícitamente el
contenedor ya configurado en la firma, CloudKit confirmó la creación de la
familia ficticia y se abrió el panel de invitación privada de Apple. La misma
compilación inicial se instaló en el iPhone XS Max.

El segundo iPhone abrió el enlace y mostró la pantalla de aceptación. La
primera versión mostró un rechazo genérico que podía corresponder tanto a la
validación previa como a la lectura posterior. Ahora se distinguen esas etapas
y se verifica la compartición concreta en la base compartida antes de mostrar
el acceso. La recuperación consulta el registro de compartición de cada zona
de prueba. Se exige acceso privado, de solo lectura y aceptado por la cuenta
activa. El 5 de diciembre de 2026 se verificó en la captura del XS Max que
la actualización confirmó el acceso de lectura a la familia ficticia después
de abrir el enlace. El mensaje de éxito se muestra tras la lectura del
registro compartido. El creador informó que la ronda posterior funcionó
después de recibir el recorrido de recuperación y revocación. La confirmación
fue general. Queda por registrar si la prueba cubrió una instalación limpia,
una tercera cuenta no invitada y una familia de prueba independiente.

## Entrada por familia y rol

Al abrir la app en Debug, se consulta iCloud. Si se confirma una única
familia, se abre su espacio. Si hay varias, la recuperación permite escoger.
Al tocar «Entendido» después de aceptar una invitación, se abre la familia
concreta que se leyó en la base compartida. Al revalidar el acceso, un
resultado negativo oculta el rol y los controles hasta que CloudKit vuelva a
confirmarlos. Al cambiar de cuenta, se descarta el espacio seleccionado.

El administrador puede ver el número de invitaciones en cada estado que
CloudKit devuelve y gestionar a cada participante desde el panel de Apple.
La app solo muestra una invitación como retirada si recibe ese estado. Si
Apple deja de incluir al participante, este deja de aparecer en el recuento
activo. La compilación de distribución conserva la demostración durante las
pruebas del contenedor de desarrollo.

### Separación de accesos e invitaciones pendientes

La captura del XS Max mostró una familia propia y una invitada en el camino
«Tengo una invitación». Ese camino consultaba ambas bases para presentar todos
los accesos. Aceptar una invitación consulta el registro compartido, y la
creación de una familia propia se ejecuta al elegirla en el camino de
administrador. En Debug, cada entrada muestra las familias de su rol y
«Recuperar acceso» reúne ambas. Crear una familia propia exige una confirmación.

El administrador puede ver en «Mi familia» las invitaciones pendientes con el
nombre o contacto cuando CloudKit lo proporciona. Para cancelar una, la app
vuelve a leer la compartición privada y comprueba que corresponde a la misma
familia y que el participante sigue pendiente antes de guardar su retirada.
Si hay varias identidades que CloudKit no distingue en pantalla, se evita
cancelar una de ellas a ciegas. La lista se consulta al cargar y al tocar
«Volver a comprobar». No se guardan los nombres o contactos en archivos.

CloudKit puede devolver componentes de nombre vacíos para enlaces de un solo
uso mientras sigan pendientes. La app busca primero un nombre o contacto con
contenido. Muestra «Enlace sin usar» cuando CloudKit permite identificarlo
como tal. Si no recibe ninguna de esas señales, muestra «Invitación sin
destinatario identificado». En ambos casos, la descripción aclara que iCloud
todavía no informa la identidad. Consultar
[la documentación de enlaces de un solo uso][one-time-invitations].

[one-time-invitations]: https://developer.apple.com/documentation/cloudkit/ckshare/participant/onetimeurlparticipant()

El 6 de diciembre de 2026, la compilación Debug se instaló en el 15 Pro Max y
el XS Max. En el simulador se comprobó el aviso de creación. En el 15 Pro Max
se comprobó que iCloud recuperó la familia del administrador y mostró una
invitación aceptada y ninguna pendiente. Falta verificar el nuevo filtro con
la cuenta del XS Max y la cancelación de una invitación que siga pendiente.

En una comprobación posterior ese mismo día, iCloud devolvió un enlace de
un solo uso pendiente sin identidad. En el 15 Pro Max se verificaron la
etiqueta «Enlace sin usar» y el aviso específico de cancelación. El enlace
se conservó pendiente.

Un intento posterior de cancelar ese enlace con `removeParticipant`
devolvió `CKError.invalidArguments` (12). Los enlaces que se identifican como
«Enlace sin usar» se gestionan desde **Gestionar enlace en Apple > Eliminar
enlaces compartidos no usados**. Esa opción se aplica a los enlaces sin usar
de la compartición. Las invitaciones pendientes asociadas a un destinatario
conservan la acción de cancelación individual. Si la escritura falla, la app
vuelve a comprobar la familia y presenta el resultado de la cancelación.

### Invitación identificada y cierre de la familia de prueba

En Debug, **Invitar a una persona** pide el correo de Apple del destinatario.
La app consulta CloudKit y prepara una compartición privada de solo lectura
para esa cuenta. Solo después habilita **Compartir enlace**. El envío lo
confirma el administrador en el canal que elija. La fila pendiente usa el
nombre o contacto que devuelve iCloud. Los enlaces anteriores de un solo
uso conservan su estado original.

La persona que creó su familia de prueba puede abrir **Recuperar acceso >
Mi familia · Administrador > Administrar familia > Cerrar familia de
prueba**. Tras su confirmación, la app guarda la marca de archivo y retira
la compartición de esa familia en la misma zona privada. El registro
archivado queda fuera de las sesiones activas. Los accesos a familias
recibidas por invitación se mantienen. La prueba permite crear otra familia
propia con identificador y zona nuevos. El acceso al historial financiero
archivado se trabajará en el módulo 3.

El 5 de diciembre de 2026 se instaló la actualización Debug en el iPhone 15
Pro Max. El arranque abrió «Mi familia» directamente con el rol
«Administrador» y el estado «Acceso confirmado por iCloud». Volver a la
bienvenida y usar «Recuperar acceso» abrió la misma familia. La consulta de
invitaciones indicó que no había invitaciones activas. La prueba conservó
los datos de la instalación existente y los accesos de los participantes.

## Alcance de la prueba de vinculación

La base privada del propietario guarda una zona por familia de prueba, cada
una con un registro ficticio y un identificador de familia. CloudKit concede
al invitado acceso de
solo lectura a través de su base compartida. El flujo reconoce al administrador
por la zona propia y al miembro por la compartición privada aceptada. El sistema
de Apple gestiona los destinatarios y la revocación. La comprobación de acceso
consulta de nuevo ambas bases y no conserva permisos persistentes en el iPhone.

En esta prueba no se incluyen datos personales, saldos ni cambios que deban
guardarse sin conexión. La futura escritura de miembros corresponde a operaciones
de su propia alcancía. Antes de incorporar datos reales, sigue pendiente validar
la autorización para esas operaciones fuera de la interfaz, como establece
`security/AGENTS.md`.

## Objetivo y alcance

Vincular de manera explícita al administrador y a los miembros, sin asumir
que «En familia» proporciona a la app la lista de integrantes. Una identidad
verificada debe asociarse a una familia y a permisos concretos. El nombre y el
avatar son datos de presentación, no credenciales.

## Hallazgos de Apple

- Un participante con permiso de escritura puede modificar o eliminar los
  registros incluidos en la compartición. La escritura compartida directa no
  garantiza por sí sola el historial inmutable ni los permisos de la app.
  [Participantes de CKShare](https://developer.apple.com/documentation/cloudkit/ckshare/participant)
- Una compartición privada requiere participantes autorizados y una cuenta
  iCloud activa. La aceptación y revocación deben probarse con cuentas distintas.
- Para configurar CloudKit, Apple indica que se verifique una membresía activa
  del Apple Developer Program. La instalación local con Xcode, por sí sola, no
  demuestra que el equipo disponga de esa capacidad.
  [Activar CloudKit](https://developer.apple.com/documentation/cloudkit/enabling-cloudkit-in-your-app)

## Prueba técnica pendiente

Usar un contenedor y datos de prueba aislados, sin nombres, fotos ni datos
familiares reales. Registrar versión, fecha y resultado sin almacenar
identificadores de cuentas. Probar con al menos dos cuentas iCloud distintas;
agregar una cuenta infantil solo después de validar sus requisitos y la
participación de su responsable.

1. Recuperar el acceso en el XS Max con la misma cuenta después de cerrar y
   reabrir la app. Comprobar que el perfil indique «Miembro» y «Solo lectura».
   Repetir con una instalación limpia de prueba.
2. Comprobar que el panel de Apple muestre la aceptación. Mientras la
   invitación esté vigente, probar un enlace reenviado desde una tercera
   cuenta no invitada. Confirmar que no pueda leer el registro y repetir
   con una segunda familia de prueba para validar el aislamiento.
3. Retirar solo al participante de prueba en el iPhone del administrador.
   Volver a comprobar el acceso del XS Max y verificar que la familia
   desaparezca y que el enlace anterior no la recupere.
4. Con permiso de lectura, intentar crear, editar y borrar registros; registrar
   los resultados. Confirmar que la interfaz no se usa como control de seguridad.
5. Con permiso de escritura, intentar modificar o borrar registros ajenos y
   contrastar los resultados con la documentación de Apple. No usar datos reales.
6. Comprobar acceso tras revocación y cambio de cuenta; documentar el impacto
   de copias previamente descargadas y las limitaciones de recuperación.
7. Evaluar un mecanismo gratuito de confianza que valide gastos del miembro sin
   dar escritura libre al historial. Definir también disponibilidad, coste,
   protección de datos y operación sin conexión antes de elegirlo.

## Criterios de salida

Las pruebas deben mostrar aislamiento entre familias, vinculación y revocación
efectivas, y una forma verificable de autorizar cada operación sin permitir
alterar el historial. Si alguna garantía falla, conservar el resultado y no
presentar el módulo como terminado. Los permisos de cuentas infantiles y el
flujo de instalación desde una invitación necesitan validación independiente.

### Error al preparar una invitación por correo

El 6 de diciembre de 2026, el iPhone 15 Pro Max mostró
`CKError.invalidArguments` (12) al guardar una invitación por correo. La etapa
de búsqueda de la cuenta había terminado. El código de CloudKit no identifica
qué argumento fue rechazado.

Al actualizar una compartición existente, la app ahora guarda solo el
`CKShare` privado. Conserva el guardado conjunto al crear una compartición
para comprobar que el registro de familia sigue vigente. Si iCloud rechaza
la escritura con el código 12, la app vuelve a comprobar el acceso y ofrece
**Agregar participante en Apple** si la familia aún tiene una compartición
privada vigente. El panel conserva el permiso de solo lectura. La app no
genera un enlace sin destinatario ni envía un mensaje automáticamente.

En el reintento con esa compilación, CloudKit volvió a rechazar la escritura
directa. Se verificó en el 15 Pro Max que el aviso ofreció **Agregar
participante en Apple** y que este botón abrió el panel privado con el miembro
ya aceptado y la opción **Agregar participante**. La prueba quedó antes de
elegir destinatario o enviar otra invitación.

### Capacidad de firma para comparticiones con enlaces de un solo uso

La compilación de diagnóstico reprodujo el código 12 en el 15 Pro Max y
mostró que CloudKit exigía la capacidad para enlaces de un solo uso. La
familia de prueba ya tenía un miembro incorporado con un enlace de ese tipo.
El perfil anterior carecía de la capacidad. Se añadió
`InProcessOneTimeLinks` a la firma Debug y Xcode obtuvo un perfil actualizado
que la autoriza. La invitación por correo sigue vinculada al participante y
usa el enlace privado habitual de la compartición. El formulario vuelve a
usar la preparación directa y conserva un mensaje de error si iCloud
rechaza la operación. No conserva datos de contacto ni detalles del servidor
en los registros de diagnóstico.

La app firmada e instalada en el iPhone 15 Pro Max se probó con el mismo
correo que había producido el error. El formulario mostró «Invitación
preparada» y habilitó **Compartir enlace**. La validación concluyó con el
enlace listo para compartir desde la app, antes de probar su aceptación.

### Regreso tras compartir y apertura de la última familia

Debug conserva en el dispositivo la última selección de familia y rol para
orientar la navegación. Al abrir la app, CloudKit vuelve a validar el
acceso antes de usar esa preferencia. Con una sola familia confirmada se
abre directamente. Con varias válidas y sin coincidencia previa se muestran
sus roles para elegir. Una notificación de cambio de cuenta limpia la
preferencia y reinicia la comprobación.

El formulario vuelve a **Mi familia** cuando el canal de envío informa que
completó la actividad. Cancelar, copiar el enlace o recibir un error permite
continuar en el formulario. Puede probarse sin abrir datos reales. La
finalización del canal no acredita la entrega ni la aceptación del enlace.

La compilación del 6 de diciembre de 2026 se instaló en el 15 Pro Max y el
XS Max. El 15 Pro Max abrió **Mi familia** desde el arranque y la app
registró su elección de administrador. En el XS Max el arranque verificó
el acceso y guardó la selección de miembro. Falta observar el regreso
después de un envío completo y comprobar el selector con varias familias.

### Crear otra familia después de cerrar la anterior

La primera familia conserva la zona de las versiones anteriores. Para
encontrar una familia sucesora, la app deriva su zona del identificador de
la familia archivada. Dos dispositivos que reintenten crear la sucesora
usan la misma zona y el mismo identificador de registro. Un conflicto al
crear se resuelve leyendo el registro confirmado.
La validación de invitaciones sigue identificando la compartición de cada
zona y comprobando rol privado, acceso de solo lectura y familia activa.
Crear otra familia no modifica los registros archivados ni los accesos
que la cuenta tenga como invitada.

Ruta de prueba en una cuenta con familia archivada: abrir **Bienvenida >
Comenzar como administrador > Crear otra familia de prueba** y confirmar.
Comprobar que la nueva familia se abre como administrador con invitaciones
vacías. Volver a **Tengo una invitación** y comprobar que la familia
recibida sigue accesible. No cerrar ni eliminar una familia real para probar.

El 6 de diciembre de 2026, la compilación se instaló en ambos iPhone. En el
15 Pro Max se abrió la familia existente y se mantuvieron su participante
aceptado y su invitación pendiente. En el XS Max, después de la prueba de
creación, la app registró el rol Administrador tras confirmar la familia
propia en iCloud. La revocación y la aceptación de nuevas invitaciones
quedan para las pruebas correspondientes.
