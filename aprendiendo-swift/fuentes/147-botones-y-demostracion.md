# Botones principales y demostración en Debug

## Cambios solicitados y aplicados

Agregar concepto usa el mismo estilo visual que Poner dinero. Los formularios principales comparten ese tratamiento. Administrar familia ofrece un enlace a los roles de demostración desde la sesión del administrador.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- HomeView.swift                   Define colores y estilo reutilizable
|-- DepositConceptPicker.swift       Destaca Agregar concepto
|-- AddMoneyView.swift               Completa el depósito
|-- RegisterExpenseView.swift        Completa el gasto en coral
|-- EditMovementExampleView.swift    Guarda cambios de un movimiento
|-- CreateGoalExampleView.swift      Guarda la meta
|-- GoalDetailExampleView.swift      Completa la meta
|-- CreatePiggyBankView.swift        Completa el alta de la alcancía
|-- FamilyBankNameView.swift         Guarda el nombre de la alcancía
|-- FamilyBankCatalogView.swift      Guarda los accesos
|-- FamilyMemberCodesView.swift     Activa o cambia el PIN
|-- FamilyInvitationEmailView.swift  Prepara y comparte la invitación
|-- FamilyOnboardingView.swift       Usa el estilo común en el registro
|-- FamilyAccessView.swift           Añade el enlace de demostración
`-- RoleSelectionView.swift          Presenta y cierra la demostración
```

## Mapa de archivos

El estilo común diferencia las acciones principales de enlaces de consulta y acciones destructivas. Los formularios conservan su validación. Una presentación cerrable aísla de la sesión real las pantallas de ejemplo.

## Estilo de Agregar concepto

Ruta: Alcancia/DepositConceptPicker.swift · Guía Swift, etiquetas y modificadores

```diff
-        Button("Agregar concepto") {
+        Button {
           guard canAdd else { return }
           save(concepts + [name])
           draft = ""
+        } label: {
+          Label("Agregar concepto", systemImage: "plus")
         }
+        .buttonStyle(PrimaryActionButtonStyle())
+        .listRowBackground(Color.clear)
```

El estilo azul atenúa la acción mientras el campo sea inválido. Los gastos conservan el coral.

## Acceder a la demostración

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, control de flujo

```diff
-        Section {
-          Button("Volver a la bienvenida", action: onExit)
+        if membership.isOwner {
+          Section {
+            Button("Ver demostración") { showingDemo = true }
+          }
         }
```

La hoja abre los datos de ejemplo y excluye las dependencias de la sesión familiar. Cerrar la hoja devuelve a Administrar familia. Cerrar sesión sigue disponible en Mi perfil.
