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
   Elegir a un integrante en **Miembros de esta familia**. La app vuelve a
   verificar su participación aceptada y prepara el buzón y el historial
   para su cuenta de iCloud. Compartir los dos enlaces que aparecen bajo su
   nombre. Una invitación familiar pendiente no permite preparar la prueba.
2. En el XS Max, abrir ambos enlaces y aceptar. En **Prueba de gastos**,
   usar **Enviar gasto ficticio** y **Comprobar permiso del historial**. La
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
paquete de autorización del dominio. Queda por ejecutar la prueba entre
cuentas y conectar el guardado canónico, la
publicación de copias y el flujo de cierre. Si el aislamiento no se confirma,
evaluar la alternativa autorizada de escritura directa con controles de
interfaz, limitada inicialmente a datos ficticios y con el alcance técnico
claramente documentado. La ficha de verificación debe distinguir ese control
visual de un permiso aplicado por CloudKit.

En el flujo con selector, las zonas se identifican por familia. La prueba
admite un solo participante por familia y conserva la asignación al
reintentar. Si una de las dos escrituras se interrumpe, puedes elegir al
mismo miembro para terminar la preparación. iCloud requiere aceptar los dos
enlaces. La app confirma que ambos pertenecen a la misma familia y vuelve
a comprobar la pertenencia antes de aceptar, enviar o confirmar. Retirar
las comparticiones de prueba al cerrar la familia sigue pendiente. Los
enlaces de los paneles anteriores corresponden al recorrido previo.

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
gastos y demás escrituras. El flujo de pantalla y la revocación de las
comparticiones en CloudKit quedan por implementar.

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
misma cuenta volvió a mostrar los enlaces. Quedan por comprobar la
aceptación, el gasto ficticio y la revocación entre dispositivos.
