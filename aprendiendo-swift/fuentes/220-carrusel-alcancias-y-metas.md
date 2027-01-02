# Carrusel en Alcancías y Metas

## Qué se pidió

Que las pestañas Alcancías y Metas no crezcan hacia abajo: cuatro alcancías a la vista, dos metas en progreso y dos completadas, y el resto deslizando de lado.

## Qué se hizo

- Se creó DreamPager en Design/DreamCards.swift. Recibe una lista, cuántas caben por página y cómo dibujar cada página. El Inicio ahora usa la misma pieza.
- Alcancías usa páginas de cuatro. Con más de cuatro, los botones de agregar e invitaciones quedan debajo.
- Metas usa páginas de dos para las metas en progreso y para las completadas.
- Las completadas se ordenan por la fecha del gasto que las completó.
- La etiqueta Personal baja de línea cuando la tarjeta es angosta.

## Lo que se aprende

- containerRelativeFrame da a cada página el ancho de la pantalla menos un margen. Ese margen deja ver el borde de la siguiente.
- scrollTargetBehavior(.viewAligned) hace que el deslizamiento se detenga en una página completa.
- ViewThatFits prueba varias distribuciones y usa la primera que cabe.

## Cómo se comprobó

Pruebas en los simuladores iPhone - Hijo e iPad - Padre sin fallos, compilación Release y capturas con datos ficticios. El gesto de deslizar no se probó a mano.
