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
    story.append(Paragraph(s, styles[style])); story.append(Spacer(1, 6))
def code(lines, mark=''):
    for line in lines:
        s = escape(line).replace(' ', '&#160;') or '&#160;'
        if mark == '-': s = f'<font color="#a02530"><strike>{s}</strike></font>'
        if mark == '+': s = f'<font color="#146b36">{s}</font>'
        story.append(Paragraph(s, styles['Codigo']))
    story.append(Spacer(1, 8))
def footer(c, doc):
    c.setFont('Helvetica', 8); c.drawString(49, 31, 'Cofre de Sueños · Aprendiendo Swift'); c.drawRightString(548, 31, str(doc.page))
p('123 · Diagnóstico de fotos entre dispositivos', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('Comprobar por separado el envío de la foto del miembro y la lectura del administrador, mostrando un estado actualizado. La causa del fallo sigue pendiente de confirmar en ambos iPhone.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- FamilyBankCatalog.swift       Lectura y publicación en CloudKit
    |-- FamilyBankCatalogView.swift   Estado observable del catálogo
    |-- FamilyLedgerSyncView.swift    Pantalla de sincronización
    `-- LocalMovementWorkspaceView.swift  Coordina sesión y envío''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Los cuatro archivos colaboran para consultar permisos, presentar el estado y actualizar las tarjetas. No se cambia el alcance de los permisos de CloudKit.')
p('Actualizar el texto observado', 'Heading2')
p('Alcancia/FamilyLedgerSyncView.swift · Guía Swift: propiedades y nombres descriptivos', 'Ruta')
code(['    var portraitStatus = ""'], '-')
code(['    @Binding var portraitStatus: String', '    let catalogState: FamilyBankCatalogState'], '+')
p('@Binding enlaza la pantalla al estado que administra la vista principal. Al cambiar el resultado de la operación, SwiftUI puede actualizar el texto visible.')
p('Mostrar el resultado al administrador', 'Heading2')
p('Alcancia/FamilyBankCatalog.swift · Guía Swift: manejo explícito de errores', 'Ruta')
code(['      async let portraits = try? readMemberPortraits(members, in: Set(knownZones))'], '-')
code(['      do {', '        let photos = try await readMemberPortraits(members, in: Set(knownZones))', '        memberPhotos = photos', '        portraitStatus = "Fotos de miembros recibidas: \\(photos.count)."', '      } catch {', '        // Se comunica el error de lectura sin exponer datos de la cuenta.', '      }'], '+')
p('El fragmento resume el bloque real: el código conserva la validación de autoría. Cero fotos no confirma por sí solo dónde ocurrió el problema.')
p('Coordinar la comprobación', 'Heading2')
p('Alcancia/LocalMovementWorkspaceView.swift · Guía Swift: control de flujo claro', 'Ruta')
code(['      if !family.isOwner { Task { await publishMemberPortrait() } }'], '-')
code(['      if !family.isOwner && !manual { Task { await publishMemberPortrait() } }'], '+')
p('La comprobación manual espera su propio intento de envío, evitando que compita con otra tarea lanzada por la misma comprobación.')
p('Conservar el diagnóstico en el catálogo', 'Heading2')
p('Alcancia/FamilyBankCatalogView.swift · Guía Swift: actualización de estado', 'Ruta')
code(['      updated.portraitStatus = value.portraitStatus ?? snapshot.portraitStatus'], '+')
p('Se conserva el último diagnóstico cuando llega una actualización parcial. Esta comprobación no implica que la foto ya esté sincronizada.')
SimpleDocTemplate('aprendiendo-swift/123-diagnostico-lectura-fotos.pdf', topMargin=42, bottomMargin=47, leftMargin=49, rightMargin=49).build(story, onFirstPage=footer, onLaterPages=footer)
