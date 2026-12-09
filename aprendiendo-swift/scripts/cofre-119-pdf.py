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


p('118 · Eliminar metas y actualizar fotos', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('El administrador puede eliminar metas activas del catálogo. Si una foto cambia durante su envío, la app intenta enviar la selección más reciente.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- FamilyBank.swift                 Conserva las metas eliminadas
    |-- SavingsGoalWorkspace.swift       Expone la eliminación
    |-- LocalMovementWorkspaceView.swift Comprueba el rol y envía la foto
    `-- CreateGoalExampleView.swift       Confirma la eliminación''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/FamilyBank.swift · Alcancia/LocalMovementWorkspaceView.swift · Alcancia/CreateGoalExampleView.swift', 'Ruta')
p('El administrador elimina una meta activa. Una marca impide que una solicitud antigua la vuelva a crear.')
p('Protección de la meta eliminada', 'Heading2')
p('Alcancia/FamilyBank.swift · Guía Swift, Control Flow Statements', 'Ruta')
excerpt('FamilyBank.swift', '      case .delete:', '        deletedGoalIDs = deleted')
p('La eliminación conserva el identificador para reconocer reintentos posteriores.')
SimpleDocTemplate('aprendiendo-swift/118-eliminar-metas-y-fotos.pdf',topMargin=42,bottomMargin=47,leftMargin=49,rightMargin=49).build(story,onFirstPage=footer,onLaterPages=footer)
