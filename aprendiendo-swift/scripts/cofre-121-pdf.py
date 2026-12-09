from pathlib import Path
from xml.sax.saxutils import escape
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.platypus import Image, PageBreak, Paragraph, Preformatted, SimpleDocTemplate, Spacer, Table

styles = getSampleStyleSheet()
styles.add(ParagraphStyle('Ruta', fontSize=8, leading=11, textColor=colors.HexColor('#46546b'), spaceAfter=5))
styles.add(ParagraphStyle('Codigo', fontName='Courier', fontSize=7.5, leading=10))
styles['Title'].textColor = colors.HexColor('#192866')
styles['Heading2'].textColor = colors.HexColor('#192866')
styles['BodyText'].spaceAfter = 7
story = []

def p(content, style='BodyText'):
    story.append(Paragraph(content, styles[style]))

def code(lines, mark=' '):
    for line in lines:
        value = escape(line).replace(' ', '&#160;') or '&#160;'
        if mark == '+':
            value = f'<font color="#146b36">{value}</font>'
        if mark == '-':
            value = f'<font color="#a02530"><strike>{value}</strike></font>'
        p(value, 'Codigo')
    story.append(Spacer(1, 7))

def excerpt(file, first, last, mark=' '):
    lines = Path('Alcancia', file).read_text().splitlines()
    start = next(index for index, line in enumerate(lines) if first in line)
    end = next(index for index, line in enumerate(lines[start:], start) if last in line)
    code(lines[start:end + 1], mark)

def footer(canvas, doc):
    canvas.setFont('Helvetica', 8)
    canvas.drawString(49, 31, 'Cofre de Sueños · Aprendiendo Swift')
    canvas.drawRightString(548, 31, str(doc.page))


p('120 · Apertura del editor de metas', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('Al tocar Editar meta, la hoja abre el formulario con la meta elegida. Al eliminarla, mantiene la confirmación y vuelve a la lista.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- GoalDetailExampleView.swift  Presenta el editor de la meta elegida
    `-- CreateGoalExampleView.swift  Edita y permite eliminar la meta''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/GoalDetailExampleView.swift · Alcancia/CreateGoalExampleView.swift', 'Ruta')
p('El detalle entrega la meta directamente a la hoja, que conserva los datos mientras se muestra.')
p('Presentación del formulario', 'Heading2')
p('Alcancia/GoalDetailExampleView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
code(['    .sheet(isPresented: $showingEdit, onDismiss: {',
      '      if wasDeleted { dismiss() }',
      '    }) {',
      '      if let goal = editingGoal {'], '-')
code(['    .sheet(item: $editingGoal, onDismiss: {',
      '      if wasDeleted { dismiss() }',
      '    }) { goal in'], '+')
p('SwiftUI presenta la hoja cuando hay una meta seleccionada y pasa esa misma meta al contenido.')
SimpleDocTemplate('aprendiendo-swift/120-apertura-editor-meta.pdf',topMargin=42,bottomMargin=47,leftMargin=49,rightMargin=49).build(story,onFirstPage=footer,onLaterPages=footer)
