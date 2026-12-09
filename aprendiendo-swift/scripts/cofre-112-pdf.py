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

p('112 · Historial familiar y correcciones', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('Los enlaces de Inicio vuelven a los historiales aprobados. El historial familiar combina '
  'movimientos del catálogo y del almacén anterior, con filtros de alcancía, tipo y período. '
  'El administrador puede editar o anular. El miembro consulta su historial y el de las '
  'alcancías compartidas a las que tiene acceso.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- HomeView.swift                    Enlaza los historiales de cada rol
    |-- FamilyHistoryView.swift           Presenta los movimientos y sus filtros
    |-- PersonalHistoryView.swift         Consulta el historial del miembro
    |-- FamilyBankCatalogView.swift       Enlaza el historial de la alcancía concreta
    |-- MovementDetailView.swift          Presenta los datos y las acciones del administrador
    |-- EditMovementExampleView.swift     Reutiliza el formulario aprobado
    |-- MovementWorkspace.swift           Unifica la lectura del historial
    |-- LocalMovementWorkspaceView.swift  Conecta el historial a la sesión y sus permisos
    |-- LocalMovementLedger.swift         Aplica la corrección en la base local
    `-- FamilyBankCatalog.swift           Guarda la corrección en la alcancía de CloudKit''',
    styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/HomeView.swift · Alcancia/FamilyHistoryView.swift · Alcancia/PersonalHistoryView.swift', 'Ruta')
p('Inicio abre el historial del rol confirmado. El administrador filtra por un identificador '
  'estable de alcancía. El miembro consulta sus movimientos personales.')
p('Alcancia/FamilyBankCatalogView.swift · Alcancia/MovementWorkspace.swift · Alcancia/LocalMovementWorkspaceView.swift', 'Ruta')
p('El detalle de la alcancía abre el historial filtrado. Un espacio de trabajo presenta '
  'datos del catálogo y de la alcancía anterior.')
p('Alcancia/MovementDetailView.swift · Alcancia/EditMovementExampleView.swift · Alcancia/LocalMovementLedger.swift · Alcancia/FamilyBankCatalog.swift', 'Ruta')
p('El formulario aprobado permite editar importe y concepto. Cuando se confirma, el historial '
  'incorpora un reverso y un movimiento de reemplazo. Anular incorpora solo el reverso.')
p('1. Restaurar los destinos', 'Heading2')
p('Alcancia/HomeView.swift · Guía Swift, Control Flow Statements y Braces', 'Ruta')
code(['        if workspace?.personalBankAvailable == false, let bankCatalog {',
      '          bankCatalog()',
      '        } else {',
      '          FamilyHistoryView().environment(\\.movementWorkspace, workspace)',
      '        }'], '-')
code(['        FamilyHistoryView().environment(\\.movementWorkspace, workspace)'], '+')
p('El destino del botón ya no depende del esquema de almacenamiento.')

story.append(PageBreak())
p('2. Mostrar filtros con las alcancías de la familia', 'Heading2')
p('Alcancia/FamilyHistoryView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
excerpt('FamilyHistoryView.swift', '            if let workspace {', '              }', '+')
p('Los nombres vienen de la sesión y cada opción usa el identificador de la alcancía. '
  'El detalle puede fijar una alcancía y mantener los filtros de tipo y período.')
p('3. Conservar el original al editar', 'Heading2')
p('Alcancia/FamilyBankCatalog.swift · Guía Swift, Control Flow Statements y Function Declarations', 'Ruta')
excerpt('FamilyBankCatalog.swift', '      guard bank.balance + changes', '      try await saveBank(bank, in: record)')
p('La corrección calcula el saldo final antes de guardar. CloudKit protege el registro por '
  'versión. SwiftData guarda el reverso y el reemplazo en una transacción local.')
p('Comprobaciones', 'Heading2')
p('Pruebas/LocalMovementLedgerChecks.swift · README.md · AGENTS.md', 'Ruta')
p('Pasaron la compilación y las pruebas locales. En el simulador se abrió el historial desde '
  'Inicio, se filtró por alcancía y se abrió la edición. La prueba de edición verifica '
  'un reverso por movimiento, el saldo final y el rechazo de un segundo ajuste. '
  'La creación de metas para alcancías nuevas conserva la indicación de pendiente.')
capture = Path('design/mockups/fase-1/112-historial-familiar.png')
if capture.is_file():
    story.append(PageBreak())
    p('Historial familiar en el simulador', 'Heading2')
    p('Alcancia/FamilyHistoryView.swift · Datos ficticios', 'Ruta')
    story.append(Image(str(capture), width=153, height=333))
SimpleDocTemplate('aprendiendo-swift/112-historial-familiar-y-correcciones.pdf',
                  leftMargin=48, rightMargin=48, topMargin=43, bottomMargin=42
                  ).build(story, onFirstPage=footer, onLaterPages=footer)
