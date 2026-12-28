# Pantallas pendientes y un iPad más lleno

## Cambios solicitados y aplicados

El creador vio que las propuestas de iPad dejaban mucho espacio vacío. Pidió rellenarlas, centrando o agrandando un poco, y llevar las pantallas pendientes a la app en Debug y Release.

- **Aplicado:** recuperar acceso, invitaciones, crear alcancía, movimiento y su edición, familia, miembros, permisos y PIN, notificaciones y sincronización usan el diseño infantil en iPhone y iPad.
- **Aplicado:** en iPad hay paisajes grandes, letra un poco mayor y dos columnas en horizontal. Las hojas usan una página alta en iOS 18 o posterior.
- **No cambiado:** permisos, sincronización, datos ni cálculos. La mesada y los conceptos de depósito conservan su diseño.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  Design/
    DreamPage.swift              Base de una o dos columnas (nuevo)
    DreamScreen.swift            Permite desactivar el botón de volver
  MovementDetailView.swift       Detalle del movimiento
  EditMovementExampleView.swift  Corrección de un movimiento
  CreatePiggyBankView.swift      Nueva alcancía compartida
  FamilyAccessView.swift         Acceso, familia e invitaciones
  MemberExitPINView.swift        Cerrar sesión con PIN
  FamilyMemberCodesView.swift    Miembros, permisos y PIN
  FamilySystemNotifications.swift  Avisos
  FamilyLedgerSyncView.swift     Sincronización
```

## Mapa de funciones

- **DreamPage:** decide cuántas columnas caben y pone la cabecera de paisaje.
- **DreamEntryPage:** paisaje a un lado y acciones al otro, para entrar o salir.
- **DreamRow y DreamToggleRow:** filas con un dibujo, un título y un detalle.
- **DreamPINField:** cuatro cuadros sobre el teclado numérico del sistema.

## Cómo decide la distribución

Ruta: Alcancia/Design/DreamPage.swift · style-guides/swift.md: vistas pequeñas y nombres claros

La vista mide su propio ancho. Así funciona igual en una pantalla completa y dentro de una hoja. El teclado reduce el alto visible, por eso se suma antes de decidir: la distribución no salta mientras se escribe.

```swift
let wide = geometry.size.width >= 600 && !typeSize.isAccessibilitySize
let fullHeight = geometry.size.height + geometry.safeAreaInsets.bottom
let columns = wide && geometry.size.width > fullHeight * 0.9
```

Con texto muy grande se usa siempre una sola columna, para que nada quede apretado.

## Comprobaciones

- Pruebas de Xcode: 33 sin fallos en iPad - Padre y 33 sin fallos en iPhone - Hijo.
- Autorización: 13 pruebas sin fallos.
- Compilaciones: Debug y Release correctas.
- Tamaño: el paquete comprimido creció cerca de 150 KB. Las imágenes no cambiaron.
- Pendiente: validar en dispositivos el PIN de salida, unirse a una familia, VoiceOver y la multitarea del iPad.
