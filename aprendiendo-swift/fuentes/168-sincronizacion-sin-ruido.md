# Sincronización sin ruido visual

## Cambios solicitados y aplicados

Inicio conserva el saldo y los movimientos disponibles durante la
sincronización. Al guardar un gasto, el miembro vuelve atrás y ve una
confirmación breve. Un reloj marca el movimiento mientras espera confirmación.
El administrador ve los avisos rutinarios durante 2.5 segundos. Los detalles
permanecen en **Mi perfil > Sincronización**.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- LocalMovementWorkspaceView.swift  Coordina los avisos y el historial
|-- LocalMovementLedger.swift         Distingue gastos locales sin confirmar
|-- MovementWorkspace.swift           Transporta el estado de cada movimiento
|-- AddMoneyView.swift                Emite la confirmación de un depósito
|-- RegisterExpenseView.swift         Emite la confirmación de un gasto
|-- HomeView.swift                    Muestra el aviso y la actividad reciente
|-- FamilyHistoryView.swift           Muestra el reloj junto a cada importe
|-- FamilyBankCatalogView.swift       Presenta las alcancías disponibles
`-- FamilyLedgerSyncView.swift        Presenta la cola y sus incidencias
```

## Mapa de archivos

Los formularios informan de un guardado exitoso al espacio del rol, que
presenta la confirmación al regresar. El catálogo sigue proporcionando
los datos locales. El espacio de movimientos prepara las filas para
Inicio y el historial. El perfil mantiene el estado técnico y las
acciones para revisar o descartar cambios rechazados.

### Confirmación de un gasto

Ruta: Alcancia/RegisterExpenseView.swift · Guía Swift, argumentos multilínea

```diff
       } else {
+        let destination = destinations.first { $0.id == selectedMember }
+        showReceipt?(.init(
+          id: requestID, bankName: destinationName, bankID: destination?.id ?? bankID,
+          isExpense: true))
         dismiss()
       }
```

El formulario entrega el recibo después de guardar el gasto. El recibo
identifica el movimiento y la alcancía. Guardar en este iPhone permite volver
a la vista anterior antes de que iCloud confirme el movimiento.

### Identificar un movimiento pendiente

Ruta: Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, argumentos multilínea

```diff
-            bankSymbol: bank.symbol)
+            bankSymbol: bank.symbol,
+            isPending: pendingBankIDs.contains(bank.id) && !confirmedIDs.contains(movement.id))
```

Se muestra el reloj cuando hay cambios en la cola de esa alcancía y el
identificador del movimiento falta en su historial confirmado. En el
historial anterior al catálogo se usa la confirmación que guarda el
libro mayor local.

Ruta: Alcancia/HomeView.swift · Guía Swift, tipos y propiedades con nombres descriptivos

```swift
struct PendingMovementIcon: View {
  var body: some View {
    Image(systemName: "clock")
      .font(.caption)
      .foregroundStyle(.secondary)
      .accessibilityLabel("Pendiente de sincronizar")
  }
}
```

Inicio y el historial reutilizan el mismo icono con una descripción para
VoiceOver. El vencimiento del aviso usa una tarea ligada al identificador
del recibo, mientras la etiqueta de cada fila se deriva del historial.

## Verificación

Debug y Release compilaron para iPhone. La prueba entre cuentas queda pendiente.
En el iPhone del miembro, anota un
gasto sin conexión en la alcancía personal. Al volver a Inicio, comprueba el
saldo local, la confirmación breve y el reloj. Restablece Internet y verifica
que el movimiento aparezca una sola vez en ambos historiales y que entonces
desaparezca el reloj. En el administrador, comprueba que el aviso se oculte
a los 2.5 segundos y que la cola siga disponible si aún hay cambios.
