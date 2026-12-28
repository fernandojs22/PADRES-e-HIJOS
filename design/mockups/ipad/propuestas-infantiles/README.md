# Propuestas infantiles para iPad

Segunda ronda de propuestas para iPad. Parte del flujo actual de la app y toma
como inspiración las imágenes de `NUEVO DISENO MAS INFANTIL/`. Son maquetas
aprobadas el 27 de diciembre de 2026, no capturas de la app. Los nombres, saldos y fechas
son ficticios. Las propuestas anteriores se conservan sin cambios.

- [Galería](index.html) con las 20 pantallas.
- [Resumen del administrador](resumen-administrador.png) y
  [resumen del miembro](resumen-miembro.png).

## Idea de diseño

- **Un paisaje común:** cielo, colinas y árboles aparecen en ambos roles. En el
  miembro ocupan más espacio. En el administrador dejan sitio a los datos.
- **Personajes propios:** el cofre, la alcancía verde y los avatares de animales
  que ya usa la app. No se copió ningún personaje de las referencias.
- **La meta es un camino:** el avatar avanza según el dinero disponible.
- **Ver antes de guardar:** los formularios muestran cuánto dinero quedará.
- **Dibujo y palabra juntos:** cada opción lleva imagen y texto. Los movimientos
  usan signo además de color.

## Qué sería nuevo en la app

Aprobado e implementado en la versión 1.8.6 (11):

- Elegir un dibujo para cada meta. Necesita guardar y sincronizar un dato nuevo.
- Dibujos por concepto en los movimientos.
- Botones de importe rápido y de conceptos frecuentes al anotar un gasto.
- Resumen de metas en Inicio del administrador.
- Plan de ahorro dividido por semanas.
- Nombre, gasto y saldo restante en la pantalla de meta completada.

Los permisos no cambian. El miembro de las maquetas no es Cotitular.

## Falta por diseñar en este estilo

Recuperar acceso, perfil inicial, editar meta, detalle del movimiento, familia
y miembros, invitaciones, notificaciones, sincronización y PIN. También la
versión vertical de las demás pantallas.

## Generar las imágenes

Requiere macOS, Python 3 y Google Chrome. Los recursos ya están en
`fuente/recursos/`; `fuente/exportar_recursos.swift` permite recrearlos.

```sh
python3 fuente/generar.py            # todas
python3 fuente/generar.py 02-inicio  # solo algunas
```
