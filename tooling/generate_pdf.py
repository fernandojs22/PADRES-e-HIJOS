"""Genera un informe PDF desde Markdown sencillo."""

import argparse
from pathlib import Path
import re
from xml.sax.saxutils import escape

from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.platypus import Image, Paragraph, SimpleDocTemplate, Spacer


def inline(text):
    """Da formato a negritas y código dentro del texto."""
    parts = re.split(r'(`[^`]+`|\*\*[^*]+\*\*)', text)
    for index, part in enumerate(parts):
        if part.startswith('`') and part.endswith('`'):
            parts[index] = f'<font name="Courier">{escape(part[1:-1])}</font>'
        elif part.startswith('**') and part.endswith('**'):
            parts[index] = f'<b>{escape(part[2:-2])}</b>'
        else:
            parts[index] = escape(part)
    return ''.join(parts)


def make_styles():
    styles = getSampleStyleSheet()
    styles['Title'].textColor = colors.HexColor('#192866')
    styles['Heading2'].textColor = colors.HexColor('#192866')
    styles['BodyText'].spaceAfter = 7
    styles.add(ParagraphStyle(
        'Source', fontSize=8, leading=11, textColor=colors.HexColor('#46546b'),
        spaceAfter=5, keepWithNext=True,
    ))
    styles.add(ParagraphStyle('CodeLine', fontName='Courier', fontSize=7.5, leading=10))
    return styles


def code_line(line, kind):
    shown = escape(line.expandtabs(2)).replace(' ', '&#160;') or '&#160;'
    if kind == 'diff':
        if line.startswith(('-', '+')) and not line.startswith(('--- ', '+++ ')):
            color = '#a02530' if line.startswith('-') else '#146b36'
            if line.startswith('-'):
                shown = f'<strike>{shown}</strike>'
            shown = f'<font color="{color}">{shown}</font>'
    return shown


def read_story(source, styles):
    """Convierte encabezados, párrafos, listas simples, código e imágenes."""
    story = []
    paragraph = []
    fence = None

    def flush_paragraph():
        if paragraph:
            story.append(Paragraph(inline(' '.join(paragraph)), styles['BodyText']))
            paragraph.clear()

    for number, line in enumerate(source.read_text(encoding='utf-8').splitlines(), 1):
        if fence is not None:
            if line.strip() == '```':
                fence = None
                story.append(Spacer(1, 7))
            else:
                story.append(Paragraph(code_line(line, fence), styles['CodeLine']))
            continue

        if line.startswith('```'):
            flush_paragraph()
            fence = line[3:].strip()
        elif not line.strip():
            flush_paragraph()
        elif line.startswith(('### ', '## ', '# ')):
            flush_paragraph()
            heading, title = line.split(' ', 1)
            style = {'#': 'Title', '##': 'Heading2', '###': 'Heading3'}[heading]
            story.append(Paragraph(inline(title), styles[style]))
        elif line.startswith('Ruta: '):
            flush_paragraph()
            story.append(Paragraph(inline(line[6:]), styles['Source']))
        elif line.startswith('- '):
            flush_paragraph()
            story.append(Paragraph(inline(line[2:]), styles['BodyText'], bulletText='•'))
        elif match := re.fullmatch(r'!\[([^\]]*)\]\((.+)\)', line):
            flush_paragraph()
            caption, image_path = match.groups()
            image = Image(str(source.parent / image_path))
            scale = min(460 / image.imageWidth, 430 / image.imageHeight, 1)
            image.drawWidth = image.imageWidth * scale
            image.drawHeight = image.imageHeight * scale
            story.append(image)
            if caption:
                story.append(Paragraph(inline(caption), styles['BodyText']))
        else:
            paragraph.append(line.strip())

    if fence is not None:
        raise ValueError(f'Bloque de código sin cerrar cerca de la línea {number}.')
    flush_paragraph()
    if not story:
        raise ValueError('El informe está vacío.')
    return story


def draw_page(canvas, document):
    width, height = document.pagesize
    canvas.setFillColor(colors.white)
    canvas.rect(0, 0, width, height, fill=1, stroke=0)
    canvas.setFillColor(colors.black)
    canvas.setFont('Helvetica', 8)
    canvas.drawString(49, 31, 'Cofre de Sueños · Aprendiendo Swift')
    canvas.drawRightString(width - 49, 31, str(document.page))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path, help='Informe Markdown')
    parser.add_argument('output', type=Path, help='Ruta del PDF de salida')
    args = parser.parse_args()
    try:
        if args.source.resolve() == args.output.resolve():
            raise ValueError('El archivo de salida debe ser distinto del Markdown.')
        story = read_story(args.source, make_styles())
        args.output.parent.mkdir(parents=True, exist_ok=True)
        document = SimpleDocTemplate(
            str(args.output), title=args.source.stem,
            topMargin=42, bottomMargin=47, leftMargin=49, rightMargin=49,
        )
        document.build(story, onFirstPage=draw_page, onLaterPages=draw_page)
    except (OSError, ValueError) as error:
        parser.exit(1, f'No se pudo generar el PDF: {error}\n')
    print(args.output)


if __name__ == '__main__':
    main()
