# Pruebas locales de avisos y Cotitular

## Cambios solicitados y aplicados

Se añadieron pruebas para preferencias y deduplicación de notificaciones,
familia inactiva y validación básica de movimientos de Cotitular. La
validación real entre cuentas de CloudKit continúa pendiente.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/              Proyecto y esquema de pruebas
Alcancia/
  FamilySystemNotifications.swift  Preferencias y avisos nativos
  FamilyBankCatalog.swift          Contribuciones del miembro
AlcanciaTests/
  NotificationAndContributionTests.swift  Pruebas nuevas
```

## Preferencias de notificaciones

Ruta: AlcanciaTests/NotificationAndContributionTests.swift

```swift
var preferences = FamilyNotificationPreferences()
preferences.set(false, for: .memberExpense)
let restored = try JSONDecoder().decode(
  FamilyNotificationPreferences.self, from: JSONEncoder().encode(preferences))
XCTAssertFalse(restored.allows(.memberExpense))
XCTAssertTrue(restored.allows(.depositReceived))
```

La prueba comprueba que desactivar un aviso sobreviva a la codificación y
que los demás tipos conserven su preferencia.

## Duplicados y sesión

Ruta: AlcanciaTests/NotificationAndContributionTests.swift

Las pruebas usan identificadores temporales. Comprueban que un aviso
desactivado se registre una sola vez y que una familia inactiva no
registre el aviso. No se solicita permiso para mostrar notificaciones.

## Contribuciones de Cotitular

Ruta: AlcanciaTests/NotificationAndContributionTests.swift

La validación local acepta importes positivos y negativos dentro del
rango y rechaza cero, importes excesivos y conceptos vacíos o demasiado
largos. La guía Swift favorece nombres descriptivos para identificar qué
regla se comprueba.

## Pruebas entre dispositivos

Ruta: README.md

Para verificar la revocación concurrente y la entrega real de banners se
necesitan dos cuentas de iCloud y una familia de prueba. Los resultados
locales no confirman la entrega remota.
