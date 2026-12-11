# Cotitular en Inicio y registro inicial

## Cambios solicitados y aplicados

El cotitular puede depositar desde Inicio eligiendo su alcancía o una compartida autorizada. Al retirar el permiso desaparece esa acción. El alta incorpora un perfil inicial y una selección de avatar para ambos roles.

## Estructura visual del proyecto Xcode

```text
Alcancia/
|-- HomeView.swift                   Muestra las acciones en Inicio
|-- FamilyBankCatalogView.swift      Construye el selector según el permiso
|-- FamilyAccessView.swift           Abre el registro al crear o unirse
|-- FamilyOnboardingView.swift       Captura perfil y ofrece cuatro avatares
|-- FamilySharingStore.swift         Guarda el nombre de la familia en iCloud
|-- FamilyBankCatalog.swift          Usa el apodo inicial del administrador
`-- LocalMovementWorkspaceView.swift Envía el apodo del miembro por el buzón
```

## Mapa de archivos del proyecto

Las vistas de Inicio reutilizan el formulario de depósito. El registro usa el acceso ya confirmado para guardar el perfil y cargar la alcancía. Los datos personales de nacimiento y género permanecen en el iPhone.

## Mostrar depósitos con permiso

Ruta: Alcancia/HomeView.swift · Guía Swift, control de flujo

```diff
       if let bankCards { bankCards() }
+      if let bankActions { bankActions() }
```

La vista recibe las acciones disponibles. El catálogo ordena la alcancía propia antes que las compartidas y comprueba el permiso al guardar.

## Proteger y preparar el perfil

Ruta: Alcancia/FamilyOnboardingView.swift · Guía Swift, tipos y funciones

```swift
try JSONEncoder().encode(self).write(
  to: url, options: [.atomic, .completeFileProtection])
```

El archivo se identifica por cuenta, familia y rol. La foto usa el almacenamiento de perfil existente. El apodo del miembro se coloca en la cola que ya sincroniza los cambios de nombre y conserva el mismo UUID al reintentar.

## Prueba entre cuentas

Activa y retira Cotitular, comprueba el selector de Inicio y vuelve a invitar al miembro para revisar el registro y el apodo en ambos iPhone.
