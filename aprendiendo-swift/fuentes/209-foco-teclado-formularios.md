# Foco y teclado en los formularios

## Cambios solicitados y aplicados

Los formularios del diseño infantil y del modo sencillo enfocan el primer campo disponible y muestran el teclado correspondiente. Se conserva la navegación manual con VoiceOver y se facilita cerrar el teclado numérico.

## Estructura visual del proyecto Xcode

```text
Alcancia/
  Design/FormKeyboard.swift      Foco inicial y acción Listo
  Design/MovementFormParts.swift Campo de importe compartido
  Design/DreamPage.swift         Campo protegido de PIN
  FamilyOnboardingView.swift     Secuencia de campos del registro
  AddMoneyView.swift             Depósito y selección de alcancía
  Classic/                       Formularios del modo sencillo
AlcanciaTests/                   Pruebas automatizadas de regresión
```

## Comportamiento

Ruta: Alcancia/Design/FormKeyboard.swift · style-guides/swift.md · reutilización de comportamiento compartido

El modificador solicita el foco una vez al entrar y espera a que el campo esté disponible. Respeta VoiceOver. El teclado numérico y el decimal muestran «Listo» para cerrar el teclado.

```swift
.focused($focused)
.initialFormFocus(when: initialFocus) { focused = true }
.formKeyboardDone(when: focused && (type == .numberPad || type == .decimalPad)) {
  focused = false
}
```

Ruta: Alcancia/FamilyInvitationEmailView.swift y Alcancia/Classic/ClassicFamilyInvitationEmailView.swift · style-guides/swift.md · opciones explícitas del campo

La invitación usa teclado de correo, sin mayúscula automática. El formulario de ingreso usa el teclado de URL para el código o enlace.

```diff
- .keyboardType(.emailAddress)
- .textInputAutocapitalization(.never)
+ .formKeyboard(
+   .emailAddress, capitalization: .never,
+   initialFocus: !store.isBusy && invitationURL == nil)
```

Ruta: Alcancia/Design/MovementFormParts.swift, Alcancia/AddMoneyView.swift y Alcancia/RegisterExpenseView.swift · style-guides/swift.md · controles reutilizados

El importe recibe foco cuando hay una alcancía seleccionada. Los formularios de metas y alcancías empiezan por el nombre. El registro permite avanzar de nombre de familia a apodo. PIN y mesada usan teclado numérico, y la edición de un movimiento admite separador decimal.

## Verificación

Debug y Release compilaron. Pasaron 36 pruebas de Xcode y 13 de autorización. La aparición del teclado de software y el desplazamiento del foco se comprueban visualmente en iPhone y iPad.

El README incluye el recorrido para comprobar visualmente el foco, el teclado, VoiceOver y «Listo» en ambos diseños.
