# Línea base de rendimiento

## Cambios solicitados y aplicados

Se guardó en Xcode una referencia de la prueba de cálculo del saldo para
comparar sus próximas mediciones en el mismo simulador y equipo.

## Estructura visual del proyecto Xcode

```text
Alcancia.xcodeproj/
  xcshareddata/xcbaselines/   Referencia compartida de rendimiento
AlcanciaTests/
  AlcanciaTests.swift         Prueba que calcula el saldo de 1.000 movimientos
```

## Referencia guardada

Ruta: Alcancia.xcodeproj/xcshareddata/xcbaselines/B00000000000000000000003.xcbaseline/3A01EBE4-FB04-45E8-ADC7-6F6D5C2F1D21.plist

```xml
<key>baselineAverage</key>
<real>0.002098</real>
```

Xcode usa este promedio, expresado en segundos, para comparar el tiempo
de la prueba. El resultado depende del hardware, el simulador y la carga
del equipo. La referencia es específica del destino medido.

## Repetir la prueba

Ruta: AlcanciaTests/AlcanciaTests.swift

Selecciona el simulador iPhone 17 en Xcode y ejecuta la prueba de
rendimiento. Pulsa el indicador junto a `measure` para consultar la
comparación. El promedio no representa el tiempo total de inicio de la app.
