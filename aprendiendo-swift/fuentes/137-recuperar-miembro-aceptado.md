# 137 · Recuperar una familia ya aceptada

## Cambios solicitados y aplicados

El administrador veía dos invitaciones aceptadas, mientras que el iPhone
del miembro indicaba que no había una familia disponible. La recuperación
comprueba por separado la membresía privada y el acceso adicional a gastos.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilyAccessView.swift       Reintenta una consulta vacía
    FamilySharingStore.swift     Verifica membresía y permisos
```

## Mapa de archivos

La vista hace un segundo intento breve si la primera recuperación no
devuelve familias. El almacén verifica cuenta, participación privada,
aceptación y permiso de solo lectura antes de mostrar una familia.

## Reconocer una membresía verificada

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, Control Flow Statements

```diff
-        guard try await self.hasRequiredExpenseAccess(for: membership) else {
-          waitingForPermissions = true
-          throw Failure.expenseTrialPending
-        }
+        waitingForPermissions = (try? await self.hasRequiredExpenseAccess(for: membership)) != true
```

Los permisos de gastos se mantienen separados. Si CloudKit omite su campo
de participante actual, se busca una coincidencia exacta con la cuenta
autenticada antes de aplicar las mismas validaciones.

## Validación

En el iPhone del miembro ya aceptado, abrir Recuperar acceso y comprobar
que aparezca su familia. Verificar por separado el acceso a su alcancía.
