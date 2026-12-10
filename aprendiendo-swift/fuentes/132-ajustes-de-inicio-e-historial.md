# 132 · Ajustes de Inicio e historial

## Cambios solicitados y aplicados

Inicio reúne movimientos de todas las fuentes autorizadas. Se retiraron
los accesos duplicados a Metas y la lista de movimientos en el detalle
de la alcancía. El miembro puede abrir cada alcancía desde su carrusel.
El administrador ve un saludo por hora y el avatar correspondiente a
cada alcancía personal en el historial.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    HomeView.swift                    Saludo y actividad reciente
    FamilyBankCatalogView.swift       Carrusel y detalle de alcancías
    FamilyHistoryView.swift           Avatares del historial
    MovementWorkspace.swift           Datos de cada movimiento
    LocalMovementWorkspaceView.swift  Une catálogo e historial
    FamilySharingStore.swift          Obtiene el nombre de iCloud
    FamilyAccessView.swift            Recupera el nombre de la sesión
```

## Mapa de archivos

Inicio consulta el historial combinado. El catálogo ordena la alcancía
propia primero y muestra las compartidas autorizadas a continuación.
Los movimientos llevan la identidad visual de la alcancía. La sesión
recuerda el primer nombre disponible del administrador.

## Consultar el historial combinado

Ruta: Alcancia/HomeView.swift · Guía Swift, nombres descriptivos

```diff
-        recentMovements(workspace.entries, showBank: true)
+        recentMovements(workspace.historyEntries, showBank: true)
```

La vista usa una sola lista y presenta el mensaje vacío cuando no hay
movimientos. El miembro ve solo la actividad personal en Inicio.

## Ordenar las tarjetas y mostrar el saludo

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, Control Flow Statements

El carrusel reutiliza los enlaces a los detalles. Cuando hay varias tarjetas,
se ve una parte de la siguiente y aparece una indicación de desplazamiento.

Ruta: Alcancia/HomeView.swift · Guía Swift, Control Flow Statements

El saludo usa la hora local. Si iCloud no facilita el nombre, se muestra el
saludo por hora sin nombre. Las filas reales usan la foto correspondiente
o un icono genérico si la foto no está disponible.

## Validación

Compilar para iPhone. En ambos roles, verificar Inicio con y sin actividad,
el acceso al detalle desde las tarjetas y el acceso al historial completo.
Como administrador, comparar los avatares en movimientos de dos alcancías.
