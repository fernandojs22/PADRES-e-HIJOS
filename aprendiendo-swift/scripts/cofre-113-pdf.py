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


p('113 · Avisos y recorrido aprobado', 'Title')
p('Cambios solicitados y aplicados', 'Heading2')
p('Recuperar los banners nativos de iOS para los movimientos y metas del catálogo familiar. '
  'Comparar los accesos del Inicio de ambos roles con la demostración y recuperar los '
  'formularios y destinos aprobados que se habían perdido.')
p('Estructura visual del proyecto Xcode', 'Heading2')
story.append(Preformatted("""Alcancia.xcodeproj
`-- Alcancia/
    |-- HomeView.swift                    Inicio y menú de alcancías
    |-- MovementWorkspace.swift          Formato de moneda e historial
    |-- CreatePiggyBankView.swift         Formulario compartido por ambos recorridos
    |-- FamilyBank.swift                  Modelo, saldo y reglas de metas
    |-- FamilyBankCatalog.swift           Alcancías, permisos y buzón en CloudKit
    |-- FamilyBankCatalogView.swift       Tarjetas, detalle, creación e invitación
    |-- LocalMovementWorkspaceView.swift Enlaza CloudKit, las vistas y los avisos
    |-- SavingsGoal.swift                Meta presentada por SwiftUI
    |-- SavingsGoalWorkspace.swift       Lectura y acciones de metas
    |-- SavingsGoalsView.swift            Lista por alcancía y enlaces
    |-- CreateGoalExampleView.swift       Formulario aprobado para crear o editar
    |-- GoalDetailExampleView.swift       Detalle, plan y confirmación
    `-- PiggyBankGoalsSection.swift       Metas en el detalle de una alcancía""",
    styles['Codigo']))
p('Mapa de archivos del proyecto', 'Heading2')
p('Alcancia/HomeView.swift · Alcancia/CreatePiggyBankView.swift · Alcancia/FamilyBankCatalogView.swift', 'Ruta')
p('El menú y el formulario aprobado se comparten. Con una sesión confirmada muestran '
  'las personas reales y guardan la alcancía con el nombre, símbolo y moneda elegidos.')
p('Alcancia/FamilyBank.swift · Alcancia/FamilyBankCatalog.swift', 'Ruta')
p('El modelo aplica el cambio de meta y su gasto. CloudKit valida el autor del buzón y '
  'publica el historial en la zona de lectura.')
p('Alcancia/LocalMovementWorkspaceView.swift · Alcancia/SavingsGoalWorkspace.swift · Alcancia/SavingsGoal.swift', 'Ruta')
p('El espacio de trabajo traduce los datos al formato que usan las pantallas y prepara '
  'cada banner solo cuando observa un evento confirmado.')
p('Alcancia/SavingsGoalsView.swift · Alcancia/CreateGoalExampleView.swift · Alcancia/GoalDetailExampleView.swift · Alcancia/PiggyBankGoalsSection.swift', 'Ruta')
p('Las pantallas aprobadas mantienen el detalle, el cálculo semanal y el formulario. '
  'El rol y la alcancía determinan qué acciones se habilitan.')

story.append(PageBreak())
p('1. Enviar banners desde el catálogo', 'Heading2')
p('Alcancia/LocalMovementWorkspaceView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
excerpt('LocalMovementWorkspaceView.swift', '          if role == .member && movement.amount > 0', '          delivered = delivered || posted')
p('Cada aviso tiene un tipo y una identidad estable. El miembro recibe depósitos autorizados '
  'y eventos de sus metas personales. El administrador recibe los gastos confirmados del '
  'miembro. Las señales silenciosas hacen que la app consulte CloudKit cuando iOS lo permite.')
p('2. Conectar Metas con las alcancías de la sesión', 'Heading2')
p('Alcancia/SavingsGoalsView.swift · Guía Swift, Function Calls y Line-Wrapping', 'Ruta')
code(['          CreateGoalExampleView(piggyBankName: administrator ? selectedBank : nil)'],'-')
excerpt('SavingsGoalsView.swift', '          CreateGoalExampleView(', '            bankID: destination?.id)','+')
p('El selector usa el catálogo autorizado. La alcancía del esquema anterior sigue '
  'disponible cuando ya está vinculada.')
p('Alcancia/FamilyBank.swift · Guía Swift, Control Flow Statements y Line-Wrapping', 'Ruta')
excerpt('FamilyBank.swift', '      case .complete:', '          date: .now, fromMember: madeByMember))')
p('La misma revisión marca completada la meta y agrega el gasto. Sin saldo suficiente '
  'se rechaza la operación. El identificador permite comprobar los reintentos.')
p('3. Reutilizar el menú y los formularios', 'Heading2')
p('Alcancia/HomeView.swift · Alcancia/FamilyBankCatalogView.swift · Guía Swift, Function Calls', 'Ruta')
code(['                Label("Crear alcancía compartida", systemImage: "plus.circle.fill")'],'-')
excerpt('FamilyBankCatalogView.swift', '              AddPiggyBankMenu(', '                create: { creating = true }, invite: { inviting = true })','+')
p('La sesión confirmada abre el formulario aprobado para crear la compartida. El '
  'botón de invitar abre el formulario de correo de iCloud. Mi perfil reúne las '
  'acciones de gestión y revisión de invitaciones.')

story.append(PageBreak())
p('4. Mantener el nombre y los importes aprobados', 'Heading2')
p('Alcancia/HomeView.swift · Alcancia/MovementWorkspace.swift · Guía Swift, Line-Wrapping', 'Ruta')
code(['          Text(workspace?.personalBankAvailable == false ? "Hola" : "Hola, Xavier")'],'-')
code(['          Text(memberName.map { "Hola, " + $0 } ?? "Hola")'],'+')
p('Inicio saluda con el nombre de la alcancía personal. Los importes de pesos usan '
  'el signo $ de las pantallas aprobadas y los dólares se distinguen con US$.')

p('Recorrido de pantallas', 'Heading2')
p('Administrador. Inicio abre Poner dinero, Anotar un gasto y el historial familiar. '
  'Alcancías usa el formulario aprobado e invita por correo. Metas permite seleccionar '
  'la alcancía y abre creación, detalle y plan semanal.')
p('Miembro. Inicio permite anotar el gasto propio y entrar al historial, al detalle de '
  'su meta y a la lista de metas. Las alcancías compartidas conservan sus accesos de consulta. '
  'El avatar abre Mi perfil.')
screens = [
    ('113-metas-administrador.png', 'Metas del administrador'),
    ('113-metas-miembro.png', 'Metas del miembro'),
    ('113-aviso-nativo.png', 'Banner nativo de iOS'),
]
images = []
for filename, title in screens:
    path = Path('design/mockups/fase-1', filename)
    if path.exists():
        images.append(([p for p in [Paragraph(title, styles['Ruta']), Image(str(path), 148, 322)]]))
if images:
    table = Table([images], colWidths=[161] * len(images))
    table.setStyle([('VALIGN', (0,0), (-1,-1), 'TOP')])
    story.append(table)
p('Las capturas se tomaron en el simulador con datos ficticios. La prueba local verificó '
  'saldo insuficiente, un único gasto al completar y la lectura de una alcancía anterior. '
  'La entrega remota entre las cuentas de los dos iPhone queda por comprobar.')
SimpleDocTemplate('aprendiendo-swift/113-avisos-y-recorrido-aprobado.pdf', topMargin=42,
                  bottomMargin=47, leftMargin=49, rightMargin=49).build(
    story, onFirstPage=footer, onLaterPages=footer)
