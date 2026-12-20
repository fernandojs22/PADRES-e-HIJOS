# De Xcode a TestFlight

Guía paso a paso de la primera beta de Cofre de Sueños, versión **1.8.6 (6)**.
Está escrita para quien empieza a distribuir una app iOS. No incluye capturas,
contraseñas ni datos personales de los testers.

## Qué significa cada herramienta

- **Xcode** compila la app y prepara el archivo que se distribuye.
- **CloudKit Console** permite revisar el esquema de la base de datos de Apple.
- **App Store Connect** administra el registro de la app y las betas.
- **TestFlight** es la app de Apple con la que los testers instalan la beta.

## Antes de empezar

Necesitas una membresía activa de Apple Developer Program, acceso al equipo
correcto en Xcode y App Store Connect, y permisos para distribuir la app y
desplegar el esquema de CloudKit. Usa cuentas de prueba distintas para validar
la familia. No publiques credenciales ni identificadores privados de usuarios.

## 1. Revisar el proyecto en Xcode

1. Abre `Alcancia.xcodeproj`. El nombre técnico del proyecto sigue siendo Alcancia.
2. Selecciona el proyecto azul, el target **Alcancia** y **Signing & Capabilities**.
3. En **Team**, selecciona el equipo de Apple Developer correspondiente.
   Si no aparece, abre **Xcode > Settings > Accounts** y añade tu cuenta.
4. Comprueba el Bundle ID `com.example.alcancia`. Debe coincidir exactamente
   con el registro de App Store Connect. No lo cambies para esta beta.
5. En **General**, comprueba **Version** `1.8.6` y **Build** `6`.
   Para una nueva subida usa un número de build que Apple no haya recibido.
6. Revisa las capacidades de iCloud y notificaciones y los entitlements de
   distribución. La beta exportada usó CloudKit **Production** y APNs
   `production`. El contenedor es
   `iCloud.do.fernandojs.cofredesuenos.pruebas`.
7. Selecciona el esquema **Alcancia**. En **Product > Scheme > Edit Scheme**,
   comprueba que **Archive** use **Release**.

## 2. Revisar App Store Connect

1. En [App Store Connect](https://appstoreconnect.apple.com/), inicia sesión
   y elige el equipo correcto.
2. Abre **Apps** y selecciona **Cofre de Sueños**. Comprueba el registro iOS
   y el Bundle ID. En este proyecto el Apple ID de la app es `6849643494`.
3. Abre **TestFlight** para localizar las compilaciones y los grupos.
   El registro de la app y la compilación son elementos distintos.

## 3. Preparar CloudKit Production

1. Abre [CloudKit Console](https://icloud.developer.apple.com/), selecciona
   el contenedor anterior y el equipo correcto.
2. En **Schema**, revisa Development. Para esta beta se incorporaron
   `FamilyCotitularApproval.digest` de tipo Bytes y
   `FamilySharingTrial.cotitularApprovalRevision` de tipo String, sin índices.
3. Usa **Deploy Schema Changes** para revisar y desplegar el esquema a
   Production. Comprueba los tipos y campos antes de confirmar.
4. Revisa el esquema en Production. El despliegue copia la estructura, como
   tipos, campos e índices. Las familias y movimientos de Development no se
   trasladan. Crea una familia nueva para probar la beta.

Consulta la [guía de Apple sobre despliegue](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema).

## 4. Crear y subir el archivo

1. En Xcode, elige **Any iOS Device** o un destino iOS genérico en el selector
   de dispositivos. El simulador no sirve para crear este archivo de distribución.
2. Selecciona **Product > Archive**. Espera a que termine la compilación.
3. En **Organizer > Archives**, selecciona el archivo 1.8.6 (6).
   Comprueba versión y build antes de continuar.
4. Usa **Validate App** si está disponible y revisa los errores que muestre.
5. Selecciona **Distribute App > App Store Connect** y la opción de subida.
   Revisa firma y entitlements en el resumen. Completa la subida.
   Evita **TestFlight Internal Only** si quieres distribuir también a externos.
6. Espera a que App Store Connect procese la compilación. Una subida exitosa
   aún puede requerir preguntas de cumplimiento.

Consulta [Distribuir con Xcode](https://developer.apple.com/documentation/xcode/distributing-your-app-for-beta-testing-and-releases).

## 5. Resolver cumplimiento y revisar el correo

1. En **TestFlight > Builds**, abre la compilación y revisa su estado.
2. Si aparece **Missing Compliance**, responde según el cifrado que usa
   realmente la app. En esta subida se seleccionó
   **None of the algorithms mentioned above** y se guardó. No copies esa
   respuesta a otra app sin comprobar sus dependencias y su uso de cifrado.
3. Apple aceptó la entrega y avisó mediante ITMS-90725 que se usó el SDK
   iOS 26.5. El aviso indicaba que desde abril de 2027 se exigirá el SDK
   iOS 27 o posterior. Para futuras subidas revisa los requisitos vigentes
   de Apple y actualiza Xcode cuando corresponda.

## 6. Crear los grupos

### Pruebas internas

1. En **TestFlight > Internal Testing**, crea o abre **Pruebas internas**.
2. Añade la compilación 1.8.6 (6). La distribución de este grupo se dejó manual.
3. Añade los usuarios internos autorizados de App Store Connect.
   Un tester interno debe ser usuario del equipo con un rol elegible.

### Pruebas familiares

1. En **TestFlight > External Testing**, crea **Pruebas familiares**.
2. Añade 1.8.6 (6) al grupo y completa la información beta solicitada,
   incluidos los datos de contacto y las instrucciones de prueba.
3. Envía la compilación a **Beta App Review**. La primera beta externa
   necesita revisión de Apple. En el último estado registrado figuraba
   **Waiting for Review**.
4. Cuando Apple la apruebe y esté disponible para pruebas externas, añade
   los testers por correo desde el grupo. La aprobación y la invitación son
   pasos separados. No se documentan aquí correos personales.
5. Cada tester acepta la invitación de Apple, instala TestFlight desde
   App Store y luego instala Cofre de Sueños desde TestFlight.

Consulta las instrucciones de Apple para [internos](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers/)
y [externos](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/).

## 7. Comprobar la beta en dos iPhone

1. Confirma que ambos tienen 1.8.6 (6) instalada desde TestFlight y cuentas
   de iCloud distintas con iCloud activo.
2. Crea una familia de prueba nueva como administrador e invita al miembro.
   El miembro acepta el enlace desde su iPhone.
3. Comprueba depósitos, gastos, metas y permisos en ambos dispositivos.
4. Desactiva la conexión del miembro, registra un gasto y vuelve a conectar.
   Comprueba que el gasto aparezca una sola vez y que coincidan los saldos.
6. Revisa los banners con permiso de notificaciones activo, texto grande y
   VoiceOver. Comprueba también que otra familia no pueda consultar los datos.

## Si algo no aparece

- **Processing** o **Waiting for Review** indican que debes esperar el
  procesamiento o la revisión de Apple.
- Si falta la compilación, revisa el equipo, el Bundle ID, la versión,
  el build y los mensajes de entrega de Xcode.
- Si CloudKit no encuentra datos, confirma que la beta usa Production y que
  el esquema está desplegado. Las familias de Development no se copian.
- Si un tester no recibe la invitación, revisa el grupo, el correo y el
  estado de aprobación. Comprueba también el correo no deseado.

Esta guía reconstruye el recorrido a partir de los registros del proyecto.
Los nombres de los menús pueden variar según la versión de Xcode y el idioma
de App Store Connect.
