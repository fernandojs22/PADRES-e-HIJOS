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



p('114 · Sesión recordada de iCloud', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('El iPhone del administrador volvía a Bienvenida después de un rato. '
  'La selección guardada pasó de Administrador a vacía. Ahora un cambio en el estado '
  'de iCloud inicia una comprobación de cuenta y familia. Si iCloud tarda en responder, '
  'la selección permanece guardada y el acceso se reintenta.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted("""Alcancia.xcodeproj
`-- Alcancia/
    |-- FamilyAccessView.swift       Protege y restaura el Inicio de cada rol
    |-- FamilySessionSelection.swift Guarda la identidad, la familia y el rol
    `-- FamilySharingStore.swift     Comprueba la cuenta y la membresía en iCloud""",
    styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/FamilyAccessView.swift', 'Ruta')
p('Reacciona al aviso de iCloud. Mientras espera una comprobación protege las pantallas '
  'privadas. Tras confirmar el acceso vuelve al Inicio de la familia guardada.')
p('Alcancia/FamilySessionSelection.swift', 'Ruta')
p('Lee la selección que dejaron las versiones anteriores. Tras validarla, guarda una huella '
  'de la cuenta junto con la familia y el rol, en una sola preferencia.')
p('Alcancia/FamilySharingStore.swift', 'Ruta')
p('Distingue una comprobación pendiente, una cuenta confirmada y una sesión que terminó. '
  'Una cuenta distinta, una salida de iCloud o una revocación confirmada devuelven a Bienvenida.')
p('1. Comprobar la sesión al recibir el aviso', 'Heading2')
p('Alcancia/FamilyAccessView.swift · Guía Swift, Control Flow Statements y Line-Wrapping', 'Ruta')
code(['        store.invalidateAccount()', '        lastConfirmedFamily = ""'], '-')
code(['          if lastConfirmedFamily.isEmpty {',
      '            expenseTrial = nil',
      '            store.invalidateAccount()',
      '          } else {',
      '            requestSessionCheck()',
      '          }'], '+')
p('Cuando hay una familia recordada, la app vuelve a pedir una confirmación a iCloud. '
  'Así distingue un cambio de disponibilidad de un cambio efectivo de cuenta.')

story.append(PageBreak())
p('2. Vincular la selección a la cuenta que la confirmó', 'Heading2')
p('Alcancia/FamilySessionSelection.swift · Guía Swift, Type, Variable, and Function Declarations', 'Ruta')
excerpt('FamilySessionSelection.swift', '    func matches(', '      self.accountKey == nil || self.accountKey == accountKey')
p('La app compara ambos datos del rol y la familia, y valida la cuenta cuando la huella '
  'ya existe. Una preferencia anterior solo puede migrarse si iCloud confirma ese mismo acceso.')
p('3. Reintentar una comprobación temporal', 'Heading2')
p('Alcancia/FamilyAccessView.swift · Guía Swift, Control Flow Statements y Switch Statements', 'Ruta')
excerpt('FamilyAccessView.swift', '        case .pending:', '          try? await Task.sleep(for: .seconds(8))')
p('En primer plano, un error temporal mantiene la verificación pendiente. El botón '
  'permite adelantar el siguiente intento. La navegación conserva la última selección.')
p('Pruebas', 'Heading2')
p('Pruebas/FamilySessionSelectionChecks.swift', 'Ruta')
p('La prueba local valida la persistencia, el rechazo de otra cuenta, la coincidencia '
  'de familia y rol y la lectura del formato anterior. Si la versión anterior ya había '
  'borrado la selección, el administrador debe usar Recuperar acceso una vez.')
screens = [
    ('114-sesion-icloud-pendiente.png', 'Esperando a iCloud'),
    ('114-sesion-administrador-restaurada.png', 'Inicio del administrador recuperado'),
]
images = []
for filename, title in screens:
    path = Path('design/mockups/fase-1', filename)
    if path.exists():
        images.append([Paragraph(title, styles['Ruta']), Image(str(path), 115, 250)])
if images:
    table = Table([images], colWidths=[235] * len(images))
    table.setStyle([('VALIGN', (0,0), (-1,-1), 'TOP')])
    story.append(table)
    p('Capturas de la aplicación en el simulador con comprobaciones de iCloud simuladas.')
SimpleDocTemplate('aprendiendo-swift/114-sesion-recordada-de-icloud.pdf', topMargin=42,
                  bottomMargin=47, leftMargin=49, rightMargin=49).build(
    story, onFirstPage=footer, onLaterPages=footer)
