# 129 · Actualizar la foto del miembro

## Cambios solicitados y aplicados

La foto que aparecía en el perfil de Xavier era distinta de la miniatura
del administrador. El contador indicaba una lectura válida, sin confirmar
que fuera la selección actual. El miembro distingue ahora si ambas fotos
coinciden o si necesita volver a elegir la imagen.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilyBankPortrait.swift          Genera la miniatura
    FamilyBankCatalog.swift           Valida y escribe la foto en iCloud
    LocalMovementWorkspaceView.swift  Inicia el envío y comunica su resultado
```

## Mapa de archivos

La vista lee la selección local. El generador prepara el JPEG y el catálogo
usa la cuenta verificada para encontrar su buzón privado.

## Confirmar qué foto conserva iCloud

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, Control Flow Statements

```diff
-        else { return }
+        else { return false }
```

Si iCloud conserva bytes distintos y la selección local no es más reciente,
se devuelve un resultado explícito. Si ambas miniaturas coinciden, se confirma
sin escribir otra vez. El buzón conserva la validación de cuenta y acceso.

## Enviar aunque el saldo esté por actualizar

Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, Control Flow Statements

```diff
-      guard canChangeLedger, !bankCatalogState.showingCachedBanks else {
+      guard canDisplay(), !sync.resetting, !sync.resetPending else {
```

Se intenta enviar la foto sin esperar el catálogo de saldos. CloudKit
verifica remotamente la familia y la cuenta antes de escribir.

## Ajustar la miniatura

Ruta: Alcancia/FamilyBankPortrait.swift · Guía Swift, Control Flow Statements

Si el primer JPEG supera el límite de tamaño, se prueba una compresión
mayor sin cambiar las dimensiones máximas ni el formato.

## Prueba en dispositivos

Actualizar ambos iPhone. En el miembro, abrir Perfil y Sincronización.
Cuando la app indique que la foto coincide con iCloud, actualizar la
sincronización del administrador y comparar la tarjeta de Xavier.
