# Volver a Inicio desde Metas

## Cambios solicitados y aplicados

El miembro podía abrir Metas y después quedarse en esa pantalla al tocar Inicio. Cada pestaña conserva su identidad y el reinicio se aplica a su pila de navegación.

## Estructura visual del proyecto Xcode

```text
Alcancia/
`-- HomeView.swift  Presenta las pestañas de cada rol y controla sus pilas
```

## Mapa de archivos

El cambio se aplica en la vista compartida por Debug y Release. La barra usa los mismos destinos y cada destino contiene su propia pila.

Ruta: Alcancia/HomeView.swift · Guía Swift, funciones con propósito definido

```swift
private func tabRoot<Content: View>(@ViewBuilder content: () -> Content) -> some View {
  ZStack {
    NavigationStack(root: content)
      .id(navigationID)
  }
}
```

El identificador cambia dentro del contenedor de la pestaña. SwiftUI puede volver a la raíz de la pila sin reemplazar el elemento que selecciona Inicio o Metas.

## Comprobación

Como miembro, tocar Metas, abrir una meta y tocar Inicio. Debe mostrarse el Inicio del miembro. Tocar Metas otra vez debe abrir su lista principal.
