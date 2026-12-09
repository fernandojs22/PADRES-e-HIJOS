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


p('119 · Navegación y guardado confirmado', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('Al eliminar una meta, la confirmación permanece visible y la aplicación vuelve a la pantalla anterior. Los formularios regresan después de confirmar iCloud y la actualización del catálogo continúa en segundo plano.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- GoalDetailExampleView.swift       Conserva el editor durante la eliminación
    |-- CreateGoalExampleView.swift       Cierra y confirma la eliminación
    |-- FamilyBankCatalog.swift           Devuelve la alcancía confirmada
    |-- FamilyBankCatalogView.swift       Actualiza la tarjeta guardada
    |-- LocalMovementWorkspaceView.swift  Actualiza las metas confirmadas
    |-- AddMoneyView.swift                Cierra el depósito confirmado
    `-- RegisterExpenseView.swift         Cierra el gasto confirmado''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/GoalDetailExampleView.swift · Alcancia/CreateGoalExampleView.swift', 'Ruta')
p('El editor conserva los datos de la meta hasta cerrar su confirmación. Luego el detalle vuelve a la lista.')
p('Alcancia/FamilyBankCatalog.swift · Alcancia/FamilyBankCatalogView.swift · Alcancia/LocalMovementWorkspaceView.swift', 'Ruta')
p('CloudKit devuelve la alcancía guardada. La interfaz la aplica directamente y programa la consulta general después.')
p('Aplicar la alcancía confirmada', 'Heading2')
p('Alcancia/FamilyBankCatalogView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
code(['          await state.refresh(catalog, isActive: canAccess)'], '-')
code(['          if canAccess() { state.addConfirmed(updated) }',
      '          Task { await state.refresh(catalog, isActive: canAccess) }'], '+')
p('La actualización completa ya no retiene el formulario. Las solicitudes del miembro siguen indicando que esperan confirmación del administrador.')
SimpleDocTemplate('aprendiendo-swift/119-navegacion-y-guardado.pdf',topMargin=42,bottomMargin=47,leftMargin=49,rightMargin=49).build(story,onFirstPage=footer,onLaterPages=footer)
