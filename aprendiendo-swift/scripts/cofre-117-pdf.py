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



p('116 · Saludo, retratos y carga de alcancías', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('El saludo del miembro muestra el nombre elegido para su alcancía. El administrador '
  've los retratos de los perfiles en las tarjetas personales. La alcancía personal '
  'del miembro se consulta primero y una compartida nueva aparece en cuanto se confirma '
  'su creación.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted("""Alcancia.xcodeproj
`-- Alcancia/
    |-- HomeView.swift                   Saludo y tarjetas de Inicio
    |-- SavingsGoalWorkspace.swift       Presenta la identidad visual de la alcancía
    |-- MemberProfilePhoto.swift         Guarda la foto y su fecha de selección
    |-- ProfileExampleView.swift         Explica el uso de la foto en cada rol
    |-- FamilyBankPortrait.swift         Prepara y valida la miniatura
    |-- FamilyBankCache.swift            Guarda tarjetas y retratos autorizados
    |-- FamilyBankCatalog.swift          Lee y escribe mediante CloudKit
    |-- FamilyBankCatalogView.swift      Incorpora la tarjeta creada y su retrato
    |-- FamilySharingStore.swift         Comprueba la membresía y permisos
    `-- LocalMovementWorkspaceView.swift Coordina el saludo y el envío del retrato""",
    styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/HomeView.swift · Alcancia/SavingsGoalWorkspace.swift · Alcancia/LocalMovementWorkspaceView.swift', 'Ruta')
p('Inicio toma el nombre visible de la alcancía personal. La pantalla conserva las '
  'acciones y el saldo del rol confirmado.')
p('Alcancia/MemberProfilePhoto.swift · Alcancia/ProfileExampleView.swift · Alcancia/FamilyBankPortrait.swift', 'Ruta')
p('El miembro elige una foto en iOS. El dispositivo genera un JPEG reducido y usa '
  'la fecha de selección al publicar un cambio.')
p('Alcancia/FamilyBankCache.swift · Alcancia/FamilyBankCatalog.swift · Alcancia/FamilyBankCatalogView.swift · Alcancia/FamilySharingStore.swift', 'Ruta')
p('La interfaz puede mostrar la alcancía personal temprano. CloudKit comprueba los '
  'permisos de las compartidas, confirma la creación y conserva los retratos con su '
  'alcance de cuenta y familia.')

story.append(PageBreak())
p('1. Saludar con el nombre de la alcancía', 'Heading2')
p('Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, Function Calls', 'Ruta')
code(['        personalName: personal?.name, personalBankAlias: personal?.alias)'], '-')
code(['        personalName: personal?.displayName)'], '+')
p('Si hay un alias guardado, Inicio lo muestra como «Hola, Xavier». El registro del '
  'integrante conserva su identidad.')
p('2. Mostrar la foto del miembro al administrador', 'Heading2')
p('Alcancia/FamilyBankPortrait.swift · Guía Swift, Control Flow Statements', 'Ruta')
excerpt('FamilyBankPortrait.swift', '    static let maximumBytes', '    static let maximumPixels')
p('La miniatura se publica en el buzón privado del miembro. CloudKit proporciona '
  'el creador y el último editor. Antes de mostrarla, la app comprueba ambos y '
  'valida el tamaño y formato del archivo.')
p('3. Mostrar la alcancía recién confirmada', 'Heading2')
p('Alcancia/FamilyBankCatalogView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
code(['        try await catalog.createShared(',
      '          id: id, name: name, currency: currency, symbol: symbol, amount: amount,',
      '          recipients: recipients)',
      '        await refresh()'], '-')
excerpt('FamilyBankCatalogView.swift', '        let bank = try await catalog.createShared(',
        '        onCreated(bank)', '+')
p('Al guardar, el catálogo devuelve la alcancía confirmada y la tarjeta se incorpora '
  'a la lista. Una lectura que comenzó antes no elimina ese resultado de la interfaz.')
p('Alcancia/FamilyBankCatalog.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
excerpt('FamilyBankCatalog.swift', '      async let linkedZones = memberBankLinks(for: key)',
        '        showPersonal(personal)')
p('El miembro puede ver su alcancía personal antes de que el catálogo termine de '
  'consultar las compartidas. La verificación de la familia consulta juntos el '
  'registro de familia y su permiso de lectura.')

story.append(PageBreak())
p('Pantallas y verificación', 'Heading2')
p('Pruebas/FamilyBankProfileChecks.swift · Pruebas/FamilyBankPortraitChecks.swift', 'Ruta')
p('Las pruebas pasaron para el aislamiento de la copia, el tamaño de la miniatura y el '
  'orden de selección de fotos. En el simulador se observó la nueva tarjeta dentro '
  'de siete segundos al pulsar Completar, con una actualización general simulada de '
  '30 segundos. Este dato corresponde a la prueba local.')
screens = [
    ('116-saludo-con-nombre-alcancia.png', 'Saludo del miembro'),
    ('116-alcancia-nueva-y-retrato.png', 'Nueva alcancía y retrato'),
]
images = []
for filename, title in screens:
    path = Path('design/mockups/fase-1', filename)
    if path.exists():
        images.append([Paragraph(title, styles['Ruta']), Image(str(path), 166, 360)])
if images:
    table = Table([images], colWidths=[230] * len(images))
    table.setStyle([('VALIGN', (0,0), (-1,-1), 'TOP')])
    story.append(table)
p('Capturas de la aplicación en el simulador con datos ficticios. La latencia de '
  'CloudKit y el cambio de foto entre las dos cuentas reales se comprueban por separado.')
SimpleDocTemplate('aprendiendo-swift/116-saludo-retratos-y-carga.pdf', topMargin=42,
                  bottomMargin=47, leftMargin=49, rightMargin=49).build(
    story, onFirstPage=footer, onLaterPages=footer)
