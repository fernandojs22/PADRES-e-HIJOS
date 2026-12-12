# Campos y acciones de movimientos

## Cambios solicitados y aplicados

Los formularios de depósito y gasto muestran el importe con texto y espacio
más grandes. En el gasto, «Concepto» identifica el campo con la misma
jerarquía. El detalle del movimiento usa botones amplios. Editar tiene
fondo blanco y Anular usa el coral de Anotar un gasto. El README documenta
la prueba de Cotitular en Release.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- AddMoneyView.swift         Formulario de depósito
|-- RegisterExpenseView.swift  Formulario de gasto
|-- MovementDetailView.swift   Datos y acciones del movimiento
`-- HomeView.swift              Estilo compartido de las acciones principales
```

## Mapa de archivos

Los formularios ajustan la tipografía de los campos. El detalle reutiliza
el estilo del Inicio para obtener el mismo tamaño, espaciado y respuesta al
pulsar. El estilo acepta el color del texto para conservar la legibilidad
sobre el botón blanco.

### Campos del formulario

Ruta: Alcancia/RegisterExpenseView.swift · Guía Swift, modificadores en líneas separadas

```diff
-        TextField("Descripción", text: $expenseDescription)
+        TextField("Concepto", text: $expenseDescription)
+          .font(.title2.weight(.semibold))
+          .padding(.vertical, 6)
```

Ruta: Alcancia/AddMoneyView.swift · Guía Swift, modificadores en líneas separadas

```diff
+          .font(.title2.weight(.semibold))
+          .padding(.vertical, 6)
           .keyboardType(.numberPad)
+          .accessibilityHint("Escribe el importe en unidades enteras.")
```

`title2` respeta el tamaño de texto configurado en iOS. El título del campo
sirve de marcador visible y la indicación de VoiceOver aclara que el
importe se escribe en unidades enteras. El teclado conserva el filtro de dígitos.

### Acciones del detalle

Ruta: Alcancia/MovementDetailView.swift · Guía Swift, reutilización de un estilo con argumentos descriptivos

```diff
           Button("Editar movimiento", systemImage: "pencil") { showingEdit = true }
+            .buttonStyle(PrimaryActionButtonStyle(color: .white, labelColor: Palette.ink))
+            .listRowBackground(Color.clear)
```

El botón coral conserva el rol destructivo y la confirmación existente.
El historial del miembro sigue siendo de consulta. El estilo compartido
usa blanco como color de texto por defecto para las acciones existentes.

## Verificación

Revisar los campos vacíos y con datos, y los botones en un movimiento
editable. La prueba de Cotitular entre dos cuentas está descrita en el
README y queda pendiente de ejecución.
