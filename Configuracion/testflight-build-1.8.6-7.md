# Crear y subir una compilación a TestFlight

Esta guía registra la preparación de **Cofre de Sueños 1.8.6, build 7**.
La versión identifica la edición de la app; el build distingue cada envío.
Mantener 1.8.6 y aumentar el build permite entregar correcciones de la misma
versión. Las capturas son de las pantallas reales de esta preparación.

## 1. Consultar las compilaciones existentes

En [App Store Connect](https://appstoreconnect.apple.com/), entra en **Apps >
Cofre de Sueños > TestFlight > iOS Builds**. En el momento de la comprobación
aparecía el build 6; el 7 estaba disponible.

![Compilaciones existentes en TestFlight](capturas-testflight-1.8.6-7/01-testflight-builds.png)

## 2. Comprobar versión y firma en Xcode

Abre `Alcancia.xcodeproj`, selecciona el proyecto azul, el target **Alcancia**
y la pestaña **General**. Comprueba **Version 1.8.6**, **Build 7** y el Bundle
ID `com.example.alcancia`. En **Signing & Capabilities** revisa que esté
seleccionado el equipo de Apple Developer y las capacidades de iCloud.

![Versión y build en Xcode](capturas-testflight-1.8.6-7/02-xcode-version.png)

## 3. Crear el archivo de distribución

En Xcode selecciona el esquema **Alcancia** y el destino **Any iOS Device
(arm64)**. Este destino prepara una app para dispositivos reales; un simulador
no produce el archivo de distribución para TestFlight.

![Selector de destino de Xcode](capturas-testflight-1.8.6-7/03-destino-dispositivo.png)

Puedes hacerlo en Xcode con **Product > Archive**, o desde Terminal. En esta
ocasión se utilizó Terminal desde la carpeta del proyecto:

```sh
xcodebuild -project Alcancia.xcodeproj -scheme Alcancia \
  -configuration Release -destination 'generic/platform=iOS' \
  -archivePath '/private/tmp/Cofre-1.8.6-7.xcarchive' \
  -allowProvisioningUpdates archive
```

Espera el mensaje `ARCHIVE SUCCEEDED`. El archivo `.xcarchive` contiene la app
compilada y la información necesaria para su distribución; todavía no está
publicado. Xcode puede pedirte iniciar sesión o resolver la firma.

## 4. Validar y subir

Desde **Window > Organizer > Archives**, selecciona el archivo, comprueba su
versión y usa **Distribute App > App Store Connect**. Elige la distribución
normal para conservar la posibilidad de pruebas externas. Xcode valida la
firma y presenta los resultados antes de completar el envío. Otra forma es
usar `xcodebuild -exportArchive` con un archivo de opciones para App Store
Connect: seleccionar `destination = upload`, `method = app-store-connect`,
CloudKit `Production` y desactivar la numeración automática si necesitas
conservar el build 7.

En esta preparación se usaron las siguientes opciones para conservar el build 7
 y permitir pruebas externas:

```xml
<key>method</key><string>app-store-connect</string>
<key>destination</key><string>upload</string>
<key>signingStyle</key><string>automatic</string>
<key>iCloudContainerEnvironment</key><string>Production</string>
<key>manageAppVersionAndBuildNumber</key><false/>
<key>testFlightInternalTestingOnly</key><false/>
```

La configuración completa está guardada en `Configuracion/TestFlightExportOptions.plist`;
incluye el equipo del proyecto y puede reutilizarse desde su carpeta raíz. Para reproducir la subida, ejecuta el siguiente comando; en esta ocasión se
utilizó una copia temporal del mismo archivo:

```sh
xcodebuild -exportArchive \
  -archivePath '/private/tmp/Cofre-1.8.6-7.xcarchive' \
  -exportPath '/private/tmp/Cofre-1.8.6-7-export' \
  -exportOptionsPlist 'Configuracion/TestFlightExportOptions.plist' \
  -allowProvisioningUpdates
```

Xcode informó `Upload succeeded` y `EXPORT SUCCEEDED`. La app se subió al
registro de Cofre de Sueños; el envío todavía debía procesarse en Apple.

La entrega a Apple no hace que la beta esté disponible de inmediato: Apple
primero procesa la compilación y puede pedir información de cumplimiento.
La distribución a grupos de prueba y la revisión beta externa son pasos
separados. No confundas una subida exitosa con una revisión aprobada.

## 5. Verificar en TestFlight

Vuelve a **TestFlight > iOS Builds** y localiza **1.8.6 (7)**. Revisa el estado
que indique Apple antes de agregarla a un grupo o pedir a los testers que la
instalen. Para pruebas entre cuentas, confirma que ambos iPhone tienen la misma
compilación y que la app usa el entorno **Production** de CloudKit. Las
familias de Development no se copian automáticamente a Production.

### Resultado observado

App Store Connect mostró **1.8.6 (7) — Processing** en Build Uploads. La
compilación aún no estaba disponible para asignarla o instalarla cuando se
tomó esta captura. El build 6 seguía disponible para los grupos existentes.

![Build 7 procesándose en Apple](capturas-testflight-1.8.6-7/04-build-7-procesando.png)

Xcode también mostró el aviso de Apple sobre el SDK iOS 26.5: a partir de
abril de 2027 las nuevas entregas exigirán el SDK iOS 27 o posterior. El aviso
no impidió esta subida.

### Asignación posterior

Apple terminó de procesar el build 7 y se agregó a **Pruebas internas**.
En ese momento el grupo mostraba un probador. La instalación aún debe
comprobarse desde TestFlight. Para pruebas externas, añade el build a
**Pruebas familiares** y completa la revisión beta si Apple la solicita.

![Grupo interno asignado](capturas-testflight-1.8.6-7/05-grupo-interno.png)
