# Organización del perfil del administrador

## Cambios solicitados y aplicados

Cerrar sesión vuelve a Bienvenida sin esperar la comprobación en curso. El botón queda encima de Borrar datos de la familia. Administrar familia reúne los nombres de alcancías y los permisos por miembro, oculta el acceso de diagnóstico de gastos para el administrador y coloca el cierre de la familia antes de Ver demostración.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- FamilyAccessView.swift           Gestiona salida y opciones de familia
|-- LocalMovementWorkspaceView.swift  Ordena el perfil y sus acciones
|-- ProfileExampleView.swift         Muestra los datos debajo del avatar
|-- FamilyOnboardingView.swift       Guarda género y fecha localmente
|-- FamilyMemberCodesView.swift      Reúne alcancías, cotitular y códigos
`-- FamilyBankNameView.swift         Reutiliza el editor de nombre
```

## Mapa de archivos

Los datos del administrador aparecen arriba. El nombre de la alcancía de cada miembro queda antes de Cotitular y usa el mismo editor existente. El nombre de saludo se sigue guardando en el iPhone.

## Cerrar sesión sin esperar iCloud

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, guardas y control de flujo

```diff
-      guard !protectsSession else { return }
       if let selectedFamily, !selectedFamily.isOwner {
+        guard !protectsSession else { return }
         exitRequest = selectedFamily
       } else {
         returnToWelcome()
```

La salida del administrador limpia la sesión local e invalida la comprobación anterior. El miembro sigue pasando por el control de PIN.

## Elegir la alcancía correcta

Ruta: Alcancia/FamilyMemberCodesView.swift · Guía Swift, nombres descriptivos

```swift
let key = FamilyBankCatalog.memberKey(member.id, familyID: family.familyID)
```

La alcancía se busca por la identidad del miembro en esta familia. Así, editar el nombre desde su ficha reutiliza la misma operación de sincronización que usaba el perfil anterior.

## Comprobación

Abrir el perfil del administrador, revisar el orden de las opciones y editar una alcancía desde su miembro. Confirmar el cierre de sesión y comprobar que vuelve a Bienvenida.
