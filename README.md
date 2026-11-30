# Alcancía familiar

Primera prueba de la Fase 1: navegación y vistas iniciales para administrador y
miembro. Los datos y roles son demostrativos; todavía no hay autenticación,
movimientos ni sincronización. No introducir información personal real.

## Requisitos

- Un Mac con Xcode y los componentes de iOS instalados. Esta primera prueba
  se compiló con Xcode 26.5 para el simulador.
- Un simulador de iPhone o un iPhone con iOS 17 o posterior.
- Para instalar en un iPhone: una cuenta de Apple en Xcode y un cable para la
  conexión inicial. No se necesita configurar CloudKit ni Supabase para esta
  demostración.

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

Una cuenta gratuita de Apple puede aparecer en Xcode como **Personal Team**.
Sus perfiles de instalación caducan a los siete días, por lo que puede ser
necesario compilar e instalar la app de nuevo. Algunas capacidades avanzadas
pueden requerir una membresía de desarrollador. Consulta los [detalles de Apple](https://developer.apple.com/help/account/basics/about-your-developer-account/).

## Advertencia de compilación

Si Xcode muestra una advertencia sobre **Traditional headermap style**, busca
**Always Search User Paths** en **Build Settings** del target y selecciona
**No** para Debug y Release. Es una advertencia de configuración; vuelve a
compilar para comprobar que desapareció.

Las decisiones y el alcance se encuentran en `AGENTS.md` y `security/AGENTS.md`.
