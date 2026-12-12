# Filtros, orden y pestañas

## Cambios solicitados y aplicados

En el administrador, Metas abre en Todas. La alcancía propia va primero en Inicio y Alcancías. La pantalla Alcancías agrega un filtro que agrupa las de miembros y las compartidas. Las pestañas vuelven a su pantalla principal al seleccionarlas y permiten sincronizar deslizando hacia abajo.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- HomeView.swift                    Selecciona y reinicia pestañas
|-- SavingsGoalsView.swift            Filtra metas y muestra su alcancía
|-- CreateGoalExampleView.swift       Pide un destino desde Todas
|-- FamilyBankCatalogView.swift       Ordena las tarjetas y filtra por tipo
`-- LocalMovementWorkspaceView.swift  Conecta la sincronización manual
```

## Mapa de archivos

Inicio, Alcancías y Metas reutilizan la misma sincronización manual de la sesión. Cada selección reinicia la navegación de las pestañas para volver a su pantalla principal.

## Ver todas las metas

Ruta: Alcancia/SavingsGoalsView.swift · Guía Swift, valores opcionales y nombres descriptivos

```diff
-  @State private var selectedBank = "Xavier"
+  @State private var selectedBank: String?
```

La selección vacía representa Todas. La lista combina las metas de las alcancías autorizadas. Si se crea una meta desde esa vista, el formulario pide un destino.

## Volver a la raíz de una pestaña

Ruta: Alcancia/HomeView.swift · Guía Swift, nombres descriptivos

```swift
private func openTab(_ destination: Destination) {
  navigationID = UUID()
  selectedTab = destination
}
```

El identificador cambia al tocar una pestaña. Cada pila queda asociada al nuevo identificador y se reconstruye desde su pantalla principal.

## Comprobación

En administrador, comprobar el orden de las tarjetas y cambiar entre Todas, De miembros y Compartidas. Abrir una meta o alcancía y tocar la pestaña para regresar. Deslizar hacia abajo desde las pantallas principales disponibles en cada rol.
