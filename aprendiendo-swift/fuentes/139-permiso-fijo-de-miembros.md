# 139 · Permiso fijo de los miembros

## Cambios solicitados y aplicados

Se retiró el panel que permitía cambiar el permiso de los miembros.
La app conserva la invitación aceptada y restaura el permiso privado
de solo lectura cuando la cuenta propietaria revisa su familia.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilySharingStore.swift  Verifica y corrige el permiso
    FamilyAccessView.swift    Gestiona invitaciones dentro de la app
```

## Mapa de archivos

El almacén comprueba al propietario y actualiza la compartición. La vista
conserva las acciones para enviar y cancelar invitaciones en la app.

## Restaurar solo lectura

Ruta: Alcancia/FamilySharingStore.swift · Guía Swift, Control Flow Statements

```swift
for participant in changes {
  participant.role = .privateUser
  participant.permission = .readOnly
}
```

Solo se actualizan miembros aceptados que tenían edición o cotitularidad
en la compartición de la familia. Se comprueba que la aceptación se
conserve. El acceso al buzón de gastos pertenece a otra compartición.

## Retirar las opciones del panel

Ruta: Alcancia/FamilyAccessView.swift · Guía Swift, composición de vistas

```diff
-          Button("Ver o retirar invitaciones") { openSharing() }
```

## Verificación

Abrir la versión nueva en el iPhone administrador y comprobar la familia.
En el iPhone del miembro, recuperar el acceso con la cuenta que ya aceptó.
