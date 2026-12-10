# 134 · Nombre para el saludo

## Cambios solicitados y aplicados

En el iPhone del administrador se confirmó que el saludo por hora aparecía
sin nombre. Se agregó **Nombre para el saludo** en **Mi perfil > Preferencias**
para cuando iCloud no facilita el primer nombre.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    LocalMovementWorkspaceView.swift  Preferencia local del administrador
    HomeView.swift                    Saludo según la hora local
```

## Mapa de archivos

El espacio del administrador guarda el nombre local por cuenta. Inicio
recibe ese nombre y conserva el saludo según la hora del dispositivo.

## Elegir el nombre visible

Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, nombres descriptivos

```diff
-        administratorName: family.ownerGivenName)
+        administratorName: greetingName.isEmpty ? family.ownerGivenName : greetingName)
```

El valor elegido se guarda en el iPhone. Al borrarlo se vuelve a usar
el nombre que iCloud facilite, si está disponible.

## Verificación

Escribir el nombre en Preferencias, volver a Inicio y verificar el saludo.
Cerrar y reabrir la app para comprobar que se conserva.
