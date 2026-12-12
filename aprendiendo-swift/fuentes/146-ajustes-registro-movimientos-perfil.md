# Ajustes de registro, alcancías y perfiles

## Cambios solicitados y aplicados

- General. El registro y la elección de avatar usan los colores de Inicio, con una acción de cierre más clara.
- Administrador. Los formularios de depósito y gasto tienen accesos independientes. El retiro de un miembro puede iniciar durante una consulta de fondo. El perfil permite personalizar conceptos de depósito, dejando fija Mesada semanal.
- Miembros. Inicio reúne los movimientos propios y los de las compartidas autorizadas. El historial abierto desde una alcancía muestra únicamente esa alcancía.
- Ambos perfiles. La fototeca se abre al tocar el avatar. Inicio mantiene el conteo de pendientes y concentra los errores técnicos en Sincronización.
- Movimientos y metas. Editar concepto o fecha conserva el movimiento. Anular o modificar el importe usa una corrección. La fecha sugerida tiene en cuenta el saldo y las mesadas.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyOnboardingView.swift        Diseña el registro y la elección de avatar
|-- FamilyBankCatalogView.swift       Separa botones y da prioridad al retiro
|-- FamilyBank.swift                  Distingue metadatos de cambios de importe
|-- FamilyBankPendingChange.swift     Conserva el ID de las ediciones en cola
|-- FamilyBankCatalog.swift           Guarda las ediciones confirmadas
|-- LocalMovementLedger.swift         Actualiza metadatos en el historial legado
|-- FamilyLedgerSync.swift            Publica revisiones del historial legado
|-- MovementDetailView.swift          Abre edición y confirmación de anulación
|-- EditMovementExampleView.swift     Captura concepto, fecha e importe
|-- MovementWorkspace.swift           Conecta el detalle con el historial
|-- LocalMovementWorkspaceView.swift  Conecta operaciones y preferencias
|-- DepositConceptPicker.swift        Guarda y muestra conceptos del administrador
|-- AddMoneyView.swift                Usa Mesada semanal como valor por defecto
|-- SavingsGoal.swift                 Calcula la sugerencia con el saldo actual
|-- SavingsGoalWorkspace.swift        Proporciona el saldo y la mesada
|-- CreateGoalExampleView.swift        Sugiere una fecha y respeta la elección
|-- PiggyBankGoalsSection.swift       Consulta metas en el detalle
|-- SharedPiggyBankExampleView.swift   Separa acciones en la vista de ejemplo
|-- HomeView.swift                    Muestra la actividad autorizada
|-- ProfileExampleView.swift          Sitúa la fototeca en la foto
`-- MemberProfilePhoto.swift           Selecciona y guarda la imagen
```

## Mapa de archivos

Los formularios reutilizan los destinos y las listas de las sesiones confirmadas. El catálogo aplica las ediciones con el mismo identificador de solicitud al reintentar. En el legado, el emisor y el receptor verifican que importe, autoría y demás campos del movimiento se conserven al sincronizar una revisión.

## Editar el movimiento

Ruta: Alcancia/FamilyBank.swift · Guía Swift, control de flujo

```diff
+        if replacement == UInt(abs(original.amount)) {
+          movements[index].concept = concept
+          movements[index].date = date ?? original.date
+          var handled = handledMovementEdits ?? []
+          handled.insert(reversalID)
+          handledMovementEdits = handled
+          return
+        }
```

Solo los nuevos importes requieren un reemplazo. La fecha escrita en el formulario se usa como fecha del reemplazo cuando se ha cambiado.

## Calcular la fecha deseada

Ruta: Alcancia/SavingsGoal.swift · Guía Swift, funciones y guard

```swift
let remaining = max(0, target - max(0, balance))
let weeks = remaining == 0 ? 0 : (remaining - 1) / weekly + 1
return calendar.date(byAdding: .weekOfYear, value: weeks,
                     to: calendar.startOfDay(for: now))
```

Al editar como administrador se mantiene la fecha guardada al abrir. Se puede aplicar la sugerencia con un botón y se recalcula si cambia el importe, salvo que se haya elegido una fecha manual.

## Verificación

Las pruebas locales cubren el número de movimientos, la edición sin afectar el saldo, la réplica del historial anterior y la fecha con saldo parcial o suficiente. Los conceptos personalizados se guardan por cuenta y familia en este iPhone.
