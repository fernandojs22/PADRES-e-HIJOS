# Ajustes de familia y perfil

## Cambios solicitados y aplicados

Se ajustó la presentación del nombre familiar al recuperar acceso, el foco inicial y la rueda de año durante el registro, la versión visible en Release, el enlace familiar del miembro y el indicador al retirar un miembro. La aplicación completa de las solicitudes queda pendiente de verificación y de implementación en las demás pantallas.

Quedan pendientes la recuperación de género, año y conceptos después de reinstalar, la configuración y recuperación de montos rápidos, el diagnóstico y mejora de la reconstrucción de alcancías, y la revisión de foco en todos los formularios y de la rueda en el modo sencillo.

## Estructura visual del proyecto Xcode

```text
Alcancia/FamilyAccessView.swift              Selección de familia
Alcancia/FamilyOnboardingView.swift           Perfil inicial y año
Alcancia/ProfileExampleView.swift             Perfil de ambos roles
Alcancia/HomeDashboardView.swift              Inicio infantil
Alcancia/FamilyMemberCodesView.swift          Administración de miembros
Alcancia/Classic/                            Diseño sencillo del administrador
AlcanciaTests/                                Pruebas de la aplicación
```

## Cambios

Ruta: Alcancia/FamilyAccessView.swift · style-guides/swift.md: nombres claros y presentación accesible

La familia muestra su nombre como título y conserva el rol y la referencia en el detalle.

```diff
- title: Text(family.isOwner ? "Mi familia · Administrador" : "Familia invitada · Miembro"),
+ title: Text(verbatim: name.flatMap { $0.isEmpty ? nil : $0 } ?? AppLanguage.text("Familia")),
```

Ruta: Alcancia/FamilyOnboardingView.swift · style-guides/swift.md: estado explícito

El primer campo recibe el foco en el registro y la rueda de año cierra el teclado en ambos diseños.

```diff
+ @FocusState private var focusedField: ProfileInput?
+ .onAppear { focusedField = isOwner ? .familyName : .nickname }
+ UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
```

Ruta: Alcancia/ProfileExampleView.swift · style-guides/swift.md: condiciones explícitas

El acceso para administrar familia se conserva en el perfil del administrador.

```diff
- if let familyManagement {
+ if role == .administrator, let familyManagement {
```

Ruta: Alcancia/FamilyMemberCodesView.swift y Alcancia/Classic/ClassicFamilyMemberCodesView.swift · style-guides/swift.md: estados claros

Durante la retirada se presenta el indicador compartido de espera en los dos diseños del administrador.

```diff
+ @State private var removingMember = false
+ .overlay { if removingMember { FamilyActionProgress("Retirando miembro…") } }
```

Ruta: Alcancia/HomeDashboardView.swift y Alcancia/Classic/ClassicHomeView.swift · style-guides/swift.md: configuración explícita

La etiqueta de compilación se presenta únicamente en Debug.

```diff
+ #if DEBUG
  Text(verbatim: buildVersion)
+ #endif
```

## Verificación y límites

Las compilaciones Debug y Release terminaron correctamente después de los últimos ajustes. Los cambios de persistencia y reconstrucción requieren pruebas específicas entre cuentas y reinstalación antes de considerarse terminados.
