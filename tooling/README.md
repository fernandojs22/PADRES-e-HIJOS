# Herramientas para generar y revisar PDF

Para revisar el borrador de inglés y detectar posibles textos que aún no están
en el catálogo, ejecuta `python3 tooling/audit_localization.py`. La lista es
orientativa: los mensajes dinámicos, notificaciones y errores requieren una
revisión adicional. El catálogo activo contiene español e inglés; el borrador
se conserva como apoyo para la auditoría.

## Cambios solicitados y aplicados

El proyecto ahora usa un generador común y un archivo Markdown por informe.
El segundo comando convierte un PDF en imágenes para revisarlo página por
página. Los scripts históricos quedan como referencia de los informes anteriores.

## Estructura visual del proyecto Xcode

Ruta: Alcancia.xcodeproj

```text
Alcancia.xcodeproj  Proyecto de Xcode ajeno a la generación de PDF
```

## Mapa de archivos

- `tooling/generate_pdf.py` convierte Markdown en PDF y aplica los estilos.
- `tooling/render_pdf.py` crea un PNG por página para revisar la maquetación.
- `tooling/requirements.txt` lista las dependencias de Python.
- `aprendiendo-swift/fuentes/` guarda el Markdown de los informes técnicos.

## Instalar las dependencias

Abre Terminal en la raíz del repositorio. Ejecuta estos comandos una vez.
El entorno se guarda en tu carpeta personal, fuera del proyecto.

```sh
python3 -m venv "$HOME/.venvs/cofre-tooling"
source "$HOME/.venvs/cofre-tooling/bin/activate"
python -m pip install -r tooling/requirements.txt
```

En otra ventana de Terminal vuelve a ejecutar el comando `source`.

## Generar un PDF

Ruta: tooling/generate_pdf.py

Después del script indica la ruta del Markdown y la del PDF de salida.
Puedes generar este manual con el siguiente comando.

```sh
python tooling/generate_pdf.py tooling/README.md \
  aprendiendo-swift/126-manual-tooling-pdf.pdf
```

Para generar el informe de ejemplo, cambia las rutas.

```sh
python tooling/generate_pdf.py \
  aprendiendo-swift/fuentes/125-consulta-sin-conexion-ambos-roles.md \
  /tmp/125-consulta-sin-conexion-ambos-roles.pdf
```

## Preparar otro informe

Copia el Markdown de ejemplo con un nombre nuevo. Conserva la interpretación
del cambio, el árbol de Xcode, el mapa de archivos y la prueba de aceptación.
Antes de cada fragmento escribe una línea `Ruta:` con la ruta y la regla
de la guía de estilo. El generador le aplica un tamaño de letra menor.

Usa un bloque delimitado por tres acentos graves seguido de `diff` para
mostrar cambios sobre código existente. El generador tacha en rojo las
líneas con prefijo menos y colorea en verde las líneas con prefijo más.

```diff
- texto anterior
+ texto nuevo
```

Para archivos o bloques totalmente nuevos, usa `swift`, `json`, `python`
o `text` tras los tres acentos. Esos bloques se muestran en negro.
También admite encabezados, párrafos, viñetas simples, negritas y código
en línea. Para incluir una captura, usa `![Descripción](ruta.png)`.
La ruta de la imagen es relativa al Markdown.

## Revisar un PDF

Ruta: tooling/render_pdf.py

Pasa el PDF y el directorio de salida. Abre los PNG en Vista Previa para
comprobar que el texto y los cambios de color se lean correctamente.

```sh
python tooling/render_pdf.py \
  aprendiendo-swift/126-manual-tooling-pdf.pdf /tmp/cofre-revision
open /tmp/cofre-revision
```

## Volver a generar las propuestas iPad del miembro

El generador usa Pillow, incluido en las dependencias anteriores, y las
fuentes Arial de macOS. Lee los dos avatares de
`design/mockups/ipad/miembro/recursos/` y las ilustraciones compartidas de
`design/mockups/ipad/assets/`. Cada pantalla se guarda como PNG individual.
Para revisar el resultado antes de reemplazar las propuestas del repositorio,
indica otra carpeta de salida.

```sh
python tooling/render_ipad_member.py --output /tmp/cofre-ipad-miembro
```

## Verificaciones de Xcode y autorización

Usa `python3 tooling/verify_project.py --help` para elegir compilaciones,
pruebas seleccionadas o suite completa. El manual principal explica los
comandos y la selección del simulador. Los registros y la caché quedan en
la carpeta temporal `cofre-verificaciones`; no incluye resultados de pruebas
entre cuentas reales.
