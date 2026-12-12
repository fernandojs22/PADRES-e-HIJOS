# Guardar la foto y volver a Inicio

## Cambios solicitados y aplicados

La foto de una alcancía compartida se elige, se previsualiza y se guarda desde su propio formulario. Tras confirmar iCloud, la app vuelve a Inicio. Guardar accesos, guardar la foto de perfil y agregar un concepto de depósito cierran su pantalla al terminar.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyBankCatalogView.swift  Formulario de foto y salida al guardar
|-- FamilyBankCatalog.swift      Valida y guarda la foto en iCloud
|-- HomeView.swift              Selecciona Inicio al cerrar el detalle
|-- MemberProfilePhoto.swift    Comparte el selector y la insignia de cámara
|-- ProfileExampleView.swift     Regresa después de guardar la foto de perfil
`-- DepositConceptPicker.swift  Regresa al guardar un concepto
```

## Mapa de archivos

El formulario mantiene una selección provisional hasta que iCloud confirma el guardado. La foto usa su registro privado y conserva la comprobación de autoría. El administrador puede guardarla en una alcancía sin destinatarios activos. Los participantes autorizados la reciben por la vía habitual de CloudKit.

## Guardar y cerrar el formulario

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, nombres descriptivos y guardas

```swift
private func savePhoto() async {
  guard let draft, !saving else { return }
  saving = true
  error = nil
  defer { saving = false }
  do {
    try await save(draft)
  } catch {
    self.error = error.localizedDescription
  }
}
```

El botón se bloquea durante el guardado. Si falla, se conserva la selección para reintentar. Al completarse, el callback cierra primero el formulario y luego el detalle, y selecciona Inicio.

## Regresar tras guardar accesos

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, nombres descriptivos

```diff
-        status = "Accesos guardados."
+        onSaved()
```

Se revisaron también los flujos de depósitos, gastos, metas, correcciones, invitaciones y ajustes de alcancía. Los formularios que muestran una confirmación de éxito regresan al pulsar Entendido. Las acciones de lista conservan su contexto para seguir gestionando elementos.

## Comprobación

Abrir una alcancía compartida, elegir una foto y pulsar Guardar foto. Inicio debe mostrar la tarjeta actualizada y el miembro autorizado debe verla al sincronizar.
