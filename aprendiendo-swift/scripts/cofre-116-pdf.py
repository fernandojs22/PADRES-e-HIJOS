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



p('115 · Perfil y carga de alcancías', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('Cambiar el nombre de una alcancía desde el perfil de ambos roles y conservar la '
  'identidad del integrante. Permitir que el administrador elija su foto. Mostrar '
  'las últimas alcancías guardadas mientras iCloud termina de consultar y actualizar.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted("""Alcancia.xcodeproj
`-- Alcancia/
    |-- FamilyBank.swift                 Conserva el nombre original y el editable
    |-- FamilyBankNameView.swift         Formularios para cambiar el nombre
    |-- FamilyBankCatalog.swift          Valida solicitudes y lee CloudKit en lote
    |-- FamilyBankCatalogView.swift      Publica las copias y presenta las tarjetas
    |-- FamilyBankCache.swift           Guarda la última copia autorizada
    |-- FamilyAccessView.swift          Identifica foto y sesión por cuenta y rol
    |-- MemberProfilePhoto.swift         Comparte la fototeca y el avatar
    |-- ProfileExampleView.swift         Muestra las acciones de Mi perfil
    |-- HomeView.swift                   Presenta el avatar y las alcancías
    |-- SavingsGoalWorkspace.swift       Distingue el titular del nombre de su alcancía
    `-- LocalMovementWorkspaceView.swift Coordina perfil, acceso y sincronización""",
    styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/FamilyBank.swift · Alcancia/FamilyBankNameView.swift · Alcancia/FamilyBankCatalog.swift', 'Ruta')
p('El nombre elegido se guarda en la alcancía. El administrador puede editar las '
  'autorizadas. El miembro envía el cambio de la propia por el buzón privado.')
p('Alcancia/FamilyAccessView.swift · Alcancia/MemberProfilePhoto.swift · Alcancia/ProfileExampleView.swift · Alcancia/HomeView.swift', 'Ruta')
p('Se usa el selector nativo en ambos perfiles. Al elegir una foto, una copia reducida '
  'queda en el iPhone y se presenta también en el avatar de Inicio.')
p('Alcancia/FamilyBankCache.swift · Alcancia/FamilyBankCatalogView.swift · Alcancia/LocalMovementWorkspaceView.swift', 'Ruta')
p('Inicio recupera la copia vinculada a la sesión y publica los datos nuevos al '
  'comprobarse. El miembro conserva una copia de su alcancía personal.')

story.append(PageBreak())
p('1. Cambiar la alcancía desde Mi perfil', 'Heading2')
p('Alcancia/FamilyBank.swift · Guía Swift, Properties y Control Flow Statements', 'Ruta')
excerpt('FamilyBank.swift', '    var displayName:', '    var balance:')
p('El campo editable se guarda aparte. Las tarjetas, metas e historial muestran '
  'el nombre de la alcancía. La identidad del integrante conserva su propio dato.')
p('Alcancia/FamilyBankCatalog.swift · Guía Swift, Control Flow Statements y Line-Wrapping', 'Ruta')
code([
          '      let key = Self.memberKey(account, familyID: family.familyID)',
          '      guard bankID == key, try await readBank(in: zoneID(bankID))?.personalOwner == key',
          '      else { throw Failure.invalidAccess }',
          '      let zone = try await openMemberInbox(key: key, account: account)'])
p('Una solicitud de miembro debe corresponder a su alcancía. La app confirma '
  'la autoría y registra los identificadores procesados para ignorar reintentos.')
p('2. Reutilizar la fototeca en ambos roles', 'Heading2')
p('Alcancia/FamilyAccessView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
code(['          \.memberPhotoStorageKey,',
      '          family.isOwner ? nil : account.map { "member.avatar.\($0).\(family.familyID)" })'], '-')
excerpt('FamilyAccessView.swift', '          \.profilePhotoStorageKey', '          })', '+')
p('La clave de almacenamiento incluye el rol y la familia. Las fotos que ya '
  'eligieron los miembros siguen en su ruta de almacenamiento original.')
p('3. Presentar las alcancías antes de terminar la actualización', 'Heading2')
p('Alcancia/FamilyBankCatalogView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
code(['        let updated = try await catalog.load()'], '-')
excerpt('FamilyBankCatalogView.swift', '        let updated = try await catalog.load { readable',
        '          showConfirmed(readable)', '+')
p('El catálogo lee registros en lote y entrega las tarjetas mientras se completa '
  'el trabajo de permisos y buzones. Mientras se muestra una copia guardada, '
  'las escrituras y los avisos del catálogo esperan los datos confirmados.')

story.append(PageBreak())
p('Pantallas y verificación', 'Heading2')
p('Pruebas/FamilyBankProfileChecks.swift', 'Ruta')
p('Las pruebas locales verificaron que cambiar el nombre conserva el titular y el '
  'saldo, que un reintento se aplica una sola vez y que la copia del miembro se '
  'mantiene aislada por cuenta y familia. En el simulador se guardó el nombre '
  'Xavier y se eligió una foto de muestra para el administrador.')
screens = [
    ('115-cambiar-nombre-alcancia.png', 'Cambiar nombre'),
    ('115-perfil-foto-administrador.png', 'Foto del administrador'),
    ('115-inicio-con-copia-guardada.png', 'Inicio con copia guardada'),
]
images = []
for filename, title in screens:
    path = Path('design/mockups/fase-1', filename)
    if path.exists():
        images.append([Paragraph(title, styles['Ruta']), Image(str(path), 148, 322)])
if images:
    table = Table([images], colWidths=[161] * len(images))
    table.setStyle([('VALIGN', (0,0), (-1,-1), 'TOP')])
    story.append(table)
p('Las capturas son del simulador. La primera carga en un iPhone genera la '
  'copia local después de confirmar el catálogo. La latencia real depende de iCloud.')
SimpleDocTemplate('aprendiendo-swift/115-perfil-y-carga-de-alcancias.pdf', topMargin=42,
                  bottomMargin=47, leftMargin=49, rightMargin=49).build(
    story, onFirstPage=footer, onLaterPages=footer)
