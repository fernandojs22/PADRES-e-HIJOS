# Perfil del miembro

## Cambios solicitados y aplicados

El nombre de la alcancía aparece junto a género y fecha en la parte superior. Cerrar sesión queda al fondo. Administrar familia oculta el diagnóstico Acceso a gastos.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- ProfileExampleView.swift          Coloca Cerrar sesión al fondo
|-- LocalMovementWorkspaceView.swift  Ordena datos y prepara la salida
|-- FamilyOnboardingView.swift        Reutiliza los datos locales del perfil
|-- FamilyAccessView.swift           Vuelve a Bienvenida o pide PIN
`-- FamilySharingStore.swift         Comprueba anticipadamente el PIN
```

## Mapa de archivos

El nombre conserva su editor existente. Género y fecha usan los mismos datos locales del registro inicial. Preparar la salida al abrir el perfil evita esperar a iCloud al confirmar, si la comprobación reciente sigue vigente.

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, control de flujo

```diff
-        exitRequest = selectedFamily
+        if store.consumePreparedMemberExit(for: selectedFamily, accountKey: selectedAccount) {
+          returnToWelcome()
+        } else {
+          exitRequest = selectedFamily
+        }
```

El permiso preparado dura diez segundos y solo se puede usar una vez. Una señal de iCloud o un cambio de cuenta lo invalida. Si hay PIN, el diálogo sigue pidiendo el código.

## Comprobación

Abrir Mi perfil como miembro y revisar el orden. Probar primero con un miembro sin PIN y luego con otro con PIN. La segunda cuenta debe permanecer en sesión si se introduce un código incorrecto.
