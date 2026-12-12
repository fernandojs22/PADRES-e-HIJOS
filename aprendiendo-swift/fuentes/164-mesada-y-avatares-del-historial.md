# Mesada y avatares del historial

## Cambios solicitados y aplicados

Sugerir la mesada en su día, reservar la creación de metas para su pestaña y mostrar en los movimientos la foto de la alcancía correspondiente en ambos roles.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- AddMoneyView.swift                 Sugiere el importe de la mesada
|-- FamilyBankCatalogView.swift        Entrega la mesada de cada destino
|-- HomeView.swift                     Muestra una meta existente en Inicio
|-- MovementWorkspace.swift            Describe el avatar de un movimiento
|-- LocalMovementWorkspaceView.swift  Asocia fotos de alcancías autorizadas
`-- FamilyHistoryView.swift            Dibuja la foto o el símbolo
```

## Mapa de archivos

El formulario compara el día de la fecha elegida con el día de mesada de la alcancía. En el historial, los movimientos personales usan la foto de su titular. Las compartidas usan la miniatura confirmada en CloudKit o su símbolo.

## Sugerir el importe

Ruta: Alcancia/AddMoneyView.swift · Guía Swift, guardas y nombres descriptivos

```swift
guard concept == DepositConcepts.weekly, let allowance, allowance.isValid,
  allowance.amount.isMultiple(of: 100),
  Calendar.current.component(.weekday, from: date) == allowance.weekday
else { return "" }
return String(allowance.amount / 100)
```

La sugerencia solo cambia mientras el usuario no haya editado el importe. El formulario conserva las unidades enteras.

## Mostrar el avatar compartido

Ruta: Alcancia/FamilyHistoryView.swift · Guía Swift, reutilización de vistas

```diff
-        Image(systemName: "sun.max.fill")
+        SharedPiggyBankAvatar(
+          symbol: stored?.bankSymbol ?? "sun.max.fill", photo: stored?.portrait, size: 44)
```

Se verificó la compilación de la vista compartida. La prueba visual en los iPhone debe cubrir un miembro sin metas, su historial personal y un movimiento de una alcancía compartida con foto.
