# Selector de alcancías para cotitular

## Cambios solicitados y aplicados

Los enlaces de Poner dinero y Anotar un gasto conservan sus botones de color
y ocultan el chevrón. Para un cotitular, ambos formularios abiertos desde
Inicio permiten elegir la alcancía propia o una compartida autorizada.
La revisión de seguridad se mantuvo separada de estos ajustes de interfaz.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBankCatalogView.swift  Construye los destinos y enlaces reales
|-- HomeView.swift               Presenta las acciones de Inicio
|-- AddMoneyView.swift           Selecciona el destino de un depósito
`-- RegisterExpenseView.swift    Selecciona el destino de un gasto
```

## Mapa de archivos

El catálogo aporta los destinos disponibles de la sesión y los ordena para
el cotitular. Los formularios usan esos destinos en el menú de alcancías.
Inicio conserva un acceso al gasto propio cuando el miembro no es cotitular.
En el detalle de una alcancía el formulario sigue abierto para ese destino.

### Enlaces y destinos

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, modificadores en líneas separadas

```diff
           } label: {
             MovementActionLabel.deposit
           }
+          .navigationLinkIndicatorVisibility(.hidden)
           .disabled(deposits.isEmpty || !canAccess())
```

La configuración afecta solo al indicador de navegación. El enlace
conserva la apertura del formulario, también cuando se activa con VoiceOver.

Ruta: Alcancia/RegisterExpenseView.swift · Guía Swift, modificadores en líneas separadas

```diff
             ForEach(destinations) { destination in
               Text(destination.name).tag(destination.id)
             }
           }
+          .pickerStyle(.menu)
```

La selección guarda el identificador de la alcancía. Al completar el
formulario, la operación usa ese destino y las validaciones existentes.
El formulario de depósito usa el mismo tipo de menú. La lista de gasto
desde Inicio se ofrece al administrador o al miembro con Cotitular.

## Verificación

La ronda anterior de Cotitular fue aceptada por el creador. Para comprobar
el ajuste visual, abrir los dos formularios desde Inicio como cotitular,
seleccionar la compartida y volver a elegir la propia. Verificar también
que los botones de Inicio y del detalle de alcancía se vean sin chevrón.
