# Alcancía familiar

Primera prueba de la Fase 1: navegación y vistas iniciales para administrador y
miembro. Los datos y roles son demostrativos; todavía no hay autenticación,
movimientos ni sincronización. No introducir información personal real.

## Requisitos

- Un Mac con Xcode y los componentes de iOS instalados. Esta primera prueba
  se compiló con Xcode 26.5 para el simulador.
- Un simulador de iPhone o un iPhone con iOS 17 o posterior.
- Para instalar en un iPhone: una cuenta de Apple en Xcode y un cable para la
  conexión inicial. El proyecto tiene habilitada la capacidad CloudKit para
  pruebas, por lo que su firma requiere un equipo con la capacidad iCloud.
  Las pantallas siguen siendo demostrativas y no se necesita Supabase.

Si Xcode indica que falta una plataforma, instálala desde **Xcode > Settings >
Components**. Si solicita completar su configuración inicial, ejecuta en
Terminal `sudo xcodebuild -runFirstLaunch` y sigue las indicaciones.

## Ejecutar en el simulador

1. Abre `Alcancia.xcodeproj` en Xcode.
2. Selecciona el esquema **Alcancia** y, en el selector de dispositivos de la
   barra superior, elige un simulador de iPhone disponible.
3. Pulsa **Run** (▶) o `Command + R`. El primer arranque del simulador puede
   tardar mientras prepara iOS.
4. Si la ventana no aparece al frente, selecciona **Simulator** en el Dock o
   usa `Command + Tab`.

## Ejecutar en un iPhone

1. Conecta y desbloquea el iPhone. Si pregunta si confías en el Mac, pulsa
   **Confiar** e introduce el código del dispositivo.
2. Abre `Alcancia.xcodeproj` en Xcode. En **Xcode > Settings > Accounts**,
   agrega tu cuenta de Apple si todavía no aparece.
3. Selecciona el proyecto **Alcancia** y el target **Alcancia**. En **Signing &
   Capabilities**, activa **Automatically manage signing** y selecciona tu
   cuenta en **Team**. Si el identificador `com.example.alcancia` está ocupado,
   cámbialo por uno único, por ejemplo `com.tunombre.alcancia`.
4. Si se solicita, activa en el iPhone **Configuración > Privacidad y seguridad
   > Modo de desarrollador**, reinicia y confirma. Si la opción no aparece,
   conecta primero el iPhone a Xcode. Consulta las [instrucciones de Apple](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device).
5. Selecciona el iPhone en la barra superior de Xcode y pulsa **Run** (▶).
6. Si el iPhone muestra **Desarrollador no confiable**, entra en **Configuración
   > General > VPN y administración de dispositivos**, selecciona la cuenta de
   desarrollador que reconoces y sigue las opciones de confianza. Puede pedirte
   reiniciar; mantén conexión a internet para verificar el certificado.

### Preparar el iPhone de un hijo para la prueba entre cuentas

1. En el iPhone del hijo, confirma en **Configuración > General > Información**
   que tiene iOS 17 o posterior. Mantén su propia cuenta de Apple iniciada en
   **Configuración > [su nombre] > iCloud** y comprueba que tenga internet.
   Para probar una invitación, su cuenta debe ser distinta a la tuya. En el Mac,
   Xcode sigue usando tu equipo de desarrollo para firmar la app.
2. Conecta el iPhone desbloqueado al Mac con un cable de datos. Si aparece
   **¿Confiar en esta computadora?**, pulsa **Confiar** e introduce el código
   del iPhone en el dispositivo. Si el Mac pide permitir el accesorio, acéptalo
   para este iPhone. Espera a que Xcode lo muestre como destino.
3. En el iPhone, activa **Configuración > Privacidad y seguridad > Modo de
   desarrollador**. Si la opción todavía no aparece, inicia el emparejamiento
   desde Xcode. Reinicia cuando iOS lo solicite. Al encender, desbloquea el
   teléfono, confirma **Activar** e introduce su código en el dispositivo.
   Consulta la [guía de modo de desarrollador de Apple][developer-mode].
4. En Xcode, abre `Alcancia.xcodeproj`, selecciona el esquema **Alcancia** y
   el iPhone del hijo como destino. En **Signing & Capabilities**, conserva el
   equipo de Apple Developer Program y la firma automática. Si aparece
   **Register Device**, púlsalo para incluir este teléfono en el perfil de
   desarrollo. Espera a que Xcode termine de prepararlo y pulsa **Run**.
   Consulta la [guía de registro de dispositivos de Apple][register-device].
5. Comprueba que **Cofre de Sueños** se abre desde su icono. Si iOS muestra
   **Desarrollador no confiable**, sigue el paso de confianza de la sección
   anterior para el desarrollador que reconoces. Si aparece una restricción
   familiar, revisa el aviso con el adulto que administra el dispositivo.
6. Instala la misma compilación **Debug** en ambos iPhone. Conserva la cuenta
   de Apple propia de cada persona. Sigue el recorrido de invitación de prueba
   descrito más abajo.

[developer-mode]: https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device
[register-device]: https://developer.apple.com/documentation/xcode/distributing-apps-to-your-development-devices

## Configurar CloudKit para pruebas

1. Confirma que la membresía de **Apple Developer Program** esté activa e
   inicia sesión en **Xcode > Settings > Apple Accounts** con esa cuenta. Si
   figura **Enrollment Pending**, espera la confirmación de Apple. Si la
   membresía está activa y Xcode sigue mostrando solo **Personal Team**, vuelve
   a abrir Xcode y verifica qué equipo aparece en la cuenta.
2. En el target **Alcancia**, abre **Signing & Capabilities**. Activa
   **Automatically manage signing** y selecciona el equipo inscrito. Usa un
   **Bundle Identifier** registrado en ese equipo.
3. Si falta la capacidad, agrega **+ Capability > iCloud** y marca
   **CloudKit**. En **Containers**, marca el contenedor de pruebas existente o
   crea uno con **+** y un identificador único que comience por `iCloud.`.
   Confirma que quede seleccionado. Xcode guarda los permisos en
   `Alcancia/Alcancia.entitlements` y agrega **Push Notifications** al habilitar
   CloudKit. Consulta la [guía de configuración de Apple][icloud-xcode].
4. En **Apple Developer > Certificates, Identifiers & Profiles > Identifiers**,
   abre el App ID del **Bundle Identifier** que vas a ejecutar. Comprueba que
   **iCloud > Include CloudKit support** esté activo y que, al pulsar **Edit**,
   figure seleccionado el mismo contenedor. Si cambias el identificador o el
   equipo, verifica la asociación para esa combinación y deja que Xcode
   actualice el perfil de firma. Consulta la [guía de App IDs de Apple][app-id].
5. Desde **Signing & Capabilities**, abre **CloudKit Console**. Inicia sesión
   con la cuenta de desarrollo y entra en **CloudKit Database**. Selecciona el
   contenedor y comprueba que estás en **Development**. Usa datos ficticios
   para cualquier prueba de ese entorno.
6. En el iPhone, comprueba que haya conexión a internet y una cuenta con iCloud
   activo. Conecta el iPhone al Mac y sigue [Ejecutar en un iPhone](#ejecutar-en-un-iphone).
   Espera a que Xcode termine de preparar el dispositivo. Pulsa **Run** y
   confirma que la app se instala y abre. La firma y la presencia del contenedor
   en la consola se comprueban por separado de la lectura desde el dispositivo.

### Repetir la consulta de solo lectura

Si la app temporal **Prueba CloudKit** sigue instalada en el iPhone, ciérrala
desde el selector de apps y vuelve a abrirla. Si necesitas recrearla, sigue estos
pasos:

1. Haz una copia local de `Alcancia/` y `Alcancia.xcodeproj/` en la misma
   carpeta temporal. Abre la copia en Xcode y selecciona el mismo equipo de
   desarrollo, el contenedor de pruebas y un **Bundle Identifier** exclusivo
   para la prueba, para que se instale junto a Cofre de Sueños. Si ya registraste
   uno para esta prueba, reutilízalo. Comprueba su asociación con el contenedor
   en Apple Developer, aunque la app principal ya esté asociada.
2. Solo en la copia, sustituye `Alcancia/AlcanciaApp.swift` por este ejemplo y
   pega el identificador exacto del contenedor que seleccionaste:

   ```swift
   import CloudKit
   import Foundation
   import SwiftUI

   @main
   struct AlcanciaApp: App {
     @State private var status = "Comprobando conexión…"

     var body: some Scene {
       WindowGroup {
         VStack(spacing: 20) {
           Text("Prueba CloudKit").font(.title)
           Text(status).multilineTextAlignment(.center)
         }
         .padding()
         .task { await checkConnection() }
       }
     }

     private func checkConnection() async {
       let container = CKContainer(identifier: "iCloud.tu.contenedor.pruebas")
       do {
         guard try await container.accountStatus() == .available else {
           status = "iCloud no está disponible en este dispositivo."
           return
         }
         let recordID = CKRecord.ID(recordName: "prueba-ausente-\(UUID())")
         _ = try await container.privateCloudDatabase.record(for: recordID)
         status = "Conexión al contenedor confirmada. Se recibió un registro."
       } catch let error as CKError where error.code == .unknownItem {
         status = "Conexión confirmada. El registro de prueba no existe."
       } catch {
         let failure = error as NSError
         status = "Acceso sin confirmar. \(failure.domain), código \(failure.code)."
       }
     }
   }
   ```

3. Selecciona tu iPhone y pulsa **Run**. La prueba consulta la base privada
   con un identificador de registro generado para la consulta. El resultado
   esperado es `unknownItem` (`CKErrorDomain`, código `11`). Eso confirma que
   CloudKit atendió la lectura. La prueba no crea registros ni usa datos
   familiares.

Si aparece `permissionFailure` (código `10`) con el mensaje *Invalid bundle ID
for container*, revisa el contenedor seleccionado en Xcode y su asociación con
el **App ID de la prueba** en el portal de Apple. Si ambos coinciden, Apple
indica que la asociación puede tardar en reflejarse en sus servidores. Repite
la consulta cerrando y abriendo la app temporal después de un intervalo. En la
prueba del módulo 2, el reintento devolvió el resultado esperado. Consulta la
[nota técnica de Apple][cloudkit-diagnostico].

La lectura de diagnóstico se verificó en un iPhone 15 Pro Max usando la app
temporal. Consulta el [plan de validación del módulo 2][identity-validation].

Si **Crear familia de prueba** muestra **Identificar cuenta (CloudKit 5)**,
revisa que el identificador del contenedor en `Alcancia/FamilySharingStore.swift`
coincida con `Alcancia/Alcancia.entitlements` y con el contenedor asignado al
App ID de Cofre de Sueños. El código 5 indica un contenedor desconocido o sin
autorización. Si cambias la asociación, actualiza el perfil de firma y vuelve
a ejecutar en el iPhone. Consulta [el error de CloudKit][cloudkit-bad-container].

Si iCloud rechaza la preparación de una invitación en una familia que ya usó
un enlace de un solo uso, comprueba que la firma **Debug** incluya
`com.apple.developer.icloud-extended-share-access` con
`InProcessOneTimeLinks`. La capacidad está declarada en
`Alcancia/Alcancia.entitlements`. Con la cuenta del equipo en Xcode y la
firma automática, recompila para iPhone. En Terminal puedes usar
`xcodebuild` con `-allowProvisioningUpdates` para renovar el perfil. Verifica
la capacidad en el perfil y en la firma de la app instalada. Consulta
[el permiso de enlaces de un solo uso][cloudkit-one-time-entitlement].

[cloudkit-one-time-entitlement]: https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.icloud-extended-share-access

### Probar una invitación privada entre dos iPhone

1. Abre **Debug**. Si ya elegiste una familia y iCloud confirma que tu acceso
   sigue vigente, se abre el **Inicio** del rol. Si aún no hay una selección,
   usa **Recuperar acceso > Comprobar mi acceso** para elegir una familia
   existente, o **Comenzar como administrador > Crear familia de prueba**
   para crear una.
   Toca el avatar superior derecho y abre **Mi perfil > Administrar familia**.
   En **Mi familia**, pulsa **Invitar a una persona**.
2. Introduce el correo de Apple de la segunda cuenta y pulsa **Preparar
   invitación**. Para probar los permisos del módulo 3, deja marcada
   **Incluir la prueba de gastos**. Pulsa **Compartir enlace** y elige
   Mensajes o Mail. Comparte un único enlace de la familia de prueba.
3. En el segundo iPhone, abre el enlace con la cuenta invitada y pulsa
   **Unirme a la familia**. Si los permisos están pendientes, mantén
   Cofre de Sueños abierto en ambos iPhone con acceso a iCloud. Comprueba
   que se abra el **Inicio** del miembro. En **Mi perfil > Administrar
   familia > Familia invitada** aparecen su rol y el permiso de lectura.
4. Cierra y vuelve a abrir la app del segundo iPhone. Si iCloud confirma el
   acceso guardado, se abre la última familia elegida. Para cambiar, toca
   **Mi perfil > Cerrar sesión**, confirma y vuelve a **Recuperar acceso >
   Comprobar mi acceso**. Si hay más de una familia, escoge una del listado.
   El identificador visible ayuda a distinguir familias que tengan el mismo
   nombre o cuando CloudKit no proporciona el nombre del administrador.
   Repite con una instalación limpia de prueba en el dispositivo de pruebas.
5. En el primer iPhone, abre **Mi perfil > Administrar familia > Ver o retirar
   invitaciones** y comprueba si
   el participante figura como aceptado. Con una tercera cuenta no invitada,
   comprueba que el enlace reenviado no permita consultar la familia vigente.
6. Retira solo al participante de prueba y pulsa **Volver a comprobar** en
   **Familia invitada** en el segundo iPhone. El espacio debe indicar
   **Acceso sin confirmar** y
   ocultar el rol y el permiso. Al regresar a la bienvenida y recuperar el
   acceso, la familia retirada no debe aparecer. El enlace anterior no debe
   restaurar el acceso.
7. Registra los resultados y los casos pendientes en el
   [plan de validación del módulo 2][identity-validation].

Si la app solicita permiso de solo lectura, abre **Ver o retirar
invitaciones** en el iPhone del administrador y revisa el permiso del
participante en el panel de Apple. Si iCloud aún no confirma el acceso, vuelve
a tocar **Unirme a la familia** desde el enlace original. Tras una aceptación
confirmada, usa **Recuperar acceso** para volver a consultar la familia.

El flujo **Debug** usa un registro ficticio y mantiene la demostración
disponible desde **Ver demostración**. El estado «Esperando a iCloud» indica una
operación activa. La aplicación descarta la vista de acceso al detectar un
cambio de cuenta y exige volver a consultar antes de presentar el acceso como
confirmado. Los gastos, las metas y los depósitos conservan sus flujos de ejemplo.
Los estados de invitación de **Mi familia** se muestran como cantidades
confirmadas por CloudKit. El panel de Apple gestiona a cada participante.

### Fallos y decisiones durante las pruebas de CloudKit

- **Firma y contenedor.** `CKError.badContainer` (5) apareció al identificar
  la cuenta cuando la app tenía un contenedor ausente o sin autorización.
  Verifica que coincidan el App ID, el contenedor, los entitlements y el
  perfil de firma. La consulta de solo lectura devuelve `unknownItem` (11)
  cuando CloudKit atiende la petición y el registro ficticio no existe.
- **Invitación pendiente sin nombre.** CloudKit puede omitir el nombre o
  los datos de contacto. Si los devuelve, la app los muestra. Un enlace de
  un solo uso que CloudKit identifica como pendiente se muestra como
  **Enlace sin usar**. Si `removeParticipant` devuelve `invalidArguments`
  (12) para ese enlace anterior, usa **Gestionar enlace en Apple > Eliminar
  enlaces compartidos no usados**. El panel puede retirar varios enlaces
  sin usar de esa compartición. Las invitaciones privadas ordinarias se
  pueden cancelar individualmente.
- **Código 12 al preparar una invitación.** En una familia que ya usó un
  enlace de un solo uso, CloudKit rechazó el guardado porque la firma Debug
  carecía de `InProcessOneTimeLinks`. Se añadió la capacidad y se renovó el
  perfil. La invitación actual por correo usa el enlace privado normal de
  `CKShare`. El código 12 por sí solo no identifica el argumento que falló.
- **Correo reconocido con `userRecordID` ausente.** CloudKit devolvió una
  cuenta de iCloud sin identificador. Una consulta adicional a miembros de
  la familia tampoco encontró una coincidencia verificable por ese correo.
  Un diagnóstico leyó el identificador desde el XS Max y pudo preparar el
  enlace. Se retiraron el selector por código y la compilación temporal que
  dejaba el iPhone administrador en **La prueba de invitación terminó**. La
  app normal vuelve a **Mi familia** al terminar de compartir. Cancelar o
  copiar el enlace deja el formulario abierto. El envío no equivale a la
  aceptación.
- **Familias múltiples y reingreso.** Un dispositivo puede mostrar dos
  familias si la cuenta administra una y participa en otra. La app valida
  la última selección con iCloud antes de abrirla y ofrece elegir si hay
  varias sin una selección vigente. Una familia cerrada no bloquea una
  nueva. La sucesora tiene un identificador y una zona nuevos, y conserva
  por separado las invitaciones vigentes a otras familias.

Los antecedentes de firma, cancelación y recuperación están en el
[plan de validación del módulo 2][identity-validation].

### Autorización, gastos y revocación del módulo 3

El formulario pide el correo de la Cuenta de Apple. Si CloudKit reconoce la
cuenta y omite `userRecordID`, la app guarda la invitación privada y, cuando
se pidió la prueba de gastos, guarda `deferredExpenseParticipant` en la misma
operación. Es una huella del participante y de la familia. Apple verifica
la cuenta al abrir el enlace. Cuando la app del administrador encuentra al
participante aceptado, con permiso de lectura e identificador disponible,
prepara el buzón con escritura y el historial con solo lectura. La app del
miembro confirma ambos accesos antes de abrir su familia. Todo ocurre dentro
del mismo recorrido y el miembro recibe un único enlace. Si hay una demora,
vuelve a abrir la app del administrador y usa el enlace original en el XS Max.
Consulta la [verificación de comparticiones de CloudKit][cloudkit-sharing].

La prueba usa tres comparticiones privadas separadas. La de familia vincula
el rol, el buzón recibe solicitudes ficticias y el historial permite la
consulta. El administrador valida la solicitud y confirma el movimiento con
una clave estable. Repetir la confirmación no agrega otro movimiento. Las
pruebas confirmaron la recepción del gasto ficticio y el rechazo de iCloud
al intento de escribir en el historial.

Para repetir la revocación, abre **Inicio > avatar > Mi perfil > Administrar
familia > Cerrar familia de prueba**. La app marca el cierre en
curso, retira las comparticiones del buzón y del historial, archiva la familia
y retira su compartición. Si se interrumpe, usa **Completar cierre**. En el
segundo iPhone, vuelve a comprobar el acceso a los tres recursos y prueba el
enlace anterior. La familia archivada no debe recuperarse con ese enlace.

En los dos iPhone se verificó el ingreso con un enlace, con **1 aceptada** y
**0 pendientes** en el 15 Pro Max. El creador confirmó después el cierre de
la familia de prueba y la pérdida de los tres accesos en el XS Max. La
reapertura del enlace anterior y el reenvío a una cuenta no invitada siguen
como casos separados de validación. El alcance verificado corresponde a
datos ficticios en Debug. Consulta el [registro del módulo 3][module-3].

El módulo 3 queda concluido para el alcance Debug. El módulo 4 puede
desarrollarse con el simulador y datos ficticios para verificar depósitos,
gastos, saldo derivado, historial, correcciones y reintentos. Volver a usar
dos iPhone con cuentas distintas para validar la sincronización por
CloudKit y la entrega de avisos entre dispositivos.

### Prueba local de movimientos y avisos

En Debug, usa **Recuperar acceso > Comprobar mi acceso** y entra a una
familia confirmada por iCloud. Desde su **Inicio**, usa los botones aprobados
**Poner dinero**, **Anotar un gasto** y los historiales del rol. Los saldos
y los movimientos recientes se leen de una base SQLite de prueba local,
separada por cuenta de iCloud y familia. Cerrar sesión conserva esa base.
En **Vacaciones**, el miembro solo puede consultar.

**Ver demostración** presenta pantallas y datos de ejemplo. Las operaciones
persistentes y los avisos del sistema se prueban entrando a una familia
confirmada y usando el **Inicio** del rol.

El saldo se deriva del libro mayor. Los débitos y las correcciones se
rechazan si dejarían saldo negativo. El administrador corrige mediante
un nuevo movimiento inverso. La app conserva el historial original y
evita guardar dos veces la misma solicitud.

Para repetir las comprobaciones de persistencia, saldo y avisos en la Mac,
ejecuta desde la raíz del proyecto:

```sh
swiftc -D DEBUG Alcancia/LocalMovementLedger.swift Alcancia/LocalSavingsGoals.swift \
  Alcancia/SavingsGoal.swift Alcancia/MemberAcceptanceNotices.swift \
  Pruebas/LocalMovementLedgerChecks.swift -o /tmp/cofre-movements-check \
  && /tmp/cofre-movements-check
```

### PIN para cerrar la sesión de un miembro

1. Actualiza ambas instalaciones Debug. En el iPhone del administrador,
   abre **Mi perfil > Administrar familia > Miembros y códigos**.
2. Elige al miembro confirmado. Escribe dos veces un PIN de cuatro dígitos
   y toca **Activar PIN**. En la misma ficha puedes cambiarlo o desactivarlo.
3. En el iPhone del miembro, abre **Mi perfil > Cerrar sesión**. Comprueba
   que un PIN incorrecto conserva la sesión y que el correcto abre la
   bienvenida. Repite desde **Administrar familia > Volver a la bienvenida**.
4. Comprueba la pausa local de un minuto después de cinco errores, la salida
   tras desactivar el PIN y la recuperación al reinstalar con la misma
   cuenta de iCloud. Una consulta fallida conserva la sesión.

El creador aclaró que la primera implementación funcionó al activar el PIN
desde el administrador. El intento inicial sin aviso se hizo antes de
configurarlo. Se restauró el diseño de esa compilación. CloudKit guarda un
registro `MemberExitPIN` por cuenta de miembro y familia. La app consulta
ese registro al abrir la solicitud y al confirmar el código.

Si configuraste el PIN en una compilación posterior de prueba, entra de
nuevo en **Miembros y códigos** y guarda el código para escribirlo en el
formato restaurado. Confirma que la ficha muestre **Protección: Activada**
antes de probar la salida en el XS Max.

La configuración contiene una sal aleatoria y un verificador
PBKDF2-HMAC-SHA256. La zona permite a los participantes de solo lectura
acceder a sus registros compartidos. Un PIN de cuatro dígitos tiene solo
10 000 combinaciones, por lo que esta medida protege el flujo de la app
y los permisos siguen dependiendo de CloudKit.
La publicación requerirá validar el diseño y el esquema en producción.
Consulta [las zonas compartidas de CloudKit][cloudkit-sharing].

Para comprobar localmente la validación del PIN y la pausa entre intentos:

```sh
swiftc -D DEBUG Alcancia/MemberExitPIN.swift Pruebas/MemberExitPINChecks.swift \
  -o /tmp/cofre-pin-check && /tmp/cofre-pin-check
```

### Resultado de aceptación del módulo 4

El creador confirmó que las pruebas en el simulador pasaron usando las
pantallas aprobadas: depósito y gasto, rechazo por saldo insuficiente,
consulta de la alcancía compartida, corrección, persistencia y filtros.
Con esto se cierra el alcance local de movimientos y saldo en Debug.

En los dos iPhone, el depósito del administrador quedó en su base local.
En el iPhone del miembro, la alcancía seguía en $0 y la validación rechazó
el gasto por saldo insuficiente. CloudKit ya verifica el acceso a la familia.
La prueba del módulo 6 deberá comprobar que el depósito confirmado aparece
en el saldo y el historial del miembro autorizado, que este puede registrar
un gasto con ese saldo y que el movimiento se refleja en el historial del
administrador una vez confirmado, sin duplicados.

### Prueba local de metas

1. En la app Debug inicia con una familia confirmada. Desde **Bienvenida**,
   usa **Recuperar acceso > Comprobar mi acceso** si aún no entraste. En el
   **Inicio** del administrador, toca **Ver metas de ahorro**. Desde el
   **Inicio** del miembro, toca **Ver mis metas** o abre una tarjeta en
   **Mi meta**. Los accesos de lista abren la misma pestaña **Metas**.
   Crea una meta con importe y fecha.
2. Abre **Ver cuánto ahorrar** y revisa el plan. Edita el importe o la fecha
   y confirma que se actualice. Quita la fecha y comprueba que la pantalla
   pida elegir una para calcular el plan.
3. En el iPhone del administrador, elige una alcancía sin saldo. Crea una
   meta de **$20** y comprueba que el botón de completarla esté desactivado.
   Deposita **$30** en esa alcancía. Al confirmar la meta, verifica que
   quede **$10**, que aparezca en **Completadas** y que el historial muestre
   un solo gasto de **$20** con el concepto **Meta completada: [nombre]**.
4. En el iPhone del miembro, mira su propia alcancía. Si aún no tiene saldo
   local suficiente, el botón debe quedar desactivado. En una alcancía
   compartida puede consultar las metas que ya estén disponibles en su
   almacenamiento local. Los depósitos y las metas del otro iPhone se
   reflejarán cuando se implemente la sincronización del módulo 6.

Para comprobar los eventos de metas sin cuentas de iCloud, ejecuta las
pruebas locales indicadas en la sección de movimientos. La demostración
visual permanece disponible para recorrer las vistas con datos de ejemplo.

El almacenamiento local agrega `LocalSavingsGoal` al esquema SwiftData.
El saldo sigue derivándose de `LocalMovement`. El primer alcance se guarda
en la misma transacción que el movimiento que lo hace posible. La app usa
el identificador de la meta y el tipo de evento para deduplicar los banners.
Completar usa el identificador de la meta también para el gasto y guarda
ambos cambios en una sola transacción. Si el saldo ya no alcanza, se
rechaza la operación. Las metas completadas antes de esta regla conservan
su estado y el historial existente.
Las metas funcionales se guardan por cuenta y familia confirmada.
En el módulo 6 se sincronizarán metas y saldos entre
iPhone y se verificará la entrega remota de avisos.

La verificación local conservó un movimiento creado con el esquema anterior
y recuperó la meta al reabrir la base. Con las alertas autorizadas, iOS
entregó los dos avisos del simulador. Al repetir la programación con los
mismos identificadores, quedaron dos notificaciones en total.

### Banners del sistema y sincronización

- En el inicio del rol de demostración o **Mi familia**, usa **Activar
  notificaciones** y permite las alertas en iOS. La configuración del
  sistema decide si se muestra el banner y si se reproduce el sonido.
- **Miembro incorporado.** Una consulta de CloudKit que detecta una aceptación
  nueva programa una notificación local en el dispositivo del administrador.
  La primera consulta establece la referencia local.
- **Gasto y depósito.** En las pruebas locales con datos preparados, el
  administrador recibe el aviso por gastos del miembro y el miembro por
  depósitos. La entrega entre dispositivos depende del módulo 6.
- **Metas.** En Debug se programan avisos locales separados cuando el saldo
  de la alcancía propia alcanza por primera vez una meta y cuando el miembro
  la completa. Los banners usan textos genéricos sin nombre ni importe.
- **Entrega remota.** Debug ya registra suscripciones de base privada y
  compartida para despertar la app ante cambios en CloudKit. El módulo 6
  sincronizará los movimientos del libro mayor y verificará los avisos entre
  dos dispositivos. Consulta
  [las suscripciones y cambios remotos de CloudKit][cloudkit-remote-records].

### CloudKit en segundo plano

1. Ejecuta **Debug** con el contenedor y la firma de desarrollo descritos
   arriba. `Alcancia/Alcancia.entitlements` incluye `aps-environment` y
   `Configuracion/CloudKitDebug.plist` declara `remote-notification` en
   `UIBackgroundModes`. La app se registra con APNs al arrancar.
2. Con iCloud disponible, `FamilyBackgroundUpdates` comprueba y registra
   suscripciones `CKDatabaseSubscription` separadas para la base privada y
   la compartida. Ambas usan `shouldSendContentAvailable`. El delegado
   valida el contenedor, el ámbito y la suscripción antes de volver a
   consultar las familias y permisos.
3. Una aceptación confirmada puede generar un banner local en el iPhone
   administrador con permiso de notificaciones. La app vuelve a consultar
   al pasar a primer plano y reintenta la configuración si falla. La réplica
   CloudKit de depósitos y gastos se integra en el módulo 6.
4. Para verificar en equipos reales, abre Debug con una cuenta por iPhone,
   autoriza los banners y lleva la app del administrador a segundo plano.
   Acepta una invitación en el otro iPhone. Comprueba el banner y, si no
   llegó, abre la app y comprueba el estado confirmado. Repite en primer
   plano y después de forzar el cierre. Esos casos siguen pendientes de
   verificación física.

iOS controla cuándo ejecuta la app en segundo plano. Puede retrasar o
agrupar avisos silenciosos, y no se debe contar con que despierte la app
después de un cierre forzado. La notificación silenciosa indica que hay
datos por consultar. Consulta
[las actualizaciones de Apple en segundo plano][apple-background-push].

[icloud-xcode]: https://developer.apple.com/documentation/xcode/configuring-icloud-services
[app-id]: https://developer.apple.com/help/account/identifiers/enable-app-capabilities/
[cloudkit-diagnostico]: https://developer.apple.com/documentation/technotes/tn3164-debugging-the-synchronization-of-nspersistentcloudkitcontainer
[cloudkit-bad-container]: https://developer.apple.com/documentation/cloudkit/ckerror/badcontainer
[identity-validation]: security/modulo-2-validacion-identidad.md
[cloudkit-sharing]: https://developer.apple.com/documentation/cloudkit/shared-records
[cloudkit-remote-records]: https://developer.apple.com/documentation/cloudkit/remote-records
[apple-background-push]: https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app
[module-3]: security/modulo-3-autorizacion-privacidad.md

## Advertencia de compilación

Si Xcode muestra una advertencia sobre **Traditional headermap style**, busca
**Always Search User Paths** en **Build Settings** del target y selecciona
**No** para Debug y Release. Es una advertencia de configuración; vuelve a
compilar para comprobar que desapareció.

Las decisiones y el alcance se encuentran en `AGENTS.md` y `security/AGENTS.md`.
