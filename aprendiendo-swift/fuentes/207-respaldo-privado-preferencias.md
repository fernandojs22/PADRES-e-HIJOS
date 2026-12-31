# Respaldo privado de preferencias

## Cambios solicitados y aplicados

El género, el año de nacimiento y los conceptos se recuperan con la misma cuenta y familia. La app guarda los cambios sin conexión y reintenta con la sesión activa.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  FamilyPreferenceSync.swift     Respaldo privado y conciliación de preferencias
  FamilyAccessView.swift         Inicio y reintento durante la sesión familiar
  FamilyOnboardingView.swift     Registro y edición del perfil
  DepositConceptPicker.swift     Consulta y edición de conceptos de depósito
  Classic/                       Formularios equivalentes del modo sencillo
AlcanciaTests/
  FamilyPreferenceSyncTests.swift Persistencia sin conexión y separación local
```

## Persistencia y conflictos

Ruta: Alcancia/FamilyPreferenceSync.swift · style-guides/swift.md · nombres de dominio y responsabilidades delimitadas

El respaldo privado se separa por cuenta, familia y rol. Gana la edición más reciente de cada campo, con un desempate estable. La lista de conceptos es un campo y puede quedar vacía. CloudKit rechaza escrituras sobre una versión antigua y la app vuelve a leer en el próximo intento.

```swift
let remote = try (record["preferences"] as? Data).map {
  try JSONDecoder().decode(Preferences.self, from: $0)
} ?? Preferences()

var merged = try read(key).merged(with: remote)
```

La migración rellena campos ausentes. Las ediciones se guardan primero en el dispositivo y deben llegar a iCloud antes de desinstalar.

## Integración con las pantallas

Ruta: Alcancia/FamilyOnboardingView.swift y Alcancia/Classic/ClassicFamilyOnboardingView.swift · style-guides/swift.md · estado de edición explícito

Los formularios restauran los valores y guardan solo los campos editados.

```diff
- try profile.save(at: key)
+ try FamilyPreferenceSync.shared.saveProfile(
+   at: key, gender: gender, birthDate: birthEdited ? birthDate : nil)
```

Ruta: Alcancia/DepositConceptPicker.swift y Alcancia/Classic/ClassicDepositConceptPicker.swift · style-guides/swift.md · lógica común para ambos diseños

Ambos diseños consultan la misma lista. «Mesada semanal» sigue fijo.

```diff
- saved = try? JSONEncoder().encode(concepts)
+ try FamilyPreferenceSync.shared.saveConcepts(concepts, profileKey: profileKey)
```

Ruta: Alcancia/FamilyAccessView.swift · style-guides/swift.md · alcance explícito de la tarea

Al dejar la familia se cancela la tarea de respaldo.

## Verificación

Debug y Release compilaron. Pasaron 34 pruebas de Xcode, incluida la nueva prueba de persistencia sin conexión, y 13 de autorización.

Queda pendiente validar una reinstalación con cuentas de iCloud y desplegar el esquema a Production antes de distribuir en TestFlight. El README incluye la prueba de reconexión y reinstalación.
