from pathlib import Path
from xml.sax.saxutils import escape
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle, getSampleStyleSheet
from reportlab.platypus import Paragraph, Preformatted, SimpleDocTemplate, Spacer

styles = getSampleStyleSheet()
styles.add(ParagraphStyle('Ruta', fontSize=8, leading=11, textColor=colors.HexColor('#46546b'), spaceAfter=5))
styles.add(ParagraphStyle('Codigo', fontName='Courier', fontSize=7, leading=9))
styles['Title'].textColor = colors.HexColor('#192866')
story = []
def p(s, style='BodyText'):
    story.append(Paragraph(s, styles[style])); story.append(Spacer(1, 3))
def code(lines, mark=''):
    for line in lines:
        s = escape(line).replace(' ', '&#160;') or '&#160;'
        if mark == '-': s = f'<font color="#a02530"><strike>{s}</strike></font>'
        if mark == '+': s = f'<font color="#146b36">{s}</font>'
        story.append(Paragraph(s, styles['Codigo']))
    story.append(Spacer(1, 5))
def footer(c, doc):
    c.setFillColor(colors.white)
    c.rect(0, 0, *doc.pagesize, fill=1, stroke=0)
    c.setFillColor(colors.black)
    c.setFont('Helvetica', 8); c.drawString(49, 31, 'Cofre de Sueños · Aprendiendo Swift'); c.drawRightString(548, 31, str(doc.page))
p('124 · Consultar la alcancía sin internet', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('El miembro debe poder abrir su alcancía personal y consultar el saldo guardado aunque iCloud tarde o el iPhone no tenga internet. Se agregó una vista de consulta que reaprovecha la tarjeta habitual.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- FamilyAccessView.swift       Decide qué mostrar al comprobar el acceso
    |-- FamilyBankCatalogView.swift  Comparte la tarjeta de saldo del miembro
    `-- FamilySharingStore.swift    Distingue fallos temporales de iCloud''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('FamilyAccessView revisa la sesión recordada y recupera el saldo personal de FamilyBankCache. FamilyBankCatalogView contiene la tarjeta reutilizada. FamilySharingStore sigue comprobando el acceso que habilita las operaciones.')
p('Abrir la copia antes de confirmar el acceso', 'Heading2')
p('Alcancia/FamilyAccessView.swift · Guía Swift: Control Flow Statements', 'Ruta')
code(['        if let selectedFamily, let selectedLedger, expenseTrial == nil {'], '-')
code(['        if protectsSession, let cachedPersonalBank {',
      '          savedMemberHome(for: cachedPersonalBank)',
      '        } else if let selectedFamily, let selectedLedger, expenseTrial == nil {'], '+')
p('La sesión recordada aporta la cuenta y la familia de la copia. Antes de mostrar el saldo se compara la identidad local de iCloud con la guardada al confirmar la sesión. La vista presenta hasta cinco movimientos recientes y ofrece volver a comprobar.')
p('Reutilizar la tarjeta del miembro', 'Heading2')
p('Alcancia/FamilyBankCatalogView.swift · Guía Swift: Type Names', 'Ruta')
code(['            memberBalance(bank)'], '-')
code(['            MemberBankBalanceCard(bank: bank)'], '+')
p('La tarjeta calcula el saldo a partir de los movimientos de la copia local. El Inicio normal y la consulta sin conexión comparten esa presentación.')
p('Conservar la sesión ante fallos temporales', 'Heading2')
p('Alcancia/FamilySharingStore.swift · Guía Swift: Descriptive Names', 'Ruta')
p('Los fallos recuperables de iCloud conservan las membresías en memoria y dejan la confirmación pendiente. El regreso al Inicio normal depende de una validación correcta.')
p('Prueba de aceptación', 'Heading2')
p('Abrir el Inicio del miembro con internet, activar modo avión y Wi-Fi apagado, cerrar y volver a abrir la app. Comprobar el saldo y los movimientos guardados, volver a conectar y confirmar el regreso al Inicio normal. Pendiente en el XS Max.')
SimpleDocTemplate('aprendiendo-swift/124-alcancia-sin-internet.pdf', topMargin=42, bottomMargin=47, leftMargin=49, rightMargin=49).build(story, onFirstPage=footer, onLaterPages=footer)
