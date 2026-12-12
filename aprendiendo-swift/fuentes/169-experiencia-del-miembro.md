# Historial y metas del miembro

## Cambios solicitados y aplicados

El módulo 8 empezó por completar el recorrido del miembro en las pantallas
reales. Desde el historial se abre el detalle de depósitos y gastos propios
o de una alcancía compartida autorizada. Las metas compartidas se identifican
por su alcancía y se presentan en modo consulta.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyHistoryView.swift       Filtra y enlaza los movimientos
|-- MovementDetailView.swift      Muestra el movimiento disponible en la sesión
|-- SavingsGoalsView.swift        Distingue metas personales y compartidas
|-- GoalDetailExampleView.swift   Presenta el progreso y las acciones disponibles
`-- WeeklySavingsExampleView.swift  Explica cuánto ahorrar por semana
```

## Mapa de archivos

El historial abre el detalle para un movimiento real. El detalle consulta
el historial vigente de la misma sesión para mostrar datos y el reloj.
La pestaña **Metas** muestra de cuál alcancía viene cada meta compartida
y usa el mismo detalle y cálculo semanal que las metas personales.

### Abrir un detalle de solo lectura

Ruta: Alcancia/FamilyHistoryView.swift · Guía Swift, argumentos de función

```diff
-                        MovementDetailView(entry: stored)
+                        MovementDetailView(entry: stored, readOnly: readOnly || sharedOnly)
```

Ruta: Alcancia/MovementDetailView.swift · Guía Swift, nombre descriptivo

```diff
-    guard let stored, workspace?.administrator == true else { return false }
+    guard !readOnly, let stored, workspace?.administrator == true else { return false }
```

El detalle solo habilita la corrección si el rol es administrador y el
historial permite editar. Para comprobar que aún se puede consultar el
movimiento, usa su identificador dentro del historial visible. Si se retira
el acceso, el detalle deja de mostrar el movimiento.

### Identificar una meta compartida

Ruta: Alcancia/SavingsGoalsView.swift · Guía Swift, una instrucción por línea

```diff
-        if administrator && selectedBank == nil {
+        if (administrator && selectedBank == nil) || (!administrator && goal.shared) {
           Label(goal.bankName, systemImage: goal.shared ? "person.2.fill" : "tag")
```

El icono y el nombre de la alcancía distinguen la meta compartida de una
personal. El miembro puede abrir su progreso y el ahorro semanal sugerido.

## Verificación

Las pruebas locales cubren gastos, saldo insuficiente, metas y réplica del
historial. Falta recorrer las pantallas con una sesión de miembro confirmada
y validar el reloj y la sincronización entre las dos cuentas.
