# 136 · Mesada semanal por alcancía

## Cambios solicitados y aplicados

El administrador puede establecer el monto y el día semanal. La mesada
sugiere una fecha editable para metas nuevas y genera un recordatorio
local para el miembro, sin crear un depósito.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilyBank.swift                   Configuración de mesada
    FamilyBankPendingChange.swift       Aplica el cambio pendiente
    FamilyBankCatalog.swift            Verifica y guarda en CloudKit
    FamilyBankCatalogView.swift        Edita monto y día
    SavingsGoalWorkspace.swift          Lee el monto por alcancía
    CreateGoalExampleView.swift        Sugiere una fecha editable
    LocalMovementWorkspaceView.swift   Conecta catálogo y recordatorio
    FamilySystemNotifications.swift    Programa el aviso en iOS
```

## Mapa de archivos

El detalle guarda el monto y el día en la cola existente. El formulario
de metas consulta el monto de la alcancía. El iPhone del miembro usa la
configuración confirmada para programar un recordatorio semanal.

## Sugerir una fecha

Ruta: Alcancia/CreateGoalExampleView.swift · Guía Swift, nombres descriptivos

```swift
let weeks = (target + weekly - 1) / weekly
return Calendar.current.date(byAdding: .weekOfYear, value: weeks, to: startDate)
```

Los importes están en centavos. La suma permite redondear hacia arriba
sin decimales. Una vez editada la fecha, el formulario conserva esa elección.

## Programar el aviso

Ruta: Alcancia/FamilySystemNotifications.swift · Guía Swift, nombres descriptivos

```swift
let date = DateComponents(hour: 9, minute: 0, weekday: weekday)
let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
```

El identificador por cuenta y familia permite reemplazar el recordatorio
si cambia el día. Se exige permiso para mostrar avisos.

## Verificación

Comprobar desde ambos roles que $1,000 con una mesada de $300 sugiera
cuatro semanas. Editar la fecha y conservarla al cambiar el importe.
Sincronizar el iPhone del miembro y verificar el aviso del día elegido.
