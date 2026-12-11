# Cotitulares y eliminación de metas

## Cambios solicitados y aplicados

Cotitular permite depositar en la alcancía propia y depositar o gastar en compartidas autorizadas. El administrador puede borrar metas de miembros y conservar los gastos ya registrados.

## Estructura visual del proyecto Xcode

Ruta: Alcancia.xcodeproj

```text
Alcancia/
|-- FamilyMemberCodesView.swift       Activa y desactiva Cotitular
|-- FamilySharingStore.swift          Guarda y revoca el permiso por integrante
|-- FamilyBankCatalog.swift           Valida y confirma solicitudes en iCloud
|-- FamilyBankCatalogView.swift       Presenta acciones y almacena pendientes
|-- FamilyBankPendingChange.swift     Identifica cada operación de la cola
|-- FamilyLedgerSync.swift            Sincroniza el historial anterior
|-- LocalMovementLedger.swift         Confirma aportes del esquema anterior
|-- PiggyBankDetailView.swift         Abre el formulario de esa alcancía
|-- FamilyBank.swift                  Quita metas y conserva movimientos
|-- LocalMovementWorkspaceView.swift  Dirige el borrado al almacén correcto
|-- LocalSavingsGoals.swift           Conserva la marca de meta eliminada
|-- CreateGoalExampleView.swift       Elimina una meta activa desde Editar
`-- GoalDetailExampleView.swift       Elimina una meta completada
```

## Mapa de archivos del proyecto

Las vistas exponen las acciones. El catálogo y el historial anterior validan las solicitudes. El almacén de metas impide que una meta eliminada reaparezca.

## Guardar y revocar el permiso

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, Control Flow Statements

```swift
if enabled {
  grants[key] = grants[key] ?? UUID().uuidString
} else {
  grants.removeValue(forKey: key)
}
```

Cada reactivación genera una concesión nueva. Para confirmar, la app también comprueba la autoría de CloudKit y el acceso de solo lectura al destino.

## Confirmar un cargo o aporte

Ruta: Alcancia/FamilyBankCatalog.swift · Guía Swift, Control Flow Statements

```swift
try await addMovement(
  id: movement.id, to: bank, amount: movement.amount,
  concept: movement.concept, date: movement.date, fromMember: true)
```

El libro mayor comprueba el saldo vigente y conserva el UUID para evitar duplicados. El esquema anterior usa su propio buzón para los aportes personales.

## Eliminar una meta

Ruta: Alcancia/FamilyBank.swift · Guía Swift, Control Flow Statements

```diff
 case .delete:
   guard !madeByMember else { throw Failure.invalidAccess }
   guard let index else { return false }
-  guard !goals[index].completed else { throw Failure.invalidBank }
   goals.remove(at: index)
```

La marca de borrado se sincroniza y conserva el gasto anterior. El README detalla la verificación de permisos, movimientos y metas entre dos iPhone.
