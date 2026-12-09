# 125 · Consultar ambos roles sin conexión

## Cambios solicitados y aplicados

La captura mostraba que la app seguía llevando a Recuperar acceso al
abrirse sin internet. La primera versión de la copia local cubría al
miembro. El administrador también puede consultar los saldos descargados.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
|-- Alcancia/
|   |-- FamilyAccessView.swift       Selecciona Inicio o la vista de consulta
|   |-- FamilyBankCatalogView.swift  Presenta las tarjetas de saldo
|   `-- FamilyBankCache.swift        Lee la copia por cuenta, familia y rol
```

## Mapa de archivos del proyecto

FamilyAccessView decide si la sesión recordada puede mostrar datos.
FamilyBankCatalogView aporta la tarjeta del catálogo. FamilyBankCache
devuelve el catálogo guardado del administrador o la alcancía del miembro.

## Abrir la copia correspondiente al rol

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, Control Flow Statements

```diff
-        if protectsSession, let cachedPersonalBank {
-          savedMemberHome(for: cachedPersonalBank)
+        if protectsSession, let savedHome {
+          savedFamilyHome(banks: savedHome.banks, isOwner: savedHome.selection.isOwner)
```

Se consulta la copia del rol recordado. Si falta la copia o la identidad
guardada, la app pide recuperar el acceso por internet.

## Guardar la identidad de ambos roles

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, Control Flow Statements

```diff
-      if !family.isOwner, let token = FileManager.default.ubiquityIdentityToken {
+      if let token = FileManager.default.ubiquityIdentityToken {
```

La app registra la identidad local al abrir una sesión confirmada y la
compara antes de mostrar la copia. CloudKit sigue verificando el acceso remoto.

## Reutilizar la tarjeta del catálogo

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, Access Level

```diff
-  private struct FamilyBankVisualCard: View {
+  struct FamilyBankVisualCard: View {
```

La tarjeta muestra el saldo a partir de los movimientos guardados.

## Prueba de aceptación

Abrir la versión nueva con internet hasta ver las alcancías. Apagar
Wi-Fi y datos móviles, cerrar la app y abrirla de nuevo. Comprobar
los saldos y la etiqueta Últimos datos guardados. Repetir para ambos
roles y comprobar la recuperación al reconectar.
