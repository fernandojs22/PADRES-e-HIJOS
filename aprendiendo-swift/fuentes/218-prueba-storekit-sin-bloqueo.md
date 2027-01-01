# Prueba de StoreKit sin bloquear la familia

## Objetivo

Comprobar los productos de Apple desde el perfil del administrador sin
interrumpir el acceso a las familias existentes. La beta usa una hora de
prueba y muestra el precio localizado de Apple para el desbloqueo.

## Mapa de archivos

```text
Alcancia/AdministratorPurchaseView.swift        Pantalla voluntaria de prueba
Alcancia/AdministratorPurchaseStore.swift       Productos y transacciones
Alcancia/ProfileExampleView.swift               Enlace del perfil infantil
Alcancia/Classic/ClassicProfileExampleView.swift Enlace del perfil sencillo
Alcancia.xcodeproj/project.pbxproj               Compilación 1.0.0 (3)
```

## Cambios principales

Ruta: Alcancia/AdministratorPurchaseView.swift · style-guides/swift.md

```diff
+ Mostrar prueba de una hora, estado, compra y restauración.
+ Mantener el acceso a la familia aunque StoreKit no responda.
```

El acceso de prueba se muestra en Debug o cuando el recibo identifica el
entorno sandbox. Antes de publicar, validar su detección en TestFlight y
retirarlo o sustituirlo por el flujo definitivo. Una hora de sandbox se
calcula a partir de la fecha de la transacción; la ficha de Apple usa un nombre sin duración para evitar confusiones.

## Prueba en iPhone

Instalar la beta sin borrar la app. Entrar como administrador y abrir Mi
perfil > Prueba de StoreKit. Confirmar que ambos productos se cargan; iniciar
la prueba y esperar una hora, comprar el desbloqueo y restaurarlo. TestFlight
utiliza el sandbox y no realiza cargos reales. Documentar cada resultado y
verificar que la familia sigue accesible ante errores o al vencer la prueba.
