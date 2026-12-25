"""Render editable landscape iPad member mockups to individual PNGs."""

import argparse
from functools import lru_cache
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageOps

REPO = Path(__file__).resolve().parents[1]
MOCKUPS = REPO / "design/mockups/ipad"
INK = "#211948"
MUTED = "#625D76"
BLUE = "#2F548E"
GREEN = "#186444"
CORAL = "#A63240"
LILAC = "#EAE4F6"
MINT = "#D6F3E6"
SKY = "#E4F0FD"
PEACH = "#FBE4DF"
GOLD = "#FDF0C8"
LINE = "#E9E4EE"
FONT_DIR = Path("/System/Library/Fonts/Supplemental")
GOAL = "LEGO 60441 Paquete de Exploradores Espaciales"


@lru_cache
def font(size, bold=False):
    name = "Arial Bold.ttf" if bold else "Arial.ttf"
    return ImageFont.truetype(str(FONT_DIR / name), size)


class Screen:
    def __init__(self, title, subtitle, member, section="Inicio"):
        self.member = member
        self.image = Image.new("RGB", (1440, 1080), "#FAF6EF")
        self.draw = ImageDraw.Draw(self.image)
        self.draw.rectangle((0, 0, 241, 1080), fill="#F0ECF8")
        self.draw.line((241, 0, 241, 1080), fill="#E7DFF1")
        self.art(MOCKUPS / "assets/cofre-bienvenida-transparente.png", 27, 48, 47)
        self.text(84, 57, "Cofre de Sueños", 19, True)
        self.text(84, 83, "Miembro", 15, color=MUTED)
        for y, name in [(160, "Inicio"), (224, "Metas")]:
            if name == section:
                self.box(22, y, 197, 52)
            if name == "Inicio":
                self.draw.line((40, y + 25, 51, y + 15, 62, y + 25), fill=BLUE, width=3)
                self.draw.rounded_rectangle((44, y + 24, 58, y + 37), 2, fill=BLUE)
            else:
                for inset in (0, 5, 10):
                    self.draw.ellipse((40 + inset, y + 15 + inset, 62 - inset, y + 37 - inset),
                                      outline=BLUE, width=2)
            self.text(82, y + 14, name, 20, True)
        self.rule(26, 957, 190)
        self.avatar("avatar-miembro", 30, 979, 49)
        if section == "Mi perfil":
            self.box(84, 972, 135, 62, radius=15)
        self.text(92, 982, "Mi perfil", 18, True)
        self.text(92, 1007, "Xavier", 15, color=MUTED)
        self.text(286, 54, title, 46, True, width=1080)
        self.text(287, 116, subtitle, 20, color=MUTED, width=1080)

    def text(self, x, y, value, size=22, bold=False, color=INK, width=None):
        while width and font(size, bold).getlength(value) > width and size > 13:
            size -= 1
        self.draw.text((x, y), value, fill=color, font=font(size, bold), anchor="lt")

    def wrap(self, x, y, value, width, size=25):
        lines = [""]
        for word in value.split():
            proposal = " ".join(filter(None, (lines[-1], word)))
            if lines[-1] and font(size, True).getlength(proposal) > width:
                lines.append(word)
            else:
                lines[-1] = proposal
        for index, line in enumerate(lines):
            self.text(x, y + index * (size + 8), line, size, True, width=width)
        return y + len(lines) * (size + 8)

    def box(self, x, y, width, height, fill="white", edge=None, radius=24):
        self.draw.rounded_rectangle((x, y, x + width, y + height), radius, fill, edge)

    def rule(self, x, y, width):
        self.draw.line((x, y, x + width, y), fill=LINE)

    def art(self, path, x, y, size):
        image = Image.open(path).convert("RGBA")
        image.thumbnail((size, size), Image.Resampling.LANCZOS)
        self.image.paste(image, (x + (size - image.width) // 2, y + (size - image.height) // 2), image)

    def avatar(self, name, x, y, size):
        path = self.member / "recursos" / (name + ".png")
        image = ImageOps.fit(Image.open(path).convert("RGB"), (size, size))
        mask = Image.new("L", (size, size))
        ImageDraw.Draw(mask).ellipse((0, 0, size - 1, size - 1), fill=255)
        self.image.paste(image, (x, y), mask)

    def button(self, x, y, width, label, fill=INK, color="white"):
        self.box(x, y, width, 54, fill, radius=16)
        label_width = font(18, True).getlength(label)
        self.text(x + max(12, (width - label_width) / 2), y + 17, label, 18, True, color, width - 24)

    def rows(self, x, y, width, entries):
        for index, (label, value) in enumerate(entries):
            top = y + index * 58
            if index:
                self.rule(x, top, width)
            self.text(x, top + 16, label, 18, True, width=width * 0.47)
            self.text(x + width * 0.50, top + 16, value, 18, color=MUTED, width=width * 0.50)

    def progress(self, x, y, width):
        self.box(x, y, width, 9, "#DCD7E7", radius=5)
        self.box(x, y, round(width * 1531 / 3624), 9, "#27A36D", radius=5)

    def movement(self, x, y, width, title, amount, wallet, negative=False, shared=False):
        self.avatar("avatar-meta-quest" if shared else "avatar-miembro", x, y + 7, 44)
        self.text(x + 57, y + 6, title, 19, True, width=width - 180)
        self.text(x + 57, y + 33, wallet, 16, color=MUTED, width=width - 180)
        self.text(x + width - 100, y + 10, amount, 20, True, CORAL if negative else GREEN, 90)
        self.text(x + width - 14, y + 12, "›", 22, True, MUTED)

    def goal(self, x, y, width, title, amount, primary=True):
        self.box(x, y, width, 265)
        self.box(x + 24, y + 25, 51, 51, GOLD, radius=15)
        self.star(x + 49, y + 51)
        bottom = self.wrap(x + 91, y + 26, title, width - 119, 24)
        self.text(x + 25, max(bottom + 9, y + 89), amount, 18, color=MUTED, width=width - 50)
        if primary:
            self.progress(x + 25, y + 149, width - 50)
        self.button(x + 24, y + 189, (width - 62) // 2, "Ver la meta", LILAC, INK)
        self.button(x + 38 + (width - 62) // 2, y + 189, (width - 62) // 2, "Ver cuánto ahorrar", SKY, BLUE)

    def star(self, x, y):
        points = [(0, -15), (4, -5), (15, -5), (7, 2), (10, 13), (0, 7),
                  (-10, 13), (-7, 2), (-15, -5), (-4, -5)]
        self.draw.polygon([(x + dx, y + dy) for dx, dy in points], fill="#9C6000")

    def section(self, x, y, label):
        self.text(x, y, label, 25, True)


def home(member):
    s = Screen("Hola, Xavier", "Tu alcancía y las que compartes con tu familia.", member)
    s.section(286, 175, "Tus alcancías")
    s.box(286, 218, 541, 218, MINT)
    s.box(846, 218, 548, 218, "white", "#DCE6F5")
    s.text(314, 247, "Xavier", 28, True)
    s.text(314, 291, "Dinero que tienes", 19, color=GREEN)
    s.text(314, 337, "$ 1,531", 49, True, width=280)
    s.art(MOCKUPS / "assets/tito-alcancia.png", 650, 256, 141)
    s.text(874, 247, "Meta Quest 3", 28, True, width=320)
    s.text(874, 291, "Disponible", 19, color=MUTED)
    s.text(874, 337, "$ 355", 49, True, width=280)
    s.avatar("avatar-meta-quest", 1251, 303, 104)
    s.box(1204, 244, 159, 34, SKY, radius=17)
    for x, y in [(1220, 253), (1227, 251)]:
        s.draw.ellipse((x, y, x + 6, y + 6), fill=BLUE)
        s.draw.rounded_rectangle((x - 1, y + 8, x + 7, y + 13), 3, fill=BLUE)
    s.text(1240, 253, "Compartida", 15, True, BLUE)
    s.button(286, 455, 541, "Anotar un gasto", CORAL)
    s.section(286, 562, "Mi meta")
    s.goal(286, 606, 541, GOAL, "$ 1,531 de $ 3,624")
    s.section(846, 562, "Movimientos recientes")
    s.box(846, 606, 548, 265)
    s.movement(872, 633, 493, "Encontré monedas", "+ $ 15", "Xavier")
    s.rule(872, 706, 494)
    s.movement(872, 724, 493, "Mesada semanal", "+ $ 355", "Meta Quest 3", shared=True)
    s.button(872, 800, 493, "Ver mis movimientos", LILAC, INK)
    return s


def wallet(member):
    s = Screen("Xavier", "Tu alcancía personal", member)
    s.box(286, 184, 1108, 215, MINT)
    s.text(321, 221, "Dinero que tienes", 23, True, GREEN)
    s.text(321, 267, "$ 1,531", 58, True, width=440)
    s.art(MOCKUPS / "assets/tito-alcancia.png", 1211, 213, 135)
    s.section(286, 452, "Metas de ahorro")
    s.goal(286, 497, 620, GOAL, "$ 1,531 de $ 3,624")
    s.box(930, 497, 464, 265)
    s.text(955, 526, "Movimientos de Xavier", 24, True)
    s.wrap(955, 581, "Consulta los depósitos y gastos de esta alcancía.", 395, 20)
    s.button(955, 674, 414, "Ver historial completo", LILAC, INK)
    return s


def history(member):
    s = Screen("Movimientos de la familia", "Consulta tus movimientos y los de las alcancías compartidas a las que tienes acceso.", member)
    s.box(286, 187, 340, 350)
    s.section(311, 216, "Filtros")
    s.rows(311, 270, 290, [("Alcancía", "Todos"), ("Movimiento", "Todos"), ("Período", "Todos")])
    s.button(311, 453, 290, "Limpiar filtros", LILAC, INK)
    s.section(650, 192, "Hoy")
    s.box(650, 236, 744, 96)
    s.movement(678, 259, 686, "Encontré monedas", "+ $ 15", "Xavier")
    s.section(650, 374, "Anteriores")
    s.box(650, 419, 744, 171)
    s.movement(678, 438, 686, "Mesada semanal", "+ $ 355", "Meta Quest 3", shared=True)
    s.rule(678, 507, 686)
    s.movement(678, 522, 686, "Regalo", "− $ 10", "Xavier", negative=True)
    return s


def movement_detail(member):
    s = Screen("Detalle del movimiento", "Movimientos de la familia  ›  Encontré monedas", member)
    s.box(286, 184, 402, 284, MINT)
    s.avatar("avatar-miembro", 314, 213, 65)
    s.text(314, 307, "Depósito", 23, True, GREEN)
    s.text(314, 347, "+ $ 15", 54, True)
    s.text(314, 420, "Xavier", 19, color=MUTED)
    s.box(713, 184, 681, 359)
    s.section(743, 216, "Datos del movimiento")
    s.rows(743, 274, 621, [("Alcancía", "Xavier"), ("Concepto", "Encontré monedas"),
                           ("Fecha", "21 de diciembre de 2026"), ("Autor", "Administrador")])
    return s


def goals(member):
    s = Screen("Mis metas", "Cada paso te acerca a lo que quieres lograr.", member, "Metas")
    s.button(1080, 80, 314, "Crear mi meta")
    s.section(286, 180, "En camino")
    s.goal(286, 224, 542, GOAL, "$ 1,531 de $ 3,624")
    s.goal(852, 224, 542, "Hot Wheels 2", "Consulta cuánto te falta ahorrar", primary=False)
    s.section(286, 547, "Completadas")
    s.box(286, 594, 1108, 85)
    s.text(312, 625, "Aquí puedes revisar las metas que ya cumpliste.", 19, color=MUTED)
    return s


def goal_detail(member):
    s = Screen("Mi meta", "Metas  ›  Detalle de la meta", member, "Metas")
    s.box(286, 184, 626, 444)
    s.box(314, 212, 52, 52, GOLD, radius=15)
    s.star(340, 238)
    s.wrap(386, 213, GOAL, 490)
    s.rows(314, 313, 566, [("Objetivo", "$ 3,624"), ("Disponible", "$ 1,531"), ("Te falta", "$ 2,093")])
    s.progress(314, 510, 566)
    s.text(314, 552, "Fecha deseada", 19, True)
    s.text(591, 552, "1 de abril de 2027", 19, color=MUTED)
    s.box(936, 184, 458, 329)
    s.section(961, 214, "Qué puedes hacer")
    s.button(961, 263, 408, "Ver cuánto ahorrar", SKY, BLUE)
    s.button(961, 333, 408, "Editar meta", "#F6F2FC", INK)
    s.button(961, 403, 408, "Completar meta", "#ECEAF0", MUTED)
    s.text(961, 475, "Disponible al alcanzar el importe.", 16, color=MUTED)
    return s


def expense(member):
    s = Screen("Anotar un gasto", "Inicio  ›  Nuevo gasto", member)
    s.box(286, 184, 698, 515)
    s.section(318, 216, "Datos del gasto")
    s.rows(318, 260, 634, [("Alcancía", "Xavier")])
    for y, label, value in [(331, "Importe", "$ 0"), (435, "Concepto", "¿En qué lo gastaste?")]:
        s.text(318, y, label, 19, True)
        s.box(318, y + 26, 634, 60, "#F8F5FC", LINE, radius=15)
        s.text(335, y + 42, value, 26, True, MUTED)
    s.rows(318, 536, 634, [("Fecha", "Hoy")])
    s.button(318, 615, 634, "Completar gasto", CORAL)
    s.box(1008, 184, 386, 207, PEACH)
    s.section(1034, 215, "Antes de guardar")
    s.wrap(1034, 266, "Revisa cuánto gastaste y en qué.", 320, 23)
    return s


def profile(member):
    s = Screen("Mi perfil", "Tu foto y los datos que usas en Cofre de Sueños.", member, "Mi perfil")
    s.box(286, 184, 566, 529)
    s.avatar("avatar-miembro", 312, 212, 92)
    s.box(376, 273, 34, 34, BLUE, radius=17)
    s.box(383, 283, 20, 13, "white", radius=3)
    s.box(387, 280, 10, 5, "white", radius=2)
    s.draw.ellipse((390, 285, 397, 292), fill=BLUE)
    s.text(425, 230, "Xavier", 29, True)
    s.text(425, 270, "Toca tu avatar para cambiarlo", 18, color=MUTED)
    s.rows(314, 338, 510, [("Nombre de tu alcancía", "Xavier"),
                           ("Género", "Chico"), ("Fecha de nacimiento", "Configurada")])
    s.button(314, 596, 510, "Aplicar cambios")
    s.box(876, 184, 518, 392)
    s.section(904, 217, "Familia y configuración")
    s.rows(904, 275, 460, [("Administrar familia", "›"), ("Notificaciones", "›"), ("Sincronización", "›")])
    s.button(904, 477, 460, "Cerrar sesión", LILAC, INK)
    return s


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--member", type=Path, default=MOCKUPS / "miembro")
    parser.add_argument("--output", type=Path)
    args = parser.parse_args()
    output = args.output or args.member / "propuestas"
    output.mkdir(parents=True, exist_ok=True)
    screens = {"inicio": home, "alcancia": wallet, "historial": history,
               "movimiento": movement_detail, "metas": goals, "meta": goal_detail,
               "gasto": expense, "perfil": profile}
    for name, render in screens.items():
        render(args.member).image.save(output / (name + ".png"), optimize=True)


if __name__ == "__main__":
    main()
