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


p('117 · Estado de guardado', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('Los formularios indican el guardado y bloquean nuevas pulsaciones durante el proceso y la confirmación. La eliminación de metas y la foto entre dispositivos siguen pendientes.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- AddMoneyView.swift          Guarda depósitos
    |-- RegisterExpenseView.swift   Envía gastos
    `-- CreateGoalExampleView.swift Guarda metas''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/AddMoneyView.swift · Alcancia/RegisterExpenseView.swift · Alcancia/CreateGoalExampleView.swift', 'Ruta')
p('Cada formulario muestra el progreso y mantiene el identificador de la solicitud.')
p('Cambio de estado del botón', 'Heading2')
p('Alcancia/CreateGoalExampleView.swift · Guía Swift, Control Flow Statements', 'Ruta')
code(['    guard let draft, !saving else { return }'], '-')
code(['    guard let draft, !saving, !showingSummary else { return }'], '+')
p('La comprobación bloquea otra pulsación durante el guardado o mientras se presenta la confirmación.')
SimpleDocTemplate('aprendiendo-swift/117-estado-de-guardado.pdf',topMargin=42,bottomMargin=47,leftMargin=49,rightMargin=49).build(story,onFirstPage=footer,onLaterPages=footer)
