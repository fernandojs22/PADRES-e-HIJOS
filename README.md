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

1. Abre la versión **Debug** y espera la comprobación de iCloud. Si ya existe
   una sola familia para esa cuenta, se abre su espacio. Si es la primera vez,
   usa **Comenzar como administrador > Crear familia de prueba**. En **Mi
   familia**, pulsa **Invitar a una persona**.
2. Introduce el correo de Apple de la segunda cuenta y pulsa **Preparar
   invitación**. Una vez que iCloud prepare el acceso privado de solo lectura,
   pulsa **Compartir enlace** y elige Mensajes o Mail. Usa únicamente la zona
   de prueba creada por este flujo.
3. En el segundo iPhone, abre el enlace con la cuenta invitada y pulsa
   **Aceptar invitación**. Tras confirmarse la lectura, pulsa **Entendido**
   y verifica que se abra **Familia invitada**, con el rol **Miembro** y el
   permiso **Solo lectura**.
4. Cierra y vuelve a abrir la app del segundo iPhone. Si iCloud confirma una
   sola familia, el espacio debe abrirse automáticamente. Usa **Volver a la
   bienvenida > Recuperar acceso > Comprobar mi acceso** para probar también
   la recuperación manual. Si hay más de una familia, escoge la autorizada.
   Repite con una instalación limpia de prueba en el dispositivo de pruebas.
5. En el primer iPhone, abre **Ver o retirar invitaciones** y comprueba si
   el participante figura como aceptado. Con una tercera cuenta no invitada,
   comprueba que el enlace reenviado no permita consultar la familia vigente.
6. Retira solo al participante de prueba y pulsa **Volver a comprobar** en
   el segundo iPhone. El espacio debe indicar **Acceso sin confirmar** y
   ocultar el rol y el permiso. Al regresar a la bienvenida y recuperar el
   acceso, la familia retirada no debe aparecer. El enlace anterior no debe
   restaurar el acceso.
7. Registra los resultados y los casos pendientes en el
   [plan de validación del módulo 2][identity-validation].

Si la app solicita permiso de solo lectura, abre **Ver o retirar
invitaciones** en el iPhone del administrador y revisa el permiso del
participante en el panel de Apple. Si iCloud aún no confirma el acceso, vuelve
a tocar **Aceptar invitación** desde el enlace original. Tras una aceptación
confirmada, usa **Recuperar acceso** para volver a consultar la familia.

El flujo **Debug** usa un registro ficticio y mantiene la demostración
disponible desde **Ver demostración**. El estado «Esperando a iCloud» indica una
operación activa. La aplicación descarta la vista de acceso al detectar un
cambio de cuenta y exige volver a consultar antes de presentar el acceso como
confirmado. Los gastos, las metas y los depósitos conservan sus flujos de ejemplo.
Los estados de invitación de **Mi familia** se muestran como cantidades
confirmadas por CloudKit. El panel de Apple gestiona a cada participante.

[icloud-xcode]: https://developer.apple.com/documentation/xcode/configuring-icloud-services
[app-id]: https://developer.apple.com/help/account/identifiers/enable-app-capabilities/
[cloudkit-diagnostico]: https://developer.apple.com/documentation/technotes/tn3164-debugging-the-synchronization-of-nspersistentcloudkitcontainer
[cloudkit-bad-container]: https://developer.apple.com/documentation/cloudkit/ckerror/badcontainer
[identity-validation]: security/modulo-2-validacion-identidad.md

## Advertencia de compilación

Si Xcode muestra una advertencia sobre **Traditional headermap style**, busca
**Always Search User Paths** en **Build Settings** del target y selecciona
**No** para Debug y Release. Es una advertencia de configuración; vuelve a
compilar para comprobar que desapareció.

Las decisiones y el alcance se encuentran en `AGENTS.md` y `security/AGENTS.md`.
