# 133 · Carrusel, avisos y retiro de miembros

## Cambios solicitados y aplicados

Las tarjetas del miembro usan el mismo diseño y mantienen el saldo en
una línea. Metas usa el icono de objetivo en ambos roles. Los avisos
identifican la alcancía y, cuando corresponde, la meta. El administrador
puede retirar al miembro desde el detalle de su alcancía personal.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj
  Alcancia/
    FamilyBankCatalogView.swift       Tarjetas y retiro de miembros
    HomeView.swift                    Icono de Metas
    FamilySystemNotifications.swift   Contenido del aviso
    LocalMovementWorkspaceView.swift  Identifica la alcancía y la meta
```

## Mapa de archivos

El catálogo presenta las tarjetas e identifica al titular por su cuenta.
La vista principal define el icono de Metas. El espacio de movimientos
prepara el texto de los eventos confirmados para iOS.

## Mantener el saldo en una línea

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, modificadores

```diff
-            .font(.largeTitle.bold()).minimumScaleFactor(0.7)
+            .font(.largeTitle.bold())
+            .lineLimit(1)
+            .minimumScaleFactor(0.35)
+            .layoutPriority(1)
```

El saldo se reduce según el ancho disponible. Ambas tarjetas reservan el
mismo espacio para el icono y la etiqueta.

## Identificar el aviso

Ruta: Alcancia/FamilySystemNotifications.swift · Guía Swift, nombres descriptivos

El título es genérico. El cuerpo muestra el nombre de la alcancía y,
cuando corresponde, el de la meta. iOS determina si muestra la vista previa.

## Retirar a un miembro desde su alcancía

Ruta: Alcancia/FamilyBankCatalogView.swift · Guía Swift, Control Flow Statements

El botón de retiro exige confirmación y se muestra únicamente en el
detalle de una alcancía cuyo titular es un miembro confirmado. El proceso
existente revoca acceso y elimina la alcancía personal.

## Validación

Compilar en Xcode y probar saldos grandes, un aviso nuevo y el diálogo
de retiro con una cuenta de prueba.
