# Sincronizar en Inicio y gestionar accesos

## Cambios solicitados y aplicados

Ambos roles pueden deslizar hacia abajo en Inicio para consultar cambios y enviar pendientes. El administrador decide desde el detalle de una alcancía compartida qué integrantes confirmados tienen acceso.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- HomeView.swift                   Agrega el gesto en la pantalla de Inicio
|-- LocalMovementWorkspaceView.swift Conecta el gesto con la sincronización
|-- FamilyBankCatalogView.swift      Lista los miembros y permite seleccionarlos
`-- FamilyBankCatalog.swift          Verifica y guarda cambios en CloudKit
```

## Mapa de archivos del proyecto

Inicio invoca la comprobación manual. El editor muestra las asignaciones verificadas por el catálogo, que actualiza la compartición privada de esa alcancía y sus enlaces.

## Conectar la actualización

Ruta: Alcancia/HomeView.swift · Guía Swift, control de flujo

```diff
+    if let refresh {
+      dashboard.refreshable { await refresh() }
+    } else {
+      dashboard
+    }
```

SwiftUI mantiene visible el indicador mientras espera la función asíncrona. La sesión confirmada pasa la misma función que usa Comprobar ahora.

## Guardar un cambio de acceso

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, conjuntos y control de flujo

```swift
let removed = previous.subtracting(selected)
let current = readOnlyRecipients(in: share)
let added = selected.subtracting(previous).subtracting(current)
```

La diferencia se calcula con respecto a lo que se mostró al abrir el editor. CloudKit confirma el cambio de participantes en la compartición de solo lectura. El catálogo actualiza los enlaces después y corrige los obsoletos al sincronizar. Los movimientos y el acceso a las demás alcancías se conservan.

## Verificación entre dos iPhone

Guardar una selección en el administrador y deslizar hacia abajo en Inicio del miembro. Comprobar la aparición y la retirada de la tarjeta y volver a intentar sin duplicar cambios pendientes.
