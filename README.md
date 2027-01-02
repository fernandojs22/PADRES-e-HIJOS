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

### Consultar el estado de un movimiento

En Inicio y en el historial, el reloj indica que el movimiento está
guardado en este iPhone y pendiente de confirmación de iCloud. El reloj
desaparece al recibir el mismo identificador en el historial confirmado.
Para revisar la cola o reintentar, abre **Mi perfil > Sincronización >
Comprobar ahora**. Si iCloud rechazó un cambio que puedes descartar, Inicio
ofrece **Revisar cambios pendientes**.

### Validar el recorrido del miembro

Usa Release y una familia con una cuenta de administrador, un miembro
confirmado con saldo y una alcancía compartida autorizada.

1. En Inicio del miembro, comprueba el saldo. Abre **Ver mis movimientos**,
   filtra por alcancía y abre un movimiento. El detalle permite consultar
   sus datos. En el detalle de una compartida, el historial ya está filtrado.
2. En **Metas**, crea y edita una meta personal. Comprueba que la
   compartida indica su alcancía y permite consultar su progreso. Verifica
   que completar la meta personal con saldo suficiente registra un gasto.
3. Sin conexión, anota un gasto personal. Verifica que el saldo local
   cambia, que el gasto aparece en el detalle del historial con un reloj
   y que el aviso desaparece. Vuelve a conectar y confirma que, al recibir
   el movimiento, se quita el reloj y queda una sola entrada en ambos iPhone.

### Compilar Release con iCloud

Release comparte el recorrido de Bienvenida, invitaciones privadas,
recuperación y pantallas de los roles con Debug. Ambos usan el mismo
contenedor y el archivo `Configuracion/CloudKit.plist`, que habilita
la recepción de enlaces de iCloud y las notificaciones remotas en
segundo plano. **Ver demostración** y los diagnósticos de gastos de
prueba están disponibles en Debug.

```sh
xcodebuild -project Alcancia.xcodeproj -scheme Alcancia \
  -configuration Release -destination 'generic/platform=iOS' build
```

Para comprobar el recorrido con las familias de prueba, ejecuta Release
en los iPhone registrados usando la firma de desarrollo. Al distribuir
mediante TestFlight, despliega primero el esquema en **Production** y
valida allí con dos cuentas. El despliegue del esquema copia tipos,
campos e índices. Las familias y movimientos de Development permanecen
en ese entorno. [Guía de despliegue de CloudKit][cloudkit-production-schema]

[cloudkit-production-schema]: https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema

### Preparar la primera beta en TestFlight

Guía detallada para principiantes de Xcode, CloudKit y los grupos de TestFlight:
[De Xcode a TestFlight](Configuracion/testflight-primera-beta.md). Para repetir el proceso con capturas de la compilación 1.8.6 (7), consulta
[Crear y subir una compilación](Configuracion/testflight-build-1.8.6-7.md).

El registro iOS de **Cofre de Sueños** en App Store Connect usa
`com.example.alcancia`. El 19 de diciembre de 2026 se desplegó el
esquema del contenedor `iCloud.do.fernandojs.cofredesuenos.pruebas` en
Production. Antes de desplegar, se crearon en Development
`FamilyCotitularApproval.digest` (Bytes) y
`FamilySharingTrial.cotitularApprovalRevision` (String), ambos sin índice.
La exportación de 1.8.6 (6) confirmó los entitlements de CloudKit
Production y APNs `production`. Xcode completó la subida y TestFlight
mostró 1.8.6 (6) en procesamiento. Apple aceptó la entrega y emitió un
aviso para futuras subidas con el SDK incluido en Xcode 26.5. Una vez
resuelto **Missing Compliance**, la compilación se asignó al grupo
**Pruebas internas** con distribución manual.

El 27 de diciembre de 2026 se subió 1.8.6 (9). La firma exportada confirmó
CloudKit y notificaciones en Production; App Store Connect indicó que Apple
estaba procesándola. Una subida exitosa no implica que ya esté disponible para
los grupos de prueba.

El 21 de diciembre de 2026 se corrigió el esquema de Production tras
un fallo al crear una familia nueva desde TestFlight. El tipo
`FamilySharingTrial` carecía de `familyName` y `ownerNickname`, campos
que escribe el alta. Se añadieron como String sin índices en Development
y CloudKit confirmó el despliegue a Production. El cambio aplica a la
beta instalada. Queda por confirmar el alta completa en el iPhone.

1. En App Store Connect, verifica que **Cofre de Sueños** exista en el equipo
   correcto y que el identificador de la app coincida con el Bundle ID
   configurado en el target. Confirma que el número de compilación esté
   disponible para la versión 1.8.6.
   [Registrar una app en App Store Connect][app-store-connect-record].
2. En CloudKit Console, selecciona el contenedor de los entitlements y
   despliega el esquema de **Development** a **Production**. Comprueba
   los tipos, campos e índices que necesita la compilación, incluido
   `FamilyCotitularApproval`. Prepara una familia nueva para la beta.
   [Desplegar el esquema de CloudKit][cloudkit-production-schema].
3. En Xcode, selecciona **Any iOS Device** y usa **Product > Archive**.
   El esquema `Alcancia` ya archiva en Release. En **Organizer**, valida
   el archivo y usa **Distribute App > App Store Connect** para subirlo.
   Este método permite probar con invitados externos después de la
   revisión beta. Usa **TestFlight Internal Only** solo si la compilación
   se limitará al equipo de App Store Connect.
   [Distribuir con Xcode][xcode-distribute].
4. Cuando Apple termine de procesar la compilación, completa la información
   beta que solicite App Store Connect. Añádela primero al grupo interno,
   instala desde TestFlight y ejecuta la matriz de Release con dos cuentas
   en Production. Para equipos externos, crea un grupo externo y tramita la
   revisión beta antes de enviar invitaciones.
   [Pruebas internas][testflight-internal].
   [Pruebas externas][testflight-external].

Texto para **Qué probar** en la primera beta.

> Crea una familia de prueba e invita a un miembro. Comprueba depósitos,
> gastos y metas entre dos iPhone. Registra un gasto sin conexión y verifica
> que aparezca una sola vez al reconectar. Prueba las notificaciones con la
> pantalla bloqueada y revisa la navegación con texto grande y VoiceOver.
> Si encuentras un problema, indica el modelo de iPhone, la versión de iOS,
> el rol y los pasos para reproducirlo.

[app-store-connect-record]: https://developer.apple.com/help/app-store-connect/create-an-app-record/add-a-new-app/
[xcode-distribute]: https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases
[testflight-internal]: https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/
[testflight-external]: https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/

### Validar el módulo 9 en Release

En Xcode, selecciona **Product > Scheme > Edit Scheme > Run > Info**,
elige **Release** como configuración de compilación e instala esa misma
versión en los dos iPhone. Usa una familia de prueba con un administrador
y un miembro confirmado. Mantén intacta la familia habitual.

| Prueba | Resultado esperado |
| --- | --- |
| Sin conexión | Apaga Wi-Fi y datos en el iPhone miembro, registra un gasto ficticio y vuelve a abrir la app. El gasto y el nuevo saldo siguen visibles con el reloj. Reconecta y desliza en Inicio del miembro, del administrador y del miembro otra vez. El reloj desaparece, los saldos coinciden y repetir la sincronización mantiene un solo movimiento. |
| Notificaciones | Permite banners y Actualización en segundo plano para Cofre de Sueños en iOS. Con el destinatario en segundo plano y la pantalla bloqueada, prueba un depósito, un gasto, una invitación aceptada y los avisos de meta habilitados. Verifica el destinatario y que repetir la sincronización no duplique el aviso. Registra si llegó en segundo plano o al volver a abrir. |
| Accesibilidad | Activa VoiceOver y un tamaño grande de texto. Recorre Inicio, el selector de alcancías, el formulario de gasto, su historial y Metas. Verifica que se lean el importe y los botones, que se anuncie el reloj y que se pueda volver a Inicio. |
| Aislamiento | Usa una segunda familia de prueba con una cuenta ajena a la primera. Crea una alcancía y un movimiento identificables por familia. Cada sesión solo debe mostrar sus datos autorizados. Confirma que una cuenta ajena no entra con un enlace privado reenviado. |
| Revocación de Cotitular | Desactiva el permiso antes de que el administrador apruebe una solicitud pendiente con concepto único. Reconecta y comprueba que se descarte y se conserve el saldo. Reactiva y prueba una operación nueva. Si la solicitud anterior ya se había aprobado, puede publicarse una sola vez. |

### Probar un depósito en segundo plano

Si Sincronización muestra un fallo de conexión con CloudKit, la cola
conserva el cambio. Release 1.8.2 incluye toda la cola persistente del
catálogo de ambos roles. El reintento usa `BGAppRefreshTaskRequest`.
iOS decide cuándo ejecutarlo. Mantén activa **Actualización en segundo
plano** durante la prueba. Tras un cierre forzado, abre la app para
reanudar la cola.

Para probar una anulación antes de TestFlight, abre un movimiento de
una alcancía compartida en el iPhone administrador y confirma **Anular
movimiento**. Espera la confirmación indicada en el detalle antes de
bloquear el iPhone. En el iPhone del miembro deben verse el movimiento
original y un solo reverso. Repite sin conexión y verifica que la app
indique que el cambio sigue pendiente y que se confirme al reconectar.

Guarda una mesada en Release y sal a la pantalla de inicio de iOS o bloquea
el iPhone inmediatamente. Desde el iPhone del miembro, consulta el historial
sin volver a abrir la app del administrador. La mesada debe aparecer una
sola vez. Si el sistema interrumpe el envío, el reloj permanece hasta que
se confirme la cola guardada. Repite por separado cerrando la app desde
el selector para comprobar que el depósito sigue en la cola al reabrir.
[Tiempo de ejecución en segundo plano en iOS](https://developer.apple.com/documentation/uikit/extending-your-app-s-background-execution-time)

### Esquema de CloudKit para autorizaciones de Cotitular

La compilación actual usa el campo String `cotitularApprovalRevision` de
`FamilySharingTrial` y el tipo `FamilyCotitularApproval` con un campo Bytes
`digest`. El comprobante usa un identificador determinista y un resumen
criptográfico de la solicitud, sin guardar el importe ni el concepto en el
registro de aprobación. En Development, prueba una operación en línea
con Cotitular y verifica que se guardan ambos registros. Despliega el esquema
a Production antes de probar esta compilación en TestFlight. Actualiza
todos los iPhone que administren esa familia antes de evaluar la revocación.
CloudKit aplica la escritura atómica dentro de una zona. El historial de la
alcancía se publica por separado después de la aprobación.
[Documentación de CloudKit](https://developer.apple.com/documentation/cloudkit/ckmodifyrecordsoperation/isatomic)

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
Si la invitación ya aparece como aceptada, el miembro usa **Comprobar mi
acceso** con su cuenta de iCloud y la misma compilación Debug. La familia
puede abrirse al verificar la membresía privada, aunque el buzón de gastos
anterior aún esté pendiente. Si iCloud encuentra la zona pero no confirma
su acceso, la app lo indica por separado.

Si una versión anterior dejó a un miembro con **Puede editar** o como
cotitular, abre la app actualizada en el iPhone administrador o toca
**Mi perfil > Administrar familia > Volver a comprobar**. La app restaura el
permiso privado de solo lectura en la invitación existente. Luego, en el
iPhone del miembro, usa **Recuperar acceso > Comprobar mi acceso**.
Las invitaciones pendientes se gestionan en la app. El permiso de
escritura del buzón de gastos es independiente.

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

### Conservar el acceso al volver a la app

La app guarda el identificador de la última familia, su rol y una huella
de la cuenta de iCloud. Al recibir `CKAccountChanged`, comprueba el estado
de iCloud, la identidad y la membresía. Un fallo temporal conserva Inicio
si el iPhone reconoce la identidad de la sesión o CloudKit ya confirmó
la misma cuenta en esta comprobación. Las operaciones remotas esperan
que iCloud valide también la membresía. Si falta verificar la identidad,
la app muestra **Reintentar** y vuelve a comprobar automáticamente.
Una cuenta distinta, una salida de iCloud confirmada, una membresía
revocada o **Cerrar sesión** devuelven a Bienvenida. La app sigue aceptando
una selección guardada por la versión anterior y le añade la huella
después de comprobar que la familia y el rol siguen autorizados.
[Notificación de estado de la cuenta en CloudKit][apple-account-changed].

Si una versión anterior ya dejó vacía la selección, vuelve a seleccionar
tu familia una vez desde **Recuperar acceso > Comprobar mi acceso**.
Para probar la persistencia, vuelve a Inicio, deja la app en segundo
plano y luego ábrela. Debe conservar el rol. Comprueba también que
**Cerrar sesión** vuelve a Bienvenida y que no abre la familia al relanzar.
La prueba local del formato guardado se ejecuta desde la raíz:

```sh
swiftc -D DEBUG Alcancia/FamilySessionSelection.swift \
  Pruebas/FamilySessionSelectionChecks.swift -o /tmp/cofre-session-check
/tmp/cofre-session-check
```

[apple-account-changed]: https://developer.apple.com/documentation/foundation/nsnotification/name-swift.struct/ckaccountchanged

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
rechazan si dejarían saldo negativo. Al editar solo el concepto o la
fecha se conserva el identificador y el importe. Anular genera el
movimiento inverso. Cambiar el importe genera el reverso y el reemplazo.
Actualiza ambos iPhone antes de probar ediciones en la alcancía vinculada
del esquema anterior.

Para repetir las comprobaciones de persistencia, saldo y avisos con Xcode,
ejecuta desde la raíz del proyecto. Cambia el nombre del simulador si necesitas
usar otro dispositivo instalado:

```sh
xcodebuild test -project Alcancia.xcodeproj -scheme Alcancia \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:AlcanciaTests/ExistingChecksTests/testLedgerGoalsAndSynchronizationReplicas
```

### Eliminar una meta duplicada

En el perfil administrador, abre **Metas**, selecciona la alcancía y
entra en **Ver la meta > Editar meta > Eliminar meta**. Confirma la
eliminación. Las metas activas del catálogo registran la eliminación
para impedir que una solicitud anterior las vuelva a crear.

### Usar las alcancías sin conexión

Abre la versión Debug con internet en cada iPhone hasta que cargue Inicio.
Así se guarda la sesión, el catálogo y la generación del historial. Apaga
Wi‑Fi y datos móviles y vuelve a abrir. Prueba desde los formularios
habituales un depósito como administrador y un gasto como miembro. El
cambio debe aparecer localmente bajo **Cambios pendientes de sincronizar**
y seguir visible tras cerrar y volver a abrir.

Al reconectar, abre la app o toca **Mi perfil > Sincronización > Comprobar
ahora**. CloudKit revalida los permisos y el saldo. Las operaciones del
miembro pasan por su buzón y aparecen confirmadas después de que la app del
administrador las procese. Refresca ambos iPhone y comprueba que cada
operación aparece una sola vez. Prueba también crear y completar una meta
y verificar que el gasto asociado solo se aplica una vez.

La cola usa un archivo JSON con escritura atómica en Application Support.
El catálogo confirmado y los cambios pendientes se guardan por separado.
El saldo visible se calcula aplicando los pendientes compatibles sobre
los movimientos confirmados. En **Sincronización** se pueden revisar los
cambios y descartar los que se rechazaron o quedaron atrás tras un
reinicio del historial. Si el saldo remoto difiere, la operación puede
quedar pendiente de revisión.

El flujo cubre las alcancías del catálogo. Las invitaciones y cambios de
integrantes requieren internet, al igual que cerrar o reiniciar una familia.
El miembro opera su alcancía personal y no ve las compartidas de otros
titulares en la copia sin conexión. Si iOS no proporciona la identidad
local de iCloud, la app solicita comprobar el acceso con internet.

### Cambiar la foto y el nombre de una alcancía

En Debug, el administrador cambia el nombre de una alcancía desde
**Mi perfil > Administrar familia > Miembros y alcancías**. Al abrir
un miembro, el nombre de su alcancía aparece antes de **Cotitular**.
Las propias del administrador y las compartidas están en la misma lista.
Los datos del saludo, género y fecha de nacimiento se editan en la
parte superior de **Mi perfil**.


Desde Inicio, abre **Mi perfil** con el icono de tres rayas si eres
administrador o con tu avatar si eres miembro. Toca la foto para elegir
otra imagen de la fototeca. iOS entrega la imagen elegida. Una copia reducida queda en ese
iPhone, por cuenta, familia y rol. Inicio y Mi perfil muestran la nueva
foto. Si cancelas o falla la carga, conservas la foto anterior.

#### Configuración y autoría de las fotos en CloudKit

En Debug, instala la versión actual en ambos iPhone con el mismo contenedor
y entorno **Development**. Usa una cuenta de iCloud distinta para cada rol
y confirma la membresía antes de probar. El miembro necesita permiso de
escritura en su buzón privado, que la app prepara al vincular su alcancía.
El historial que recibe el miembro conserva el permiso de solo lectura.

La app prepara un JPEG de hasta 176 píxeles y 32 000 bytes. El registro
`FamilyBankProfilePhoto` guarda la miniatura en `thumbnail` y la fecha de
selección en `selectedAt`. Cada selección usa un identificador
`ProfilePhoto-<versión>-<huella>`, estable al reintentar. Así se puede
publicar una imagen sin editar la anterior. El administrador comprueba que
CloudKit atribuya tanto la creación como la última edición al miembro
confirmado y muestra la versión válida más reciente. También puede leer
el registro anterior `ProfilePhoto`.

Si aparece **Autoría de la foto** en una versión anterior, actualiza ambos
iPhone. Abre **Mi perfil > Sincronización > Comprobar ahora** primero en
el miembro y luego en el administrador. Revisa la tarjeta: **Fotos de
miembros recibidas: 1** cuenta una foto válida, pero por sí solo no indica
qué versión se leyó. Si aparece **Acceso al buzón**, comprueba la membresía
y el permiso del buzón privado.

El 10 de diciembre de 2026 se verificó que la foto elegida en el XS Max
apareció en la tarjeta de Xavier del iPhone administrador.

#### Si falta una alcancía compartida en Inicio

Desliza Inicio hacia abajo primero en el iPhone administrador para publicar
los accesos pendientes. Luego actualiza el iPhone del miembro. El alta se
reintenta con el mismo identificador y el miembro solo puede leer la zona
cuando CloudKit confirma el permiso. La foto se consulta por separado.
Si la alcancía sigue ausente, abre su detalle como administrador y revisa
**Quién tiene acceso**. Si el miembro ya está marcado, toca **Volver a
publicar accesos**. Esa acción vuelve a publicar los permisos vigentes.
Si está desmarcado y quieres darle acceso, márcalo y toca **Guardar accesos**.
El iPhone del miembro también busca en las zonas privadas de esa familia
que iCloud ya le compartió y vuelve a comprobar su permiso de lectura.
Las tarjetas confirmadas se muestran mientras la app consulta los enlaces
pendientes y las fotos. Para medir el tiempo, cierra y vuelve a abrir la
app del miembro con una compartida ya aceptada. Cronometra hasta que
aparezca su tarjeta, aunque la foto aún esté cargando.

#### Foto de una alcancía compartida

Como administrador, abre **Alcancías**, entra en una compartida y toca la
cámara sobre el avatar. Elige una foto en la fototeca, revisa la vista previa
y toca **Guardar foto**. Al confirmar iCloud, la app vuelve a Inicio.
La selección se conserva si hay un error que permita reintentar desde
el formulario. La app publica un JPEG reducido en el registro `SharedBankPhoto` de la zona privada de esa alcancía.
Reutiliza el tipo `FamilyBankProfilePhoto` y su campo `thumbnail`. Comprueba
que CloudKit atribuya la creación y la última edición al propietario.
Para leer la foto como miembro, la identidad esperada es la del propietario
de la zona privada confirmada. Si el guardado devuelve metadatos incompletos,
la app vuelve a leer el registro. Si aparece un error, el aviso indica si
falló el acceso a la alcancía, el guardado o la comprobación de autoría.
En el iPhone de un miembro con acceso, desliza Inicio hacia abajo y abre
la alcancía. La tarjeta y el detalle deben mostrar el mismo avatar.
Una cuenta fuera de esa compartición no recibe la foto.

#### Configurar y probar la mesada semanal

Como administrador, abre el detalle de una alcancía y toca **Mesada
semanal → Configurar mesada**. Guarda el importe entero y el día.
Sincroniza ambos iPhone. Crea una meta nueva en esa alcancía y comprueba
que la fecha sugerida se pueda cambiar. Por ejemplo, una meta de $1,000
con una mesada de $300 sugiere cuatro semanas desde hoy.

En el iPhone del miembro, activa las notificaciones desde **Mi perfil**.
Tras sincronizar, iOS programa un recordatorio para su alcancía personal
a las 9:00 a. m. del día elegido en la hora local del dispositivo.
Para aplicar un cambio de día o desactivar el recordatorio, vuelve a
sincronizar en el iPhone del miembro.

#### Eliminar una alcancía compartida

Como administrador, abre **Alcancías**, entra en una compartida y toca
**Eliminar alcancía compartida**. Sincroniza primero sus cambios pendientes.
Al confirmar, se eliminan su historial y sus metas, y los miembros dejan
de verla cuando vuelven a sincronizar. Este paso requiere conexión.

El creador confirmó la prueba de borrado desde el iPhone administrador.

#### Verificación final de sincronización en Debug

Para repetir la comprobación, instala la misma versión Debug en ambos
iPhone, usa el mismo contenedor de CloudKit en **Development** y abre
la sesión confirmada de cada rol. Usa una alcancía compartida de prueba
para comprobar la creación, su aparición en el iPhone del miembro y su
borrado desde el administrador. Si la lista conserva una copia anterior,
abre **Mi perfil > Sincronización > Comprobar ahora** en el miembro.

La prueba de borrado fue confirmada por el creador y forma parte de la
evidencia de cierre técnico del [módulo 6][module-6-status].

[module-6-status]: AGENTS.md#módulo-6-cerrado-en-debug

#### Cambiar el nombre de una alcancía

Desde **Mi perfil > Nombres de alcancías**, el administrador selecciona
una alcancía y guarda su nombre. El miembro abre **Mi perfil > Cambiar
nombre de mi alcancía**. El nombre admite hasta 40 caracteres y se muestra
en ambos roles al confirmarse en iCloud. El saludo del miembro usa
ese mismo nombre. El cambio conserva el integrante, el saldo y los
movimientos. Para datos de demostración se mantiene
**Tu perfil de ejemplo**.

Cuando el miembro cambia el nombre, la app envía un registro
`FamilyBankRenameRequest` en su buzón privado. El administrador comprueba
la autoría y la alcancía antes de publicar el cambio. Abrir el Inicio del
administrador permite comprobar las solicitudes pendientes. Los reintentos
mantienen el identificador, y el historial compartido sigue siendo de
solo lectura.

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

En ambos iPhone, abre el avatar del Inicio y entra en **Mi perfil >
Activar notificaciones**. Si el permiso ya está concedido, abre
**Configurar notificaciones**. En los ajustes de iOS de Cofre de Sueños,
activa **Permitir notificaciones** y **Tiras**. Comprueba la configuración
de Concentración y del resumen programado si el aviso no aparece arriba.
La demostración sigue usando datos de ejemplo.

| Evento | Destinatario | Cuándo se prepara el banner |
| --- | --- | --- |
| Un miembro se une | Administrador | CloudKit confirma una nueva aceptación. |
| Un miembro registra un gasto | Administrador | Se valida el envío y se guarda el gasto en el historial. |
| El administrador hace un depósito | Miembro vinculado | El historial autorizado se guarda en el iPhone del miembro. |
| Se alcanza el importe de una meta | Miembro | Se guarda el primer saldo suficiente para esa meta. |
| El miembro completa una meta | Miembro | Se guardan la finalización y su gasto. |

Los banners de iOS usan títulos genéricos, sin nombres ni importes.
El identificador de cada evento evita avisos duplicados en el mismo iPhone.
Si el permiso faltaba, la app vuelve a revisar los eventos disponibles de
la sesión después de activarlo.

Para medir el módulo 6, usa un **depósito nuevo**, un **gasto manual nuevo**
y una **meta nueva** cuyo objetivo supere el saldo antes del depósito. En
cada caso, anota cuánto tarda en verse el movimiento y cuánto tarda el
banner en el iPhone destinatario. Haz una ronda con las apps abiertas
y otra con la app destinataria en segundo plano. Espera primero la
actualización automática. Si necesitas forzar una consulta, ve a
**Mi perfil > Sincronización > Comprobar ahora** y anota que fue manual.
El acceso de diagnóstico se conserva en el perfil durante las pruebas.

Con una copia de simulador y datos ficticios se observaron los banners
nativos de depósito en el miembro y de gasto en el administrador.
La verificación de entrega por CloudKit queda para los iPhone físicos.

### Alcancías visibles en una familia confirmada

Inicio y Alcancías muestran la alcancía personal cuando su vínculo está
confirmado. Una familia sin un vínculo confirmado muestra un estado
vacío. Las tarjetas ficticias y el formulario de creación de ejemplo
están disponibles en **Ver demostración**. Las invitaciones reales
siguen en **Mi perfil > Administrar familia**.

La alcancía sincronizada con el esquema anterior sigue disponible con su
historial. Las nuevas alcancías se consultan desde **Inicio > Ver las
alcancías de la familia**, desde la pestaña **Alcancías** del administrador
o desde **Inicio > Ver mis alcancías** en el miembro.

### Recorrido de Inicio, Alcancías y Metas

- En **Inicio** del administrador, usa **Poner dinero** o **Anotar un gasto**
  debajo de las tarjetas. Cada formulario permite elegir la alcancía real.
- **Alcancías** conserva la presentación de tarjetas de la demostración y
  ofrece creación compartida y retiro de miembros dentro de la familia.
- **Inicio** del miembro muestra su saldo, la acción de gasto propio y sus
  alcancías compartidas autorizadas. Su actividad reciente es personal.
  **Ver mis metas** abre la pestaña Metas.
- **Metas** conserva **En camino**, **Completadas**, detalle, edición y
  plan semanal. El administrador elige una alcancía de la familia. El
  miembro crea, edita y completa metas propias y consulta las metas
  de las compartidas autorizadas.
- **Alcancías > Agregar alcancía** abre el menú aprobado para crear
  una compartida o invitar a otra persona. El formulario compartido
  pide nombre, símbolo, moneda, saldo inicial y miembros confirmados.
  La invitación envía un único enlace. Su estado y revocación se
  administran en **Mi perfil > Administrar familia**.

### Carga de Inicio con la última copia disponible

Tras confirmar el acceso a la familia, Inicio puede mostrar **Últimos datos
guardados** mientras espera a iCloud. La copia se guarda en `Library/Caches`
por cuenta, familia y rol. Se crea tras la primera lectura confirmada y el
sistema puede eliminarla. Para el miembro se conserva su alcancía personal.
Las compartidas se muestran tras comprobar de nuevo sus permisos. La app
bloquea las escrituras del catálogo y los avisos generados desde esa copia
hasta confirmar datos nuevos.

CloudKit consulta en lote las alcancías existentes. El administrador puede
verlas mientras se comprueban las invitaciones a cada alcancía, se preparan
las nuevas y se procesan los buzones. El miembro consulta primero su
alcancía personal, en paralelo con la búsqueda de compartidas. Comprueba
el permiso de lectura de cada una antes de mostrarla. La verificación de
la familia activa comparte la lectura del registro y su permiso.

Cuando CloudKit confirma una alcancía nueva, la tarjeta se incorpora
directamente a Inicio y Alcancías. La creación consulta los participantes
y publica sus enlaces en lote. Las actualizaciones que ya estaban en curso
conservan el cambio en pantalla. La primera carga, sin copia previa,
depende de la conexión y de iCloud.
[Lectura de múltiples registros en CloudKit][bank-batch-read].
[Consulta en lote de participantes de CloudKit][bank-participants].

Para repetir las pruebas del nombre y la copia por cuenta y familia, usa un
simulador instalado en Xcode:

```sh
xcodebuild test -project Alcancia.xcodeproj -scheme Alcancia \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:AlcanciaTests/ExistingChecksTests/testFamilyBankProfileAndCache
```

[bank-batch-read]: https://developer.apple.com/documentation/cloudkit/ckdatabase
[bank-participants]: https://developer.apple.com/documentation/cloudkit/ckcontainer

### Consultar y corregir movimientos de la familia

En **Inicio > Ver todos los movimientos**, el administrador abre el
historial familiar con filtros de alcancía, tipo y período. El enlace
**Ver historial completo** de cada alcancía abre el mismo historial
centrado en esa alcancía. **Ver mis movimientos** abre el historial
personal del miembro. Las alcancías compartidas son de consulta para
el miembro.

En el detalle, **Editar movimiento** permite cambiar el importe y el
concepto o descripción. La app registra el reverso y el reemplazo
en una sola escritura. **Anular movimiento** registra solo el reverso
tras confirmar. Ambas acciones conservan el original, validan el saldo
y rechazan una segunda corrección. El historial combina los movimientos
del catálogo y los de la alcancía vinculada anteriormente.

### Crear y retirar alcancías por membresía

1. Invita a cada persona desde **Mi perfil > Administrar familia**. Una
   vez que acepte, abre el Inicio del administrador. La app crea la
   alcancía personal con saldo cero para esa cuenta confirmada.
2. Desde **Alcancías > Agregar alcancía > Crear alcancía compartida**, escribe un nombre,
   elige moneda y saldo inicial, y selecciona los miembros autorizados.
   El administrador puede registrar depósitos y gastos desde el detalle.
3. En el iPhone del miembro, abre **Ver mis alcancías**. Debe aparecer
   su alcancía personal y las compartidas que le asignaron. Reabre o
   actualiza la lista para recuperar sus permisos desde iCloud.
4. En **Alcancías > Miembros confirmados**, usa **Retirar** y confirma
   para borrar su alcancía personal del catálogo y quitarle el acceso
   a las compartidas. Comprueba que los demás conservan su acceso.
   El historial del esquema anterior se conserva archivado en la
   cuenta propietaria si el miembro retirado usaba ese esquema.

**Inicio** muestra tarjetas con nombre y saldo para las alcancías
que la sesión puede consultar. El administrador también recibe
**Mi alcancía** con saldo inicial cero al comprobar su familia.
Su zona es privada y se conserva al reabrir la app. Si una compartición
del miembro todavía rechaza la lectura directa, la app intenta aceptar
sus metadatos privados antes de volver a consultar la zona.

Las nuevas alcancías usan una zona privada por alcancía con un
`CKShare` y participantes de solo lectura. El registro `FamilyBank`
y su saldo permanecen en esa zona. Los registros `FamilyBankAccess`
de la familia contienen referencias para aceptar los accesos en la
app. CloudKit comprueba el participante antes de abrir el historial.
Las alcancías nuevas guardan el saldo inicial como movimiento y
validan depósitos y gastos del administrador, con control de versión
y repetición por identificador. La cuota de cambios y latencia dependen
de CloudKit. Consultar [los permisos de CKShare][bank-share-permissions].

La creación y revocación requieren probar las nuevas zonas y tipos en
Development con dos cuentas de miembro, una de ellas sin acceso a una
alcancía compartida específica. Estos registros aún deben verificarse
antes de usarlos con datos familiares reales.

### Metas y notificaciones del catálogo familiar

`FamilyBank` agrega campos opcionales al historial publicado para abrir
alcancías guardadas antes de la actualización. Los cambios del miembro se
envían como `FamilyBankGoalRequest` al mismo buzón privado de gastos. El
iPhone administrador valida autor y alcancía al comprobar y publica el
resultado. Hasta entonces el formulario indica **Solicitud enviada**. La
meta y su gasto se guardan en la misma revisión de la alcancía. Repetir la
finalización no crea un segundo movimiento. El historial compartido
conserva el permiso de lectura.

En **Mi perfil**, habilita **Activar notificaciones** en los iPhone de
prueba. Al actualizar las alcancías autorizadas, el administrador recibe
el banner de gasto confirmado del miembro. El miembro recibe el de
depósito confirmado, incluidos los depósitos de compartidas autorizadas,
y los avisos al disponer por primera vez del dinero de su meta o al
completarla. La aceptación de un miembro conserva su aviso existente.
La aplicación registra cada aviso por evento e identificador para evitar
repetirlo en consultas normales. El primer pase tras actualizar puede
mostrar avisos de movimientos del catálogo que aún no tenían recibo local.

Las suscripciones privadas y compartidas de CloudKit dan señales
silenciosas para volver a consultar los datos. iOS decide cuándo se
reciben y cuándo concede ejecución en segundo plano. La revisión también
ocurre con la app abierta. Para una prueba entre los dos iPhone, registra
un depósito y un gasto nuevos en una familia de prueba. Comprueba el
banner en el dispositivo destinatario con la app en segundo plano y
verifica que el movimiento aparece en el historial. Repite con una meta
propia del miembro. Consulta [las condiciones de entrega de Apple][apple-background-push].

Si el movimiento aparece en el iPhone administrador y falta el banner,
revisa el **Centro de notificaciones** antes de repetir la operación.
Un modo de concentración como **No molestar** puede silenciar el banner.
Para mantener ese modo y recibir los avisos, permite Cofre de Sueños en
**Configuración > Modos de concentración > No molestar > Apps**. Comprueba
también que iOS permita banners en **Configuración > Notificaciones >
Cofre de Sueños**. [Permitir avisos durante un modo de concentración][apple-focus-notifications].

### Anotar un gasto en el Inicio del miembro

Abre **Anotar un gasto** debajo de la tarjeta verde de saldo. El
formulario aprobado registra importe, descripción y fecha. Los gastos
de una alcancía nueva se envían al buzón privado de ese miembro.
El administrador consulta el buzón, verifica la autoría en CloudKit
y confirma el gasto si el saldo alcanza. La réplica descontará el
importe una sola vez al publicar el historial. Las alcancías compartidas
siguen siendo de consulta para los miembros. El historial y el buzón
son zonas separadas con permisos distintos.

[bank-share-permissions]: https://developer.apple.com/documentation/cloudkit/ckshare/participant

### Primera prueba del módulo 6 entre dos iPhone

1. Actualiza Debug en ambos iPhone y entra a la misma familia confirmada.
   Usa cuentas de iCloud distintas y movimientos ficticios.
2. Acepta la invitación usando la cuenta del miembro. Abre Cofre de Sueños
   en el iPhone administrador para que detecte la aceptación de iCloud.
   Con un único miembro confirmado, la app vincula la alcancía personal
   a su identidad y publica un historial vacío para una alcancía nueva.
   El miembro puede volver a abrir la app para completar los permisos.
3. En **Inicio > Poner dinero**, registra un depósito ficticio en **Xavier**.
   En el miembro, abre **Mi perfil > Sincronización > Comprobar ahora**.
   Verifica que el depósito se vea una sola vez en su historial y que el
   disponible aumente por el importe recibido. Repite la comprobación y
   comprueba que no se duplique.

La primera versión de este prototipo dispone de una alcancía personal
sincronizada por familia. El selector manual se retiró. Si la alcancía
ya tiene titular, los reintentos y la recuperación usan el mismo vínculo.
Si existen varios miembros confirmados antes del primer vínculo, o si
la alcancía local tiene historial sin asignar, la sincronización indica
que requiere revisión y conserva los datos.

El administrador publica un registro `PersonalLedgerPilot` en la zona
privada de historial que quedó compartida con ese único miembro en solo
lectura. La zona familiar común contiene la referencia al destinatario,
sin el historial personal. El registro del historial se actualiza solo
si conserva los movimientos publicados. En el miembro, SwiftData aplica
los movimientos nuevos en una sola transacción y valida el saldo. Una
corrección que contradiga movimientos locales queda pendiente de revisión.
Consulta [la compartición de zonas de CloudKit][cloudkit-sharing].

La app comprueba cambios en primer plano, al volver a abrir y al solicitar
una comprobación manual. El primer tramo verificó el historial de la
alcancía personal escrito por el administrador. La prueba automatizada
usa dos almacenes locales separados.

Si el XS Max muestra **Actualización pendiente**, lee el mensaje debajo
del estado. La app del miembro verifica su propio acceso aceptado en
solo lectura y, si falta, vuelve a comprobar el enlace privado que ya
preparó el administrador. La app del administrador sigue verificando
que solo el miembro vinculado tenga acceso a la zona. Si el XS Max
muestra **Esperando historial**, toca **Comprobar ahora** en el iPhone
administrador y después en el XS Max. Reutiliza el depósito de prueba.

Resultado en los dos iPhone: tras instalar la corrección del permiso y
comprobar en ambos equipos, el creador confirmó que el depósito anterior
apareció en el historial de Xavier y aumentó su saldo en el XS Max.

### Sincronizar las metas de la alcancía vinculada

1. Instala la compilación **Debug** actualizada en ambos iPhone con el
   mismo identificador, equipo, contenedor y entorno **Development** que
   usaste para comprobar el depósito. Cada iPhone conserva su propia
   cuenta de iCloud y la vinculación existente.
2. En el iPhone administrador, abre **Inicio > Ver metas de ahorro**
   y selecciona **Xavier**. Guarda una meta o usa una que ya exista.
   En **Mi perfil > Sincronización**, toca **Comprobar ahora**.
3. En el XS Max, toca **Mi perfil > Sincronización > Comprobar ahora** y
   abre **Ver mis metas**. Verifica nombre, importe y fecha. Repite
   después de editar la meta desde el administrador. Comprueba que
   siga apareciendo una sola vez.

Si la meta no aparece, compara **Metas publicadas de Xavier** en el
administrador con **Metas recibidas** en el miembro. Esos contadores
informan del último intercambio confirmado. Al terminar la importación,
la app vuelve a leer las metas de la base local para actualizar la lista.
El creador confirmó que la meta que ya estaba guardada en el 15 Pro Max
apareció en el XS Max después de instalar esta actualización.

El mismo registro `PersonalLedgerPilot` agrega el campo opcional
`personalGoals` de tipo `Data`, con una lista JSON de metas. Los registros
anteriores siguen siendo legibles con el historial existente. En
**CloudKit Console > CloudKit Database**, selecciona el contenedor
`iCloud.do.fernandojs.cofredesuenos.pruebas` y el entorno **Development**.
Después de publicar una meta, puedes comprobar que el tipo de registro
incluya `personalGoals`. En desarrollo, CloudKit agrega los campos al
guardarlos. Para una distribución futura en producción, el campo se
despliega como un cambio aditivo de esquema. [Documentación de Apple sobre
registros y campos][cloudkit-records-schema].

El historial y las metas viajan en la zona de solo lectura ya compartida
con el miembro vinculado. SwiftData conserva sus identificadores y
aplica movimientos y metas juntos. Una finalización del administrador
llega con su gasto. Una edición local del miembro se conserva al recibir
otra edición de una meta activa.

[cloudkit-records-schema]: https://developer.apple.com/documentation/cloudkit/ckrecord

#### Recibir en el administrador las metas creadas por Xavier

1. Actualiza ambos iPhone con Debug y conserva la familia y la alcancía
   vinculadas. En el XS Max, abre **Inicio > Ver mis metas** y guarda
   una meta de prueba o usa una que Xavier ya haya creado en su iPhone.
2. En el XS Max, toca **Mi perfil > Sincronización > Comprobar ahora** y
   comprueba **Metas enviadas**. En el 15 Pro Max toca **Comprobar ahora**
   y verifica **Metas recibidas de Xavier**.
3. En el 15 Pro Max, abre **Ver metas de ahorro > Xavier** y comprueba
   el nombre, el importe y la fecha. Repite la comprobación para verificar
   que la meta aparece una sola vez.

Este envío reutiliza el buzón privado con permiso de escritura para el
miembro vinculado. Mantén el entorno **Development** del contenedor ya
configurado. El envío actual guarda un registro `MemberRequestPilot`
por solicitud con los campos `family` (`String`) y `payload` (`Data`
con JSON). El nombre del registro distingue una meta de un gasto e
incluye el UUID local. No requiere otra
invitación ni cambios de equipo o firma. El administrador comprueba
la familia, el creador y el último autor que registra CloudKit antes de
importar. El historial permanece en su zona de solo lectura.

Las altas se importan por identificador antes de publicar el historial
del administrador. Si la publicación queda pendiente, la meta recibida
ya se puede consultar en su lista. La pantalla de sincronización indica
por separado las metas recibidas y el paso que necesita revisión. Las
ediciones que el miembro haga después del primer envío y otras alcancías
quedan pendientes. Ver [CloudKit en segundo plano](#cloudkit-en-segundo-plano)
para el alcance actual de la entrega.

En la comprobación física del 7 de diciembre de 2026, el 15 Pro Max
mostró una meta recibida de Xavier, cinco metas publicadas y un saldo
del historial de $148. La captura del XS Max anterior a la corrección
mostraba $10 de gastos locales.

Si la comprobación anterior fallaba al leer la autoría del registro
conjunto, actualizar ambos iPhone. El XS Max vuelve a presentar las
metas que siguen pendientes y guarda una solicitud separada para cada
meta o gasto. La publicación de una solicitud usa su UUID y no depende
de modificar el registro conjunto anterior. La app del administrador
exige que el creador y el último editor del registro correspondan a
la cuenta vinculada. Consultar [los metadatos de registros de Apple][cloudkit-records-schema].

**Saldo del historial en iCloud** muestra el saldo de los movimientos
publicados por el administrador. **Gastos solo en este iPhone** muestra
los débitos locales del miembro que aún no aparecen en el historial
confirmado. Para probar, comprueba primero en el XS Max, luego en el
administrador y por último en el XS Max. El administrador acepta
automáticamente los gastos manuales válidos si el saldo alcanza.
Un gasto ya registrado se confirma por UUID y no se vuelve a descontar
en el XS Max. Para **Meta completada**, el buzón envía la meta y su gasto
juntos. El administrador confirma ambos en una sola transacción si
coinciden la meta, el importe y el saldo disponible. Verifica que
**Too** aparezca en **Completadas**, que su gasto de $10 aparezca una
sola vez y que ambos saldos queden en $138 si no hubo otros cambios.
Tras instalar la corrección, el creador confirmó que ambos saldos
coincidieron. En el 15 Pro Max se vio $138 disponibles y un gasto de
$10 en la actividad reciente de Xavier.

### Recuperar un gasto pendiente tras el código 4

`CKError.networkFailure` (código 4) indica que el dispositivo tenía red, pero
CloudKit no era accesible. Puede fallar la comprobación de membresía, el
buzón o el historial. En una sesión ya confirmada, la app conserva la
última lectura disponible si falla la red y vuelve a verificar el acceso
antes de intercambiar datos. Una cuenta cambiada o un acceso revocado
invalida esa lectura.

**Mi perfil > Sincronización > Comprobar ahora** puede volver a validar
la familia. Ante un error de red de CloudKit, se intenta una segunda vez
después de dos segundos. Las consultas automáticas posteriores pueden
retomar el intercambio. Primero se procesa el buzón y después el historial.

Si el XS Max muestra un gasto pendiente, conserva el movimiento que ya
registró. Usa la comprobación con el miembro, después con el administrador
y finalmente con el miembro, si hace falta. El buzón y el historial usan
el mismo identificador para conservar un solo débito. Una vez confirmado,
el administrador puede recibir el aviso de iOS si tiene las alertas activas.
Consultar [el error de red de CloudKit][cloudkit-network-failure].

En la prueba del 7 de diciembre de 2026, el gasto original de $25 quedó
confirmado con el mismo identificador en el 15 Pro Max y el XS Max.
Ambos saldos quedaron en $113. El registro de la app confirmó que iOS
aceptó programar el aviso en el iPhone administrador. El creador informó
«Datos comprobados». El acuse final se verificó en el XS Max al reabrir
la app. Queda por medir la entrega automática con la app en segundo plano.

[cloudkit-network-failure]: https://developer.apple.com/documentation/cloudkit/ckerror/code/networkfailure

### Preparación de pruebas de StoreKit

Si la beta muestra «Las compras todavía no están disponibles», comprueba
en App Store Connect > Business el estado de la entidad legal y del
acuerdo de apps de pago, y verifica la disponibilidad de los productos.
La beta 1.0.0 (1) puede bloquear la entrada del administrador. La
compilación 1.0.0 (2) retira temporalmente ese bloqueo mientras se
completa la validación de compras.

El archivo `Configuracion/Administrador-pruebas.storekit` define una
prueba gratuita y un desbloqueo de US$0.99 para la configuración local.
`AdministratorPurchaseStore` verifica transacciones y calcula 60 días desde la
compra original en todos los entornos. Para probar localmente,
abre el esquema en Xcode, entra en **Edit Scheme > Run > Options** y elige
`Configuracion/Administrador-pruebas.storekit` en **StoreKit Configuration**.
Comprueba el inicio de la prueba, el acceso, la compra y **Restaurar compra** tras reinstalar. Xcode permite
gestionar las transacciones de prueba desde **Debug > StoreKit**.

Para TestFlight deben existir ambos productos no consumibles en App Store
Connect con los identificadores del archivo. Configura la prueba gratuita
y el precio antes de distribuir la compilación. Los 60 días también se aplican
en sandbox; el vencimiento se comprueba con las pruebas de fechas. La disponibilidad de los productos,
el flujo completo y la restauración aún requieren validación en dispositivos.

### Borrar los datos de la familia

En ambos iPhone, instala una compilación actualizada de Debug o Release.
El administrador abre el menú de Inicio y toca **Mi perfil > Borrar datos
de la familia**. La confirmación **Borrar datos** es permanente. Restablece
a cero los saldos de esa familia y elimina sus movimientos, solicitudes
pendientes, metas y alcancías compartidas. Conserva las membresías,
invitaciones y PIN, además de los datos de cualquier otra familia.
Las alcancías personales válidas conservan su nombre, mesada y acceso
privado. En el iPhone del administrador aparecen con saldo cero al
confirmar el borrado. Solo se aprovisionan de nuevo si faltaban o si
su acceso anterior no era válido.

Los iPhone que estén desconectados aplican el borrado cuando vuelven a
sincronizar con esa familia. Si corresponde, abre Cofre de Sueños en el
dispositivo y usa **Mi perfil > Sincronización > Comprobar ahora**.
El borrado solo afecta las copias vinculadas al alcance actual de la app.
Completa la sincronización de los dispositivos antes de retirar
membresías o cerrar la familia, si quieres verificar sus copias vacías.

En CloudKit, el registro de familia tiene `ledgerGeneration` y
`ledgerResetPending`. La generación cero mantiene la compatibilidad con
el historial anterior. El administrador guarda la nueva generación con
la política de comparar la versión del registro, elimina los datos del
historial y del buzón de esa familia, elimina las zonas y los enlaces
obsoletos en lotes, vacía las alcancías personales válidas y confirma la
operación. Su registro conserva la generación del borrado en el campo
`payload` que ya usa CloudKit. La app inicia la comprobación del catálogo
al terminar para recuperar los accesos que falten. La réplica usa nombres
de registro específicos de la generación y desestima los envíos antiguos.
Cada almacén SwiftData aplica la generación de forma transaccional al
vaciar las dos tablas de datos. Si se interrumpe, volver a tocar
**Borrar datos de la familia** reanuda la generación pendiente.
Consultar [la política de guardado en CloudKit][cloudkit-save-policy].

Para comprobarlo en una familia descartable, registra un depósito, crea
una meta y una alcancía compartida. Ejecuta el borrado y vuelve a Inicio.
La alcancía personal del administrador debe estar disponible con saldo
cero sin esperar otra sincronización. En el iPhone del miembro, desliza
Inicio hacia abajo y comprueba el mismo saldo inicial, la desaparición de
la compartida y que la alcancía personal se sigue abriendo con la misma
membresía. Envía un movimiento nuevo para verificar que el buzón recupera
su funcionamiento.

[cloudkit-save-policy]: https://developer.apple.com/documentation/cloudkit/ckmodifyrecordsoperation/recordsavepolicy/ifserverrecordunchanged

### CloudKit en segundo plano

1. Ejecuta **Debug** con el contenedor y la firma de desarrollo descritos
   arriba. `Alcancia/Alcancia.entitlements` incluye `aps-environment` y
   `Configuracion/CloudKit.plist` declara `remote-notification` en
   `UIBackgroundModes`. La app se registra con APNs al arrancar.
2. Con iCloud disponible, `FamilyBackgroundUpdates` comprueba y registra
   suscripciones `CKDatabaseSubscription` separadas para la base privada y
   la compartida. Ambas usan `shouldSendContentAvailable`. El delegado
   valida el contenedor, el ámbito y la suscripción antes de volver a
   consultar las familias y permisos.
3. Tras verificar cuenta y familia, una señal silenciosa consulta el buzón
   y el historial de la sesión confirmada si su espacio está cargado.
   Antes solo volvía a consultar las familias. La lista de Inicio mantiene
   los datos visibles durante una comprobación rutinaria y aplica los
   cambios guardados. Las comprobaciones de ambos canales siguen el orden
   del intercambio. El administrador procesa el buzón antes de publicar.
4. La app prepara el aviso local después de guardar el cambio confirmado,
   incluso si iOS le permitió hacer esa consulta en segundo plano. Al
   volver a primer plano comprueba de nuevo. Mientras el Inicio permanece
   activo, la consulta periódica de respaldo sigue siendo cada 30 segundos
   después de terminar la comprobación anterior. El acceso manual indica
   el progreso en el perfil.
5. Si la app arranca sin una sesión cargada, la réplica se comprueba al
   recuperar el acceso. Una recepción silenciosa con la app suspendida,
   un arranque desde cero y un cierre forzado son escenarios distintos.
   La latencia y los banners de extremo a extremo quedan por medir en los
   dos iPhone con la compilación actualizada.

iOS puede retrasar o agrupar las señales silenciosas, sobre todo si
la app está suspendida, y puede descartarlas tras un cierre forzado.
Consulta [las actualizaciones de Apple en segundo plano][apple-background-push].


[icloud-xcode]: https://developer.apple.com/documentation/xcode/configuring-icloud-services
[app-id]: https://developer.apple.com/help/account/identifiers/enable-app-capabilities/
[cloudkit-diagnostico]: https://developer.apple.com/documentation/technotes/tn3164-debugging-the-synchronization-of-nspersistentcloudkitcontainer
[cloudkit-bad-container]: https://developer.apple.com/documentation/cloudkit/ckerror/badcontainer
[identity-validation]: security/modulo-2-validacion-identidad.md
[cloudkit-sharing]: https://developer.apple.com/documentation/cloudkit/shared-records
[cloudkit-remote-records]: https://developer.apple.com/documentation/cloudkit/remote-records
[apple-background-push]: https://developer.apple.com/documentation/usernotifications/pushing-background-updates-to-your-app
[apple-focus-notifications]: https://support.apple.com/es-es/guide/iphone/-iph21d43af5b/ios
[module-3]: security/modulo-3-autorizacion-privacidad.md

## Advertencia de compilación

Si Xcode muestra una advertencia sobre **Traditional headermap style**, busca
**Always Search User Paths** en **Build Settings** del target y selecciona
**No** para Debug y Release. Es una advertencia de configuración; vuelve a
compilar para comprobar que desapareció.

Las decisiones y el alcance se encuentran en `AGENTS.md` y `security/AGENTS.md`.

### Verificar Cotitular en Release

Usa dos iPhone con la misma familia y Release. Prepara una alcancía compartida
autorizada, otra sin acceso para el miembro y saldo para probar gastos ficticios.

1. Con **Cotitular** desactivado, el miembro puede gastar en su alcancía
   y consultar la compartida autorizada. **Poner dinero** no aparece en Inicio.
2. En el iPhone administrador, abre **Mi perfil > Administrar familia >
   Miembros y alcancías**, selecciona al miembro y activa **Cotitular**.
   Actualiza Inicio en el iPhone del miembro. **Poner dinero** y **Anotar
   un gasto** listan primero su alcancía y luego las compartidas autorizadas.
   La alcancía sin acceso y las personales ajenas quedan fuera del selector
   y del historial.
3. Como cotitular, deposita $5 en la propia y $3 en la compartida. Anota un
   gasto de $2 seleccionando la compartida desde Inicio. Comprueba la
   sincronización en el administrador y luego en el miembro. Verifica un movimiento por
   operación en ambos historiales, con un aumento de $5 en la propia y $1
   en la compartida respecto a los saldos antes de esta parte de la prueba.
4. Intenta gastar más del saldo de la compartida. El formulario debe
   rechazarlo y conservar el saldo y el historial. Repite la sincronización
   en ambos iPhone y comprueba que las operaciones aprobadas sigan una sola vez.
5. Desactiva **Cotitular** y sincroniza ambos iPhone. El miembro conserva
   su gasto propio y la consulta de la compartida, pero pierde **Poner
   dinero** y las acciones de depósito y gasto en la compartida. Sus
   movimientos confirmados se conservan y el historial sigue en solo lectura.
6. Para probar la revocación con un envío pendiente, deja abierta la
   pantalla de Cotitular en el administrador. Activa el permiso y
   registra otro depósito desde el miembro. Mientras muestre el reloj,
   desconecta el iPhone del miembro y desactiva Cotitular desde el
   administrador. Reconecta y sincroniza. Si el administrador aún no había
   confirmado el depósito, verifica que no se aplique. Reactiva el
   permiso y registra otro depósito con un concepto distinto. Solo la
   operación nueva debe confirmarse. Si el depósito anterior ya estaba
   confirmado al revocar, repite la prueba con un envío pendiente.

### Verificar la eliminación de metas

Desde **Metas**, elimina una meta de un miembro como administrador y
comprueba en ambos iPhone que desaparezca. Si ya estaba completada, verifica
que el gasto siga apareciendo en el historial.


### Verificar el registro inicial

En Debug, una familia nueva pide su nombre al administrador antes de
crearla. El miembro completa su perfil al aceptar un enlace privado.
Cada rol introduce un apodo, indica género y año de nacimiento,
y elige un avatar. El apodo del miembro se envía por el buzón cuando
esté lista su alcancía. Si el nombre anterior sigue visible, comprueba
la sincronización en el miembro y después en el administrador.
El género y el año se respaldan en la base privada de iCloud.
La recuperación de una familia ya usada conserva el recorrido normal.


### Comprobar la sincronización de Inicio y los accesos de una compartida

1. En **Inicio** de una sesión confirmada, desliza hacia abajo. La app usa
   el mismo proceso de **Comprobar ahora** para consultar iCloud y enviar
   los cambios pendientes.
2. Como administrador, abre el detalle de una alcancía compartida. En
   **Quién tiene acceso**, marca o desmarca un miembro y toca **Guardar
   accesos**. Esto requiere internet.
3. En el iPhone del miembro, vuelve a Inicio y desliza hacia abajo. La
   tarjeta y su historial aparecen o desaparecen según el permiso. La
   alcancía personal y la membresía familiar se conservan.
4. Para revisar un fallo parcial, abre de nuevo el detalle y comprueba los
   accesos. La compartición privada de CloudKit es la fuente del permiso.
   La sincronización normal vuelve a publicar los enlaces autorizados y
   elimina los obsoletos.


### Comprobar un depósito de administrador en Release

Desde **Inicio > Poner dinero**, elige una alcancía autorizada. Anota
su saldo, guarda un depósito ficticio y comprueba el aviso al regresar.
Si el concepto es **Mesada semanal** y la fecha coincide con su día
configurado, el formulario sugiere el importe hasta que se edite a mano.
**Pendiente de sincronizar** indica que se guardó en el iPhone.
**Depósito guardado** aparece cuando el historial de iCloud confirma ese
mismo movimiento. Abre **Ver todos los movimientos** y filtra por la
alcancía y por depósitos. Comprueba que el saldo aumente por ese importe
y que el movimiento aparezca una sola vez. Esta prueba pasó en un
iPhone 15 Pro Max con Release y CloudKit Development el 12 de diciembre
de 2026.

### Filtros y sincronización desde las pestañas

En el administrador, **Metas** abre con el filtro **Todas**. Al crear
una meta desde esa lista, elige su alcancía en el formulario. En
**Alcancías**, el selector **Tipo de alcancía** ofrece **Todas**,
**De miembros** y **Compartidas**. Tu alcancía sigue visible por encima
del selector.

Toca una pestaña para volver a su pantalla principal. Desliza hacia
abajo desde **Inicio**, **Alcancías** o **Metas**, según las pestañas
disponibles en tu rol, para consultar y enviar cambios pendientes.

### Configurar avisos nativos

En **Mi perfil > Configurar notificaciones**, el administrador guarda los
interruptores de ambos roles en el campo `notificationPreferences` del
registro privado de la familia. En instalaciones anteriores, los avisos
siguen activos hasta que se cambien. El miembro recibe la configuración
familiar al sincronizar y en su perfil solo ve **Abrir Configuración de
iOS**, que abre el permiso del dispositivo. Para comprobar el cambio, apaga un aviso, sincroniza el
iPhone destinatario y genera un evento nuevo. Al volver a activarlo, prueba
con otro evento nuevo.

### Abrir una invitación con código

Desde **Alcancías > Ver invitaciones**, prepara y comparte la invitación.
El mensaje incluye el enlace privado y su código cuando el enlace admite
esa forma. El invitado puede abrir el enlace directamente o pegarlo, entero
o como código, en **Bienvenida > Tengo una invitación > Buscar invitación**.
La app consulta los metadatos en CloudKit y muestra **Unirme a la familia**
solo después de validar la invitación. Usar la Cuenta de Apple invitada.
**Recuperar acceso** sirve para una familia ya aceptada.

### Ver invitaciones de iCloud

En una sesión de administrador, abre **Alcancías > Ver invitaciones**.
La pantalla consulta los participantes de la familia activa. Las
invitaciones pendientes se pueden cancelar deslizando la fila hacia
la izquierda y confirmando **Cancelar invitación**. La lista reutiliza
la última lectura de la familia activa y actualiza solo su compartición
privada. Si el estado cambió entretanto, vuelve a consultar iCloud.
Tras confirmar una cancelación, CloudKit retira al participante. La app
conserva la fila gris en ese iPhone por cuenta y familia. Una invitación
posterior al mismo correo aparece en otra fila. Retirar un miembro que
ya aceptó se gestiona por separado.

## Ejecutar las pruebas automatizadas

### Desde Xcode

1. Abre `Alcancia.xcodeproj` y selecciona el esquema **Alcancia**.
2. En el selector de destino, elige un simulador de iPhone instalado.
   Para comparar la línea base de rendimiento de esta Mac, selecciona
   **iPhone 17 con iOS 26.5**.
3. Pulsa **Product → Test** o `⌘U`.
4. Abre el navegador **Tests** con `⌘6` para consultar los resultados.
   Selecciona una prueba para ver el motivo de cualquier fallo.

El objetivo `AlcanciaTests` ejecuta pruebas de reglas, integración local
y rendimiento, junto con las cinco comprobaciones existentes de `Pruebas/`.
Estas últimas conservan sus `precondition` originales. Si falla una,
el proceso de pruebas puede detenerse. Las pruebas de movimientos y metas
usan almacenamiento temporal en memoria.

La prueba de rendimiento compara el cálculo del saldo de 1.000 movimientos
con la línea base compartida de **0,002098 segundos**, medida en el
simulador indicado y en esta Mac. El tiempo depende del equipo y de su
carga de trabajo. Para ver o actualizar la referencia, abre
`AlcanciaTests.swift`, ejecuta la prueba y pulsa el indicador de tiempo
junto a `measure`.

### Verificaciones con la herramienta del proyecto

`tooling/verify_project.py` guarda los registros en la carpeta temporal
`cofre-verificaciones` y reutiliza los resultados de compilación disponibles.
Consulta el identificador con `xcrun simctl list devices available`. Por ejemplo:

```sh
python3 tooling/verify_project.py build
python3 tooling/verify_project.py test --simulator ID-DEL-SIMULADOR
python3 tooling/verify_project.py security
python3 tooling/verify_project.py full --simulator ID-DEL-SIMULADOR
python3 tooling/verify_project.py test --simulator ID-DEL-SIMULADOR \
  --only-testing AlcanciaTests/NotificationAndContributionTests
```

`build` compila Debug y Release; `test` ejecuta la suite de Xcode con firma;
`security` ejecuta autorización y `full` realiza las tres comprobaciones en
secuencia. Agrega `--plan` para ver los comandos sin ejecutarlos. La primera
compilación y el arranque del simulador pueden tardar; el sistema puede borrar
los archivos temporales. Los fallos incluyen una ruta al registro completo.
Estas verificaciones no sustituyen las pruebas reales entre cuentas de iCloud.

### Desde Terminal

Abre Terminal en la raíz del proyecto. Consulta los simuladores instalados:

```sh
xcrun simctl list devices available
```

Ejecuta la suite de Xcode. Sustituye el nombre del destino si tu Mac usa
otro simulador:

```sh
xcodebuild test -project Alcancia.xcodeproj -scheme Alcancia \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

Para ejecutar solo las pruebas locales de avisos y Cotitular:

```sh
xcodebuild test -project Alcancia.xcodeproj -scheme Alcancia \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -only-testing:AlcanciaTests/NotificationAndContributionTests
```

Ejecuta aparte las pruebas del paquete de autorización:

```sh
swift test --package-path security/authorization
```

Mantén habilitada la firma del simulador para que la app anfitriona de
las pruebas pueda iniciar CloudKit. Si falla el acceso al simulador,
comprueba que Xcode esté seleccionado en `xcode-select -p`, que el
simulador figure como disponible y que la firma del proyecto esté
configurada como se indica en este README.

### Pruebas entre cuentas pendientes

Las pruebas locales de avisos comprueban preferencias, deduplicación de
avisos desactivados y familia inactiva. Las de Cotitular comprueban
importes y conceptos. La automatización y la validación de revocaciones
concurrentes, sincronización de CloudKit y banners entre cuentas siguen
pendientes y requieren una familia, cuentas y dispositivos de prueba.

## Celebración de metas

Ambos roles muestran una celebración nativa de SwiftUI a pantalla completa
después de confirmar la operación. Reutiliza el cofre aprobado y reproduce el
audio separado en `Alcancia/Resources/celebracion-meta.m4a`. El video original
`Alcancia/Resources/celebracion-meta.mp4` permanece en el repositorio, pero su
archivo está excluido del target mediante una excepción del proyecto Xcode.
Hay una copia del audio en `design/assets/audio/`. Si está activado Reducir movimiento, se muestra la
confirmación sin animación. Una solicitud pendiente conserva su aviso y la cola
local no implica confirmación de iCloud. Comprueba la animación, el sonido, el
cierre automático y el regreso a la pantalla anterior en un iPhone antes de
distribuir.

### Análisis de tamaño de la beta

En App Store Connect, el informe del build 1.8.6 (9) indica 22.2 MB de
descarga y 25.9 MB instalado para iPhone 15 Pro Max y XS Max; el archivo
universal comprimido figura con 24.3 MB. Son medidas diferentes. Para verlas,
abre **TestFlight > iOS Builds > 1.8.6 (9) > Build Metadata > App File Sizes**.
El build 1.8.6 (10), ya procesado, indica 6.42 MB de descarga y 9.14 MB
instalado para ambos modelos. Los tamaños pueden variar según el dispositivo.

En el paquete anterior, `Assets.car` ocupaba 7.1 MiB y el video 5.4 MiB.
Las cinco propuestas sueltas suman 6,786,504 bytes: se revisó el código y no
se encontraron referencias a sus nombres. Se conservan en `Alcancia/AssetsPropuestas/`,
pero están excluidas del target mediante `membershipExceptions` en el proyecto
Xcode. El video original también está excluido y se conserva el audio local.

En la compilación Release local para simulador, `Assets.car` se redujo de
7,463,016 a 4,497,848 bytes. Esta medida del catálogo no equivale al ahorro
de descarga ni incluye las propuestas excluidas.

Se ajustaron a un máximo de 768 píxeles siete ilustraciones del catálogo y se
conservó el icono de la app a 1024 píxeles. Los originales están en
`design/assets/originales-antes-optimizacion/`. Se compararon visualmente las
imágenes a tamaño de interfaz; verificar también la bienvenida, perfiles,
mascota y celebración en iPhone. No se usa descarga de recursos bajo demanda.
Para conocer el ahorro real, subir y procesar un nuevo build y comparar su
informe por dispositivo con el build 9. Una exportación Development con
**All compatible device variants** también genera `App Thinning Size Report.txt`
como estimación. [Informe de tamaños de Apple](https://developer.apple.com/help/app-store-connect/manage-builds/view-builds-and-metadata).

## Adaptación a iPad en curso

El mismo proyecto incluye iPhone y iPad. En iPad con ancho amplio, Bienvenida
usa dos zonas y las pantallas de los roles usan navegación lateral con acceso
al perfil desde el avatar. Alcancías y Metas aprovechan dos columnas cuando
hay espacio; con ancho reducido o tamaños de accesibilidad conservan una
columna. Los datos y permisos reutilizan el flujo de iCloud existente.

Compila el esquema `Alcancia` y selecciona un simulador de iPad para comprobar
la interfaz. La adaptación completa requiere verificar todos los formularios,
la rotación, Split View, VoiceOver y las cuentas reales antes de distribuirla.
Las propuestas originales están en `design/mockups/ipad/`.

Para distribuir con multitarea en iPad, `Configuracion/CloudKit.plist` declara
las cuatro orientaciones requeridas por Apple. La variante de iPhone conserva
vertical y ambas horizontales. El error de validación ITMS-90474 indica que
faltan esas orientaciones en el paquete; vuelve a archivar tras corregirlas.

## Nombre, avatares y año de nacimiento

Si Xcode informa declaraciones duplicadas, revisa si se crearon copias con
« 2» dentro de `Alcancia/`: la carpeta sincronizada las incluye en la
compilación. Las dos copias encontradas se conservaron en
`respaldos/duplicados-xcode/` fuera del target.

El nombre visible bajo el icono es «Mis sueños». Los 24 avatares se conservan
como recursos de la app y en `design/assets/profiles/animales/`; los originales
permanecen en la carpeta proporcionada. Las fotos seleccionadas se reducen a una
miniatura antes de guardarse. El año es obligatorio y se muestra inicialmente
el actual. Se conserva como fecha local para leer perfiles anteriores y se usa
el 1 de enero al elegir uno nuevo. Probar la
fototeca, la sincronización de imágenes y las pantallas en dispositivos reales.

En Mi perfil, ambos roles pueden elegir «Por defecto» para usar el idioma del
iPhone, español o inglés. Al cerrar una familia correctamente, la elección
local vuelve a «Por defecto».
La preferencia es local al dispositivo. El catálogo bilingüe se encuentra en
`Alcancia/Localizable.xcstrings`. Se revisaron las expresiones dinámicas
identificadas por la auditoría, pero queda validar visualmente todos los
recorridos y las notificaciones en iPhone antes de distribuir la función. Los
errores devueltos por iOS o iCloud pueden usar el idioma del sistema, y los
recordatorios ya programados pueden conservar su idioma hasta que se
reprogramen. Nombres y conceptos introducidos por la familia no se traducen.

## Recuperación de preferencias del perfil

El género y el año de nacimiento de cada rol y la lista de conceptos del
administrador se respaldan por cuenta, familia y rol en la base privada de
CloudKit. La app toma los valores locales de versiones anteriores cuando falta
el dato correspondiente en iCloud. Si cambias una preferencia sin internet,
la guarda en un archivo protegido y reintenta mientras la sesión familiar
confirmada permanece activa. Cada campo se concilia por fecha de edición y
desempate estable. La lista de conceptos se trata como un solo campo.

En CloudKit **Development**, abre una familia con esta compilación y guarda
una preferencia para crear el tipo `FamilyPrivatePreferences` con el campo
`preferences` de tipo Bytes. Comprueba que el esquema esté disponible y
despliégalo a **Production** antes de distribuir la compilación en TestFlight.

1. Guarda un género, un año y un concepto de prueba con internet. En el rol
   miembro, guarda sus propios datos con su cuenta.
2. Desconecta internet, cambia un dato, cierra y reabre la app. Comprueba que
   sigue visible sin internet. Reconecta y mantén la sesión activa para que
   se envíen los cambios. Confírmalo en otro dispositivo con la misma cuenta
   y familia antes de desinstalar.
3. Reinstala en el mismo entorno de CloudKit. Elige **Recuperar acceso** con
   la misma cuenta y familia, espera el primer intento de sincronización y
   comprueba **Mi perfil**. Repite con el otro rol y verifica que no recibe
   las preferencias de la otra cuenta. Comprueba los conceptos en ambos
   diseños del administrador.

Si desinstalas antes de que iCloud reciba un cambio hecho sin conexión,
la copia pendiente se pierde con el almacenamiento de la app.

## Configurar y recuperar los montos rápidos

En **Mi perfil > Montos rápidos**, el administrador elige hasta cuatro
montos enteros por lista de depósitos, retiros y gastos o creación de metas.
Un campo vacío se omite. Las sugerencias se aplican en la moneda de la
alcancía y aparecen también en los formularios a los que el miembro tiene
acceso. Guardar la configuración requiere internet. Los formularios
pueden consultar sin conexión la última lista que recibieron.

Los valores se guardan en el campo Bytes `quickAmounts` del registro
`FamilySharingTrial`. Guarda una lista en CloudKit Development y comprueba
que se haya agregado el campo al esquema. Despliega el esquema a Production
antes de distribuir por TestFlight.

1. Guarda valores distintos para las tres listas como administrador. En
   el miembro, comprueba las sugerencias en gastos y metas. Comprueba también
   depósitos con un miembro que ya tenga permiso de cotitular.
2. Reinstala el mismo entorno y usa **Recuperar acceso** con la misma cuenta
   y familia. Espera la comprobación de iCloud y vuelve a abrir los formularios.
3. Comprueba que una cuenta de otra familia conserva su propio catálogo
   y que la cuenta miembro no tiene acceso al editor de montos.

## Comprobar el teclado de los formularios

En el diseño infantil y en el modo sencillo, abre el registro, las
invitaciones, los movimientos, las metas, la mesada y los editores del
perfil. El primer campo editable recibe foco. Al abrir **Mi perfil** en
cualquier rol, el teclado aparece al tocar un campo de texto. En movimientos con varias
alcancías, el importe recibe foco después de seleccionar una. Si la mesada
está apagada, el importe se enfoca al activarla.

Comprueba que los montos enteros y los PIN usan teclado numérico, que editar
un movimiento admite el separador decimal, y que los formularios de
correo y enlace muestran sus teclados respectivos. **Listo** oculta
el teclado numérico. En el registro, **Siguiente** pasa del nombre de la
familia al apodo. Con VoiceOver activo, el usuario elige el foco inicial.

### Prueba voluntaria de StoreKit en TestFlight

Esta sección describe las compilaciones 3 a 9. Desde la 1.0.0 (10) el enlace
existe solo en Debug y la prueba dura 60 días en todos los entornos.

La compilación 1.0.0 (3) añade **Mi perfil → Prueba de StoreKit** al
administrador en Debug y cuando se detecta el recibo de sandbox de TestFlight.
Permite consultar productos, iniciar la prueba de una hora, comprar el
desbloqueo y restaurar sin bloquear el acceso existente. El precio se obtiene
de Apple y el recibo de sandbox no supone un cargo real. La disponibilidad del
acceso de prueba y las transacciones aún requieren validación en un iPhone con
TestFlight. La ficha del producto gratuito usa un nombre sin duración; la beta calcula una hora. Los estados y el vencimiento no constituyen aún validación
para publicación.

El build 1.0.0 (3) se archivó y subió correctamente; App Store Connect lo
mostró en procesamiento. Falta asignarlo a Pruebas internas y comprobarlo en
el iPhone. Compilaron Debug y Release y pasó la prueba automatizada de duración.

En TestFlight el creador confirmó que el desbloqueo apareció a US$0.99 tras
esperar aproximadamente una hora, y que su compra se reconoció después de
reinstalar la aplicación. La prueba del vencimiento y del botón de
restauración quedan pendientes de confirmación explícita.

La beta mostró que `FamilyPrivatePreferences` aún no estaba desplegado en
CloudKit Production, aunque existía en Development. El perfil del
administrador guarda apodo y retrato en un registro privado separado por
cuenta y familia, para que versiones anteriores no los sobrescriban. Los cambios locales esperan sincronización; desinstalar
antes de que se confirme la subida puede perderlos. La actualización requiere
revisar el esquema completo que CloudKit propone publicar y validar la
recuperación en TestFlight después de actualizar la app.

Para esta corrección compilaron Debug y Release y pasaron dos pruebas locales
de preferencias. Falta publicar el esquema de CloudKit y validar el respaldo
y la recuperación real antes de considerar corregida la reinstalación.

CloudKit confirmó el despliegue del esquema de preferencias y montos rápidos a
Production. La restauración del perfil todavía debe comprobarse con la nueva
beta y la misma cuenta de iCloud, tras confirmar que los datos se respaldaron.

La beta 1.0.0 (4) se subió a App Store Connect y estaba en procesamiento al
revisarla. Falta asignarla a Pruebas internas y confirmar el respaldo del
perfil antes de ensayar una reinstalación.

### Validación del bloqueo de StoreKit

Con una beta instalada y una cuenta Sandbox sin desbloqueo, cerrar sesión en
Contenido y compras, verificar la cuenta Sandbox en Configuración > Desarrollador
y comenzar la prueba desde «Comenzar como administrador». Comprobar la compra y
la restauración. El vencimiento tras una hora solo se puede ver hasta la
compilación 9; después son 60 días. Comprobar por separado que
un miembro con invitación accede gratis. No borrar el historial de compras ni
los datos de familia para cambiar de cuenta. Volver a iniciar sesión en Contenido
y compras después de las pruebas. La duración es de 60 días; el
precio de producción debe configurarse y verificarse antes de publicar.

El creador confirmó en TestFlight el vencimiento, la compra y la restauración
tras reinstalar, junto con la recuperación del perfil del administrador. La
prueba de bloqueo efectivo y la entrada gratuita del miembro siguen pendientes.

El control de acceso tiene dos pruebas automáticas de duración y vencimiento;
ambas pasaron en el simulador. No sustituyen la prueba real de acceso por rol
en TestFlight.

El control de StoreKit compiló en Debug y Release; su validación en una nueva
beta y con ambos roles sigue pendiente.

Las pantallas de acceso y diagnóstico de StoreKit reutilizan los componentes
visuales de la app. El enlace de diagnóstico existe solo en Debug desde la
compilación 10. La pantalla de acceso conserva la compra y restauración.
Validar el diseño y la localización en dispositivos antes de publicar.

La suite focalizada `AlcanciaTests/AdministratorPurchaseTests` pasó tres
comprobaciones, incluyendo visibilidad del diagnóstico en Debug, Sandbox,
recibo público y recibo ausente. La presentación en iPhone y iPad sigue
pendiente de revisión visual.
Debug y Release compilaron con las traducciones finales de StoreKit.

### Repetir la prueba gratuita en Sandbox

Para configurar una prueba de TestFlight con una cuenta Sandbox específica:

1. Descarga la beta desde TestFlight con tu cuenta de Apple habitual.
2. Abre **Configuración → tu cuenta → Contenido y compras** y cierra sesión
   únicamente allí. Esto puede afectar temporalmente el acceso al contenido
   comprado hasta que vuelvas a iniciar sesión.
3. Abre **Configuración → Desarrollador → Cuenta de entorno de pruebas de
   Apple** e inicia sesión con la cuenta Sandbox. Activa el modo desarrollador
   si aún no aparece esa sección.
4. Abre la app y realiza la prueba. TestFlight usa el entorno Sandbox y sus
   compras de prueba no tienen cargos. Si vuelves a entrar con tu cuenta
   habitual en **Contenido y compras**, Apple atribuye las compras de
   TestFlight a esa cuenta y no a la cuenta Sandbox seleccionada.
5. Al terminar, vuelve a iniciar sesión en **Contenido y compras** si lo deseas.

Si se decide reiniciar el historial de la cuenta Sandbox, Apple indica hacerlo
desde **Configuración → Desarrollador → cuenta Sandbox → Administrar → Borrar
historial de compras**, o desde App Store Connect. Después hay que cerrar sesión
en esa cuenta Sandbox y volver a entrar para limpiar la caché del dispositivo.
La operación borra su historial de prueba y puede tardar varios minutos.

Si una compra anterior de TestFlight se realizó mientras estaba activa la
cuenta habitual de **Contenido y compras**, podría estar asociada a esa cuenta
en el entorno de pruebas y no desaparecer al borrar el historial de la cuenta
Sandbox. Es una hipótesis que requiere investigar la transacción, no una causa
confirmada. También hay reportes de compras no consumibles que siguen apareciendo
en `Transaction.currentEntitlements` tras borrar el historial. Apple solicitó
un informe con diagnóstico para investigar esos casos.

Fuentes: [pruebas Sandbox de Apple](https://developer.apple.com/documentation/storekit/testing-in-app-purchases-with-sandbox)
y [reporte en Apple Developer Forums](https://developer.apple.com/forums/thread/829459).

Otra opción es solicitar un reembolso de una transacción Sandbox concreta. En
TestFlight solo sirve con las compilaciones 8 y 9, porque desde la 10 el
diagnóstico existe solo en Debug:

1. Abrir **Mi perfil → Prueba de StoreKit** y revisar «Diagnóstico de
   transacciones».
2. En la compra **Prueba gratis**, pulsar **Reembolsar compra de prueba**, elegir
   un motivo y enviar. Repetir con **Desbloqueo**.
3. Comprobar que `revocationDate` tenga fecha en ambas y que el estado sea
   «Prueba disponible».

El botón solo aparece si `environment` es `Sandbox`. Si el reembolso retira el
acceso, abrir la misma pantalla desde la pantalla de compra.

La beta 1.0.0 (8) incluye este diagnóstico y se subió a App Store Connect el
1 de enero de 2027. Falta confirmar su procesamiento, instalarla desde
TestFlight y validar el reembolso en el iPhone.

### Validar la entrada del administrador

El build 1.0.0 (9) cambia la entrada y se subió a App Store Connect el 1 de
enero de 2027. Cuando Apple termine de procesarlo, valida en TestFlight:

1. Sin prueba vigente ni desbloqueo, abre la app. Debe mostrar Bienvenida,
   aunque recuerde tu familia.
2. Pulsa **Comenzar como administrador**. Debe aparecer la pantalla de compra.
3. Inicia la prueba, compra o usa **Restaurar compra**. Si la cuenta ya tiene
   una familia propia, debe abrirse el Inicio sin más pasos.
4. Comprueba que **Tengo una invitación** y **Recuperar acceso** permiten entrar
   como miembro sin comprar.

En la compilación 9 la pantalla dice 60 días, pero en TestFlight la prueba vence
en una hora. Desde la 1.0.0 (10), subida a App Store Connect el 1 de enero de
2027, dura 60 días también allí. Una prueba que ya venció vuelve a estar activa
hasta cumplir 60 días desde su inicio. Con la 10 comprueba además que «Prueba de
StoreKit» no aparece en Mi perfil ni en la pantalla de compra.
