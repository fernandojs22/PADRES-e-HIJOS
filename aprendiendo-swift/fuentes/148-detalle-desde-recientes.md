# Detalle desde movimientos recientes

## Cambios solicitados y aplicados

Cada movimiento reciente de Inicio abre su detalle al tocar la fila con flecha. El detalle identifica el movimiento que ya tiene un reverso y conserva las acciones del administrador en los movimientos vigentes.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- HomeView.swift            Agrega navegación a los movimientos recientes
|-- FamilyHistoryView.swift   Reutiliza el destino del historial familiar
`-- MovementDetailView.swift  Presenta el estado y las acciones autorizadas
```

## Mapa de archivos

Inicio y el historial familiar crean el detalle a partir de la misma entrada. El detalle verifica el rol y busca un reverso para el mismo identificador dentro de la alcancía.

## Abrir el detalle desde Inicio

Ruta: Alcancia/HomeView.swift · Guía Swift, composición de vistas

```diff
-        MovementRow(
+        NavigationLink {
+          MovementDetailView(entry: entry)
+            .environment(\.movementWorkspace, workspace)
+        } label: {
+          // La fila y su flecha comparten un área de toque.
+        }
```

El miembro puede consultar el detalle de los movimientos que ya ve en Inicio. El administrador puede editar o anular un movimiento vigente.

## Explicar el estado del movimiento

Ruta: Alcancia/MovementDetailView.swift · Guía Swift, control de flujo

```diff
+      } else if isReversed {
+        Section {
+          Label("Movimiento compensado", systemImage: "arrow.uturn.backward.circle")
+          Text("Este movimiento ya tiene un reverso. Si hay un reemplazo, puedes abrirlo desde el historial.")
+            .font(.footnote)
+            .foregroundStyle(.secondary)
+        }
```

Se comprobó en el iPhone el caso que dio origen al cambio. El historial mostraba tanto el original ya compensado como un gasto vigente con las dos acciones disponibles.
