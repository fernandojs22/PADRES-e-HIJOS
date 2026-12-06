# Módulo 3. Autorización y privacidad

La primera entrega define y prueba la política de acceso en Swift. El paquete
es independiente de la app y de CloudKit para que el futuro componente de
confianza pueda aplicar las mismas reglas. La política requiere identidad
autenticada y datos vigentes de la familia y la alcancía, obtenidos por ese
componente. Su ejecución en una app iOS manipulable no sería una garantía.

| Operación | Administrador autorizado | Miembro activo |
| --- | --- | --- |
| Crear alcancías, gestionar invitaciones y cerrar familia | Familia activa propia | Sin permiso |
| Consultar saldo e historial | Alcancías de su familia activa o archivada | Alcancía personal propia y compartidas autorizadas de la familia activa |
| Consultar y administrar metas | Alcancías de su familia activa | Alcancía personal propia de la familia activa |
| Registrar gastos | Alcancías de su familia activa | Alcancía personal propia de la familia activa |
| Registrar depósitos y correcciones compensatorias | Alcancías de su familia activa | Sin permiso |

La pertenencia activa es obligatoria antes de considerar el rol o el permiso
de una alcancía. Una invitación pendiente no crea pertenencia. Una identidad
revocada pierde acceso aunque siga en una lista de lectores anterior. Toda
consulta de alcancía verifica que pertenezca a la familia resuelta. La
corrección autoriza añadir un movimiento compensatorio. El historial carece
de operaciones de edición o eliminación de movimientos.

## Aplicación en un componente de confianza

Autenticar cada solicitud y resolver en el componente de confianza el
identificador de la cuenta, la familia, el rol vigente y la alcancía. El
cliente podrá solicitar un recurso por su identificador. Los atributos de
autorización deben obtenerse del almacenamiento de confianza. Para una
escritura, comprobar la autorización con la misma versión de los datos usada
al guardar. Si cambian la pertenencia o el estado de la familia durante una
operación, volver a comprobar antes de confirmar. Los reintentos usarán la
misma clave de idempotencia al implementar los movimientos.

### Buzón de gastos con CloudKit

Apple documenta que una zona compartida concede el permiso elegido a todos sus
registros. Un participante con escritura puede modificarlos o borrarlos. Los
permisos de una compartición no ofrecen una modalidad de solo añadir. La
alternativa que se probará usa comparticiones privadas separadas:

1. **Buzón individual.** El administrador comparte una zona de solicitudes con
   escritura para el miembro correspondiente. La zona contiene solo sus
   solicitudes. El cliente genera un identificador estable para cada gasto y
   muestra el cambio como pendiente. Aunque el miembro pueda modificar o
   borrar una solicitud, eso no modifica un movimiento confirmado.
2. **Registro confirmado.** La app del administrador usa la base privada de su
   cuenta. Al leer una solicitud del buzón, contrasta el autor y el último
   editor informados por CloudKit con la cuenta vinculada y resuelve la
   alcancía desde datos de confianza. La política Swift verifica la pertenencia
   vigente, la alcancía personal, el importe y la identidad del envío.
3. **Confirmación y consulta.** Mantener el registro canónico y la versión de
   autorización en una misma zona privada. Añadir el movimiento con un
   identificador único y una comprobación de versión en una escritura atómica
   de esa zona. Publicar copias de consulta en las zonas de solo lectura
   correspondientes a cada audiencia. El propietario de una alcancía personal
   accede a su copia. Los participantes de una compartida solo acceden a la
   copia de esa alcancía y no reciben escritura en su historial.

`CloudKitExpenseInbox` implementa la lectura de una solicitud desde la base
privada del administrador. Valida la zona, los metadatos de autor y los tipos
de los campos. `ExpenseIntake` implementa la decisión de autorización y el
reconocimiento de reintentos. Una clave repetida con los mismos datos
identifica el mismo movimiento. Cambiar la alcancía o el importe bajo la misma
clave produce un conflicto. Si se revocó al miembro o se cerró la familia, un
reintento no revela el resultado anterior.

La integración real debe guardar antes de presentar el gasto como confirmado.
Se probará por separado la entrega con el administrador desconectado o con su
app cerrada. El nivel básico seguirá sin depender de una cuenta de Supabase.

### Validación en iCloud

Usar una familia ficticia en el entorno de desarrollo y dos cuentas de iCloud.
La prueba del módulo 2 conserva sus permisos actuales.

1. En el iPhone administrador, abrir **Mi familia > Prueba de gastos**.
   Elegir a un integrante en **Miembros de esta familia**. Para una
   incorporación nueva, usar **Invitar a una persona > Incluir la prueba de
   gastos** y compartir el enlace familiar.
2. En el XS Max, unirse desde el enlace familiar o, con la familia ya
   aceptada, abrir **Familia invitada > Prueba de gastos**. Usar **Enviar
   gasto ficticio** y **Comprobar permiso del historial**. La
   primera operación debe llegar al buzón. La segunda debe recibir el
   rechazo de iCloud al intentar guardar un cambio en el marcador ficticio.
3. En el iPhone administrador, pulsar **Confirmar gasto ficticio** dos veces.
   La primera vez debe confirmar el gasto. La segunda debe encontrar el
   mismo registro. La prueba vincula ambas zonas al mismo invitado y
   comprueba el autor, el editor y el importe fijo del ejemplo.
4. Retirar el acceso al buzón y a la consulta. Verificar que no se acepten
   solicitudes pendientes del miembro revocado ni reaparezca el acceso. Probar
   también una cuenta no invitada y una alcancía de otra familia.

El prototipo Debug usa zonas y tipos aislados, un único gasto ficticio y un
identificador fijo para comprobar reintentos. Se ejecuta por separado del
paquete de autorización del dominio. El resultado entre cuentas se registra
más abajo. Queda por integrar el guardado canónico y la publicación de copias
en los módulos posteriores. Si el aislamiento no se confirma,
evaluar la alternativa autorizada de escritura directa con controles de
interfaz, limitada inicialmente a datos ficticios y con el alcance técnico
claramente documentado. La ficha de verificación debe distinguir ese control
visual de un permiso aplicado por CloudKit.

Las zonas de prueba se identifican por familia. La prueba admite un solo
participante por familia y conserva la asignación al reintentar. Si una de
las dos escrituras se interrumpe, puedes elegir al mismo miembro para
terminar la preparación. iCloud mantiene dos comparticiones. La app
confirma que ambas pertenecen a la familia y vuelve a comprobar la
pertenencia antes de aceptar, enviar o confirmar.

El 6 de diciembre de 2026 se instaló esta compilación en el iPhone 15 Pro Max
y en el XS Max. Desde el 15 Pro Max, iCloud abrió los paneles de las dos
comparticiones privadas. El buzón mostró permiso para editar y el historial
mostró permiso para ver. El simulador abrió la pantalla de prueba del miembro.
El envío de los enlaces y la verificación desde la cuenta invitada quedan
pendientes de confirmar.

Fuentes: [Comparticiones de CloudKit][cloudkit-sharing],
[metadatos de autor][cloudkit-author] y [escrituras atómicas][cloudkit-atomic].

[cloudkit-sharing]: https://developer.apple.com/documentation/cloudkit/shared-records
[cloudkit-author]: https://developer.apple.com/documentation/cloudkit/ckrecord/creatoruserrecordid
[cloudkit-atomic]: https://developer.apple.com/documentation/cloudkit/ckmodifyrecordsoperation/isatomic

## Cierre de familia y privacidad

En **Mi perfil > Administrar familia > Cerrar familia**, explicar que el
historial se archivará y que los miembros perderán acceso. Durante el cierre,
bloquear nuevas operaciones sensibles y reconciliar las que ya estén
pendientes. Antes de confirmar el cierre, comprobar que los accesos se hayan
retirado. Si el proceso se interrumpe, debe poder continuar sin reactivar
permisos ni duplicar operaciones. La política implementada cubre el estado
archivado final y el estado intermedio de cierre, durante el cual bloquea los
gastos y demás escrituras. El flujo Debug de pantalla y la revocación de
las comparticiones en CloudKit están implementados y comprobados entre
cuentas según el resultado registrado más abajo.

La nueva familia debe tener un identificador propio y comenzar con historial
e invitaciones vacíos. Definir el plazo de retención de archivos, la limpieza
de copias locales al revocar, el tratamiento de cambios sin sincronizar y el
borrado definitivo por separado. Minimizar datos de perfil y omitir datos
personales, importes e identificadores de CloudKit de los mensajes técnicos.

## Pruebas de la política

Desde la raíz del proyecto, ejecutar:

```sh
swift test --package-path security/authorization
```

Las pruebas cubren identidad ausente, rol insuficiente, alcancías de otra
familia, acceso personal, permiso de solo lectura, revocación y archivo.
La batería ampliada también verifica importes inválidos, discrepancias de
autoría, reintentos y solicitudes durante el cierre. El 6 de diciembre de
2026 pasaron 13 pruebas en la Mac y el código del paquete pasó la
comprobación de tipos con destino iOS 17. Estos resultados no verifican
permisos ni comparticiones en los servidores de iCloud.

### Verificación del selector de miembros

El 6 de diciembre de 2026 se instaló la compilación del selector en el
15 Pro Max y en el XS Max. En el 15 Pro Max apareció el miembro aceptado y
quedó excluida la invitación familiar pendiente. Al elegir al miembro,
iCloud preparó las dos comparticiones privadas. Un segundo intento con la
misma cuenta volvió a mostrar los enlaces. En la ronda posterior, el creador
confirmó que el buzón recibió el gasto ficticio y que CloudKit rechazó la
escritura de prueba en el historial de solo lectura.

### Incorporación con un solo enlace

En **Invitar a una persona**, el administrador puede marcar **Incluir la
prueba de gastos** antes de compartir el enlace familiar. El permiso de
escritura del buzón y la lectura del historial se preparan para esa cuenta.
Para un miembro ya incorporado, elegirlo en **Prueba de gastos** habilita
ambos accesos. Al unirse o abrir la prueba, la app comprueba la familia y
consulta los metadatos de ambas comparticiones. Envía la aceptación de
las que estén pendientes y vuelve a leer sus permisos.

Las URLs de prueba se guardan en el registro de identidad de la familia y
CloudKit verifica quién puede aceptar cada compartición. El flujo admite
un participante de prueba por familia. La invitación familiar habitual
sigue disponible para los demás miembros.

Al cerrar una familia, la app marca el cierre en curso, retira las dos
comparticiones de prueba y después archiva el registro y retira el acceso
familiar. Si se interrumpe, **Completar cierre** reanuda la operación. Se
conservan los registros de prueba. Las zonas de pruebas antiguas sin
identificador de familia quedan fuera de esta operación.

Con esta versión instalada en ambos iPhone, el 15 Pro Max volvió a
confirmar el gasto ya guardado en dos intentos. En ambos mostró que no
se agregó otro movimiento. También se comprobó que el administrador pudo
habilitar la prueba del miembro existente y que el formulario muestra
**Incluir la prueba de gastos**. La aceptación conjunta y la revocación
entre cuentas se registran más abajo.

El formulario solo pide el correo. Si CloudKit reconoce una cuenta pero
omite su identificador, la app puede preparar una invitación privada a
ese participante. Apple coteja la cuenta al abrir el enlace. Si se pidió
la prueba de gastos, la app asocia una huella del participante con esa
familia en la misma operación que guarda la compartición. No se usa un
enlace de un solo uso transferible ni se publica una compartición abierta.

La app del administrador termina la configuración al comprobar que ese
participante aceptó el enlace con permiso de solo lectura y Apple ya
devuelve su identificador. El miembro puede esperar en la misma pantalla
mientras se activan las dos comparticiones. El administrador y el miembro
deben tener acceso a iCloud. Si la app del administrador estaba cerrada,
la verificación vuelve a intentarse al abrirla. Solo se comparte un enlace
con el destinatario. La prueba admite una configuración pendiente de
gastos por familia.

El 15 Pro Max preparó el enlace por correo y mostró un único destinatario
pendiente en **Mi familia**. El creador abrió ese enlace y confirmó que el
XS Max entró a **Familia invitada**. En el 15 Pro Max, **Mi familia** mostró
cero pendientes, una aceptada y acceso confirmado por iCloud. El recorrido
de ingreso comprueba el buzón y el historial solicitados antes de abrir la
familia. Esta ronda no repitió la prueba de envío de un gasto, rechazo de
escritura en el historial ni revocación.

Para el destinatario de la prueba, un valor derivado de la identidad y la
familia distingue los permisos requeridos. La app verifica ambas
comparticiones con CloudKit antes de mostrar el espacio del miembro. Si la
comprobación se interrumpe, puede repetirse con el mismo enlace.

En la prueba temporal, el XS Max recuperó el identificador de la cuenta.
El iPhone 15 Pro Max lo usó para preparar un enlace de familia con el
buzón y el historial. El creador confirmó que el enlace funcionó. La
prueba temporal se retiró.

### Revocación confirmada entre cuentas

El 6 de diciembre de 2026, el creador confirmó que se cerró la familia de
prueba y comprobó en el XS Max que se retiraron los tres accesos de CloudKit
a la familia, al buzón de gastos y al historial. Con esta confirmación y
el ingreso con un solo enlace, quedan comprobadas las dos pruebas de cierre
acordadas para Debug. La reutilización del enlace anterior, el reenvío a
cuentas no invitadas y la recuperación tras una instalación limpia se
rastrean como comprobaciones separadas.

El módulo 3 queda concluido para el alcance Debug. Los avisos al
administrador por una aceptación y por un gasto del miembro quedan fuera
de este cierre. El evento de gasto se probará con datos locales en el
módulo 4. La entrega remota se integrará en el módulo 6.
