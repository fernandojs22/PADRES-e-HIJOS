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


p('121 · Diagnóstico de la foto', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('La pantalla de sincronización del miembro muestra el estado de la foto y el código de iCloud cuando el envío falla. Esto permite identificar el punto que impide mostrarla al administrador.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted('''Alcancia.xcodeproj
`-- Alcancia/
    |-- LocalMovementWorkspaceView.swift  Comprueba y envía la foto
    `-- FamilyLedgerSyncView.swift        Muestra el estado del envío''', styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/LocalMovementWorkspaceView.swift · Alcancia/FamilyLedgerSyncView.swift', 'Ruta')
p('El estado identifica si falta una foto, si se espera iCloud o si la operación devolvió un error.')
p('Estado de la operación', 'Heading2')
p('Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, Control Flow Statements', 'Ruta')
code(['      } catch {',
      '        // The next catalog check can retry a photo that was not uploaded.',
      '      }'], '-')
code(['      } catch {',
      '        if let cloudError = error as? CKError {',
      '          portraitStatus = "No se pudo enviar la foto. Código iCloud \(cloudError.code.rawValue)."',
      '        } else {',
      '          portraitStatus = "No se pudo enviar la foto. \(error.localizedDescription)"',
      '        }',
      '      }'], '+')
p('La app permite leer el estado sin copiar la foto ni los identificadores de la familia.')
SimpleDocTemplate('aprendiendo-swift/121-diagnostico-foto.pdf',topMargin=42,bottomMargin=47,leftMargin=49,rightMargin=49).build(story,onFirstPage=footer,onLaterPages=footer)
