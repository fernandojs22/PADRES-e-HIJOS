# Módulo 2: validación de identidad y vinculación

Estado: creación y aceptación de una invitación privada confirmadas entre dos
cuentas en Debug. El creador informó que la ronda posterior de pruebas
funcionó. Quedan por documentar el alcance de los casos de recuperación y
acceso no autorizado y por integrar el ingreso por rol en el recorrido habitual
de la app. La demostración de movimientos sigue separada.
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

## Alcance de la prueba de vinculación

La base privada del propietario guarda una zona de prueba con un único registro
ficticio y un identificador de familia. CloudKit concede al invitado acceso de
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
