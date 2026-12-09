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
p('125 · Consultar ambos roles sin conexión', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('La captura mostraba que la app seguía llevando a Recuperar acceso al abrirse sin internet. La primera versión de la copia local cubría al miembro. El administrador también puede consultar ahora los saldos ya descargados.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- FamilyAccessView.swift       Selecciona Inicio o la vista de consulta
    |-- FamilyBankCatalogView.swift  Presenta las tarjetas de saldo
    `-- FamilyBankCache.swift        Lee la copia por cuenta, familia y rol''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('FamilyAccessView decide si la sesión recordada puede mostrar datos. FamilyBankCatalogView aporta la tarjeta del catálogo. FamilyBankCache devuelve el catálogo guardado del administrador o únicamente la alcancía personal del miembro.')
p('Abrir la copia correspondiente al rol', 'Heading2')
p('Alcancia/FamilyAccessView.swift · Guía Swift, Control Flow Statements', 'Ruta')
code(['        if protectsSession, let cachedPersonalBank {',
      '          savedMemberHome(for: cachedPersonalBank)'], '-')
code(['        if protectsSession, let savedHome {',
      '          savedFamilyHome(banks: savedHome.banks, isOwner: savedHome.selection.isOwner)'], '+')
p('Se lee la copia usando el rol de la sesión recordada. La vista de consulta no presenta acciones de escritura. Si falta la copia o la identidad guardada, se muestra cómo recuperar acceso por internet.')
p('Guardar la identidad de ambos roles', 'Heading2')
p('Alcancia/FamilyAccessView.swift · Guía Swift, Control Flow Statements', 'Ruta')
code(['      if !family.isOwner, let token = FileManager.default.ubiquityIdentityToken {'], '-')
code(['      if let token = FileManager.default.ubiquityIdentityToken {'], '+')
p('La app registra la identidad local al abrir una sesión confirmada y vuelve a compararla antes de mostrar la copia. CloudKit sigue decidiendo si el acceso remoto está vigente.')
p('Reutilizar la tarjeta del catálogo', 'Heading2')
p('Alcancia/FamilyBankCatalogView.swift · Guía Swift, Access Level', 'Ruta')
code(['  private struct FamilyBankVisualCard: View {'], '-')
code(['  struct FamilyBankVisualCard: View {'], '+')
p('La tarjeta se puede usar en la vista de consulta del administrador. Presenta el saldo a partir de los movimientos guardados.')
p('Prueba de aceptación', 'Heading2')
p('Abrir la versión nueva con internet hasta ver las alcancías. Apagar Wi-Fi y datos móviles, cerrar la app y abrirla de nuevo. Comprobar los saldos y la etiqueta Últimos datos guardados. Repetir para ambos roles y comprobar la recuperación al reconectar.')
SimpleDocTemplate('aprendiendo-swift/125-consulta-sin-conexion-ambos-roles.pdf', topMargin=42, bottomMargin=47, leftMargin=49, rightMargin=49).build(story, onFirstPage=footer, onLaterPages=footer)
