# Tarjetas de alcancías del mismo tamaño

## Qué se pidió

En la pestaña Alcancías del iPhone, las tarjetas con meta salían más altas que las demás. Se pidió que todas midan igual y que las que no tienen meta lo digan.

## Qué se hizo

- DreamBankRow muestra la meta en una línea bajo el saldo, con su barra.
- Sin meta, escribe «Sin metas definidas» y guarda el sitio de la barra.
- La etiqueta Personal va en la línea del nombre. Si no cabe, queda solo su icono.
- La tarjeta de iPad usa el mismo texto.

## Lo que se aprende

- Una vista transparente con altura fija (Color.clear) reserva espacio para que dos tarjetas midan igual aunque una tenga menos contenido.
- ViewThatFits elige la primera distribución que cabe en el ancho disponible.

## Cómo se comprobó

Pruebas en ambos simuladores sin fallos, compilación Release y captura en modo oscuro con datos ficticios.
