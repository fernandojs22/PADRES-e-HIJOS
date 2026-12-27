#!/usr/bin/env python3
"""Genera las propuestas infantiles para iPhone con las piezas de generar.py.

Uso: python3 generar_iphone.py [nombre ...]
Ancho de 402 puntos (iPhone 17). Las pantallas con más de 874 puntos de alto
muestran el contenido completo que en el iPhone se recorre deslizando.
"""
import pathlib
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import generar as g
from generar import (CHEST, CHROME, PAPA, PIG, ROOT, SHARED, PERSONAL, SKATE, SOFIA, XAVIER, av, bar, bush, coin, cut, flower, ic, land, pic, scene, tag, tile, trail)

OUT = ROOT / "design/mockups/iphone/propuestas-infantiles"
W, H = 402, 874
CSS = g.CSS + """
body{font-size:16px}h1{font-size:30px}h2{font-size:20px}h3{font-size:17.5px}.s{font-size:14.5px}
.card{border-radius:24px;padding:16px}.btn{height:56px;border-radius:21px;font-size:18px;padding:0 14px;gap:10px}
.chip{height:44px;padding:0 15px;font-size:15.5px;border-radius:22px}.lbl{font-size:16.5px;margin-bottom:8px}
.field{height:54px;border-radius:18px;padding:0 15px}.pick{border-radius:20px;padding:9px 4px;border-width:2.5px}
.scene{border-radius:26px}.mv{gap:12px;padding:10px 0}.bub{border-radius:22px;padding:13px 17px}
html{background:#FDF8F2}.p{padding:58px 18px 0;display:flex;flex-direction:column;gap:14px}.ok{width:27px;height:27px;right:-6px;top:-8px}
.sec{margin:4px 2px -4px}.tag{height:27px;font-size:13px;padding:0 10px}
"""


def status():
    return (f'<div class="abs row sb" style="top:0;left:0;right:0;height:52px;padding:14px 30px 0 40px;font-weight:700;font-size:16px;z-index:9"><span>9:41</span><span class="row g8">{ic("wifi",18)}{ic("battery.100",25)}</span></div>'
            '<div class="abs" style="top:11px;left:50%;width:122px;height:35px;margin-left:-61px;border-radius:20px;background:#000;z-index:9"></div>'
            '<div class="abs" style="bottom:8px;left:50%;width:138px;height:5px;margin-left:-69px;border-radius:3px;background:#171232;z-index:9"></div>')


def tabs(role, on):
    it = [("Inicio", "house.fill", "blue"), ("Alcancías", "star.fill", "sun"), ("Metas", "target", "coral")]
    if role == "m":
        it.pop(1)
    cells = "".join(f'<div class="col" style="align-items:center;justify-content:center;gap:3px;width:{98 if role=="a" else 116}px;height:62px;border-radius:26px;font-weight:700;font-size:13px;{"background:var(--sky)" if n==on else ""}">{tile(i,c,34)}{n}</div>' for n, i, c in it)
    return f'<div class="abs" style="left:0;right:0;bottom:0;height:128px;background:linear-gradient(rgba(253,248,242,0),#FDF8F2 45%)"></div><div class="card row abs" style="bottom:24px;left:50%;transform:translateX(-50%);border-radius:32px;padding:5px;gap:4px;box-shadow:0 8px 24px rgba(33,25,79,.18)">{cells}</div>'


def page(role, on, body):
    return f'<div class="p">{body}</div>{tabs(role, on)}{status()}'


def back(title, sub=""):
    return (f'<div class="row g12"><div class="card row" style="width:44px;height:44px;border-radius:50%;padding:0;justify-content:center;flex:none">{ic("chevron.left",17)}</div>'
            f'<div class="grow"><h1 style="font-size:26px">{title}</h1>{f"<div class=s style=margin-top:2px>{sub}</div>" if sub else ""}</div></div>')


def title(t, s):
    return f'<div style="padding:4px 2px 0"><h1>{t}</h1><div class="s" style="font-size:15.5px;margin-top:4px">{s}</div></div>'


def sec(t, link=""):
    return f'<div class="row sb sec"><h2>{t}</h2>{f"<b style=color:var(--blue);font-size:15.5px>{link}</b>" if link else ""}</div>'


def mv(p, t, sub, amt):
    plus = amt[0] == "+"
    return (f'<div class="mv">{pic(p,"#D5F6E3" if plus else "#FFE3E0",46)}<div class="grow"><b style="font-size:16.5px">{t}</b><div class="s">{sub}</div></div>'
            f'<b style="font-size:18px;white-space:nowrap;color:{"var(--green)" if plus else "#B82F31"}">{amt}</b>{ic("chevron.right",12,"#8C86A8")}</div>')


def moves(*rows):
    return f'<div class="card" style="padding:5px 15px">{"".join(mv(*r) for r in rows)}</div>'


MES, JUGO, ABU = ("💵", "Mesada semanal", "Xavier · 27 dic", "+ $ 150"), ("🧃", "Jugo", "Xavier · 27 dic", "− $ 50"), ("🎁", "Regalo de la abuela", "Sofía · 24 dic", "+ $ 200")
JUEGO, CAR, MON = ("🎮", "Meta completada: Juego", "Xavier · 20 dic", "− $ 25"), ("🚗", "Carritos", "Xavier · 18 dic", "− $ 300"), ("💰", "Encontré monedas", "Xavier · 15 dic", "+ $ 15")


def goal(p, bg, n, a, b, pct, extra=""):
    return (f'<div class="row g12">{pic(p,bg,60)}<div class="grow"><div class="row sb"><b style="font-size:17px">{n}</b><b style="color:var(--green)">{pct}%</b></div><div class="s" style="margin:2px 0 7px">$ {a} de $ {b}{extra}</div>{bar(pct,12)}</div></div>')


def two(h=62):
    return (f'<div class="row g12"><div class="btn blue grow" style="height:{h}px;font-size:16.5px;gap:8px;padding:0 8px">{ic("plus.circle.fill",24)}Poner dinero</div>'
            f'<div class="btn coral grow" style="height:{h}px;font-size:16.5px;gap:8px;padding:0 8px">{ic("pencil",21)}Anotar un gasto</div></div>')


def full(svg):
    return svg.replace('class="bg"', 'class="abs" style="inset:0;width:100%;height:100%"')


def bienvenida():
    x = "".join(flower(a, b, c, 1) for a, b, c in [(30, 560, "#FF8FA3"), (372, 548, "#FFB45E"), (205, 575, "#fff")])
    b = ('<div class="abs" style="left:0;right:0;top:78px;text-align:center;font-size:58px;font-weight:900;line-height:.93;letter-spacing:-1px;color:#fff;-webkit-text-stroke:12px #1D5FC9;paint-order:stroke fill;filter:drop-shadow(0 5px 0 rgba(20,60,140,.25))">Cofre de<br><span style="color:#FFD54A">Sueños</span></div>'
         + cut(CHEST, 238, "left:82px;top:218px") + cut(PAPA, 140, "left:0;top:372px") + cut(SOFIA, 132, "right:2px;top:374px") + bush(150, "left:-6px;top:480px") + bush(150, "right:-8px;top:480px") + cut(XAVIER, 136, "left:133px;top:408px"))
    card = (f'<div class="abs col g12" style="left:0;right:0;bottom:0;background:#fff;border-radius:38px 38px 0 0;padding:24px 22px 34px;box-shadow:0 -8px 30px rgba(33,25,79,.12)"><h1 style="text-align:center;font-size:32px">¡Bienvenidos!</h1><div class="s" style="text-align:center;font-size:16.5px">Un lugar para aprender a ahorrar en familia.</div>'
            f'<div class="btn ink">{ic("person.badge.key.fill",23)}Comenzar como administrador</div><div class="btn soft">{ic("envelope.fill",22)}Tengo una invitación</div><div class="row g8" style="justify-content:center;height:44px;font-weight:700;color:#154A96">{ic("icloud.fill",22)}¿Ya usaste la app? Recuperar acceso</div><div class="s" style="text-align:center">Vincula tu cuenta con iCloud.</div></div>')
    return full(land(W, H, .47, x)) + b + card + status()


def bank(who, name, amt, badge, bg, tone, w=""):
    small = tag("", badge, "#DDEFFF" if badge == "star.fill" else "#ECE6FF", "#154A96" if badge == "star.fill" else "#50359F")
    return (f'<div class="card" style="background:{bg};padding:13px 14px;{w}"><div class="row sb" style="align-items:flex-start">{av(who,58,tone)}{small}</div><h3 style="margin-top:8px">{name}</h3><div class="s" style="color:#4C4570">Disponible</div><div style="font-size:26px;font-weight:800;line-height:1.1">$ {amt}</div></div>')


BANKS = [(PAPA, "Mi alcancía", "800", "star.fill", "#DDEFFF", "#fff"), (XAVIER, "Xavier", "1,250", "star.fill", "#CFF6E1", "#fff"), (SOFIA, "Sofía", "640", "star.fill", "#FFE2EA", "#fff"), ("playa", "Vacaciones", "3,200", "person.2.fill", "#FFEDB8", "#fff")]


def inicio_a():
    hero = scene(366, 128, '<div class="abs" style="left:18px;top:22px"><h1 style="font-size:26px">Buenos días,<br>Papá</h1></div>' + cut(CHEST, 92, "right:92px;top:20px") + f'<div class="abs" style="right:14px;top:27px">{av(PAPA,72,"#fff")}</div>', horizon=.66, trees=False, sun=False)
    return page("a", "Inicio", hero + sec("Tus alcancías") + f'<div style="display:grid;grid-template-columns:1fr 1fr;gap:12px">{"".join(bank(*b) for b in BANKS)}</div>' + two() + sec("Actividad reciente", "Ver todos") + moves(MES, JUGO))


def alcancias():
    def c(b, gl):
        who, n, a, badge, bg, t = b
        return (f'<div class="card" style="background:{bg};padding:14px"><div class="row g12">{av(who,66,t)}<div class="grow"><h3>{n}</h3><div style="font-size:26px;font-weight:800;line-height:1.1">$ {a}</div></div>{PERSONAL if badge=="star.fill" else SHARED}</div>'
                + (f'<div class="row g12" style="margin-top:10px;background:rgba(255,255,255,.78);border-radius:16px;padding:8px 10px">{pic(gl[0],"#fff",36)}<div class="grow"><div class="row sb b" style="font-size:14.5px;margin-bottom:4px"><span>{gl[1]}</span><span>{gl[2]}%</span></div>{bar(gl[2],9)}</div></div>' if gl else "") + "</div>")
    cards = "".join(c(b, x) for b, x in zip(BANKS, [None, ("patines", "Patines", 62), ("🚲", "Bicicleta", 20), ("🏖️", "Viaje a la playa", 40)]))
    return page("a", "Alcancías", title("Tus alcancías", "Toca una para ver su dinero y sus metas.") + '<div class="row g8"><span class="chip on">Todas</span><span class="chip">Miembros</span><span class="chip">Compartidas</span></div>' + cards
                + f'<div class="btn ink">{ic("plus.circle.fill",24)}Agregar alcancía</div><div class="btn lil">{ic("envelope.fill",21)}Ver invitaciones</div>')


def detalle():
    hero = scene(366, 210, cut(PIG, 200, "right:-22px;bottom:-4px") + cut(XAVIER, 120, "right:112px;bottom:-10px") + f'<div class="bub" style="left:14px;top:14px"><div class="s b">Disponible</div><div class="xl" style="font-size:42px;color:var(--green);margin:3px 0 8px">$ 1,250</div>{PERSONAL}</div>', horizon=.6)
    pay = f'<div class="card row g12" style="background:#FFF3CF;padding:12px 14px">{tile("calendar","sun",46)}<div class="grow"><h3>Mesada semanal</h3><div class="s" style="color:#4C4570">$ 150 · Domingo</div></div><div class="btn" style="height:44px;background:#fff;color:var(--ink);font-size:15.5px">Cambiar</div></div>'
    goals = f'<div class="card col g16"><h2>Metas de ahorro</h2>{goal("patines","#FFF0C2","Patines","1,250","2,000",62)}{goal("🦕","#D5F6E3","Libro de dinosaurios","900","900",100)}<div class="s">Las metas no reservan dinero.</div></div>'
    return page("a", "Alcancías", back("Xavier") + hero + two() + pay + goals + sec("Movimientos") + moves(MES, JUGO, JUEGO) + f'<div class="btn lil">{ic("clock.arrow.circlepath",22)}Ver historial completo</div>')


FOUR = [(PAPA, "Mi alcancía", "#CFE6FF"), (XAVIER, "Xavier", "#C9F5DE"), (SOFIA, "Sofía", "#FFD8E3"), ("playa", "Vacaciones", "#BFEFF3")]


def ok(on):
    return f'<div class="ok">{ic("checkmark",12)}</div>' if on else ""


def who():
    return '<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px">' + "".join(f'<div class="pick {"on" if n=="Xavier" else ""}">{ok(n=="Xavier")}<div style="display:grid;place-items:center">{av(w,54,c)}</div><b style="display:block;margin-top:5px;font-size:13px;white-space:nowrap">{n}</b></div>' for w, n, c in FOUR) + "</div>"


def amount(v, chips, sel=""):
    return (f'<div class="row" style="border:3px solid var(--blue);border-radius:22px;height:74px;padding:0 20px;background:#F6FAFF;font-size:44px;font-weight:800">$ {v}</div><div style="display:grid;grid-template-columns:repeat({len(chips)},1fr);gap:8px;margin-top:10px">'
            + "".join(f'<span class="chip {"on" if c==sel else ""}" style="padding:0;justify-content:center">$ {c}</span>' for c in chips) + "</div>")


def concepts(items):
    return '<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px">' + "".join(f'<div class="pick {"on" if k==0 else ""}">{ok(k==0)}<div class="em" style="font-size:32px">{e}</div><b style="display:block;margin-top:5px;font-size:13px">{n}</b></div>' for k, (e, n) in enumerate(items)) + "</div>"


def date():
    return f'<div class="field"><b>Fecha</b><span class="row g8 b">{ic("calendar",20,"#1769E0")}27 dic 2026</span></div>'


def result(a, op, x, label, b, top, low):
    c = "var(--green)" if op == "+" else "#B82F31"
    return scene(366, 124, cut(PIG, 178, "right:-24px;bottom:-14px") + f'<div class="bub" style="left:12px;top:12px;width:212px;padding:12px 16px"><div class="s b">$ {a} <span style="color:{c}">{op} $ {x}</span></div><div class="s b" style="margin-top:4px">{label}</div><div style="font-size:33px;font-weight:800;line-height:1.05">$ {b}</div></div>', horizon=.6, trees=False, sun=False, clouds=False, top=top, low=low)


def deposito():
    return page("a", "Inicio", back("Poner dinero", "¡Cada aporte cuenta! Es dinero ficticio.") + f'<div><div class="lbl">¿En qué alcancía?</div>{who()}</div><div><div class="lbl">Importe</div>{amount("150",["50","100","150","200"],"150")}</div>'
                f'<div><div class="lbl">Concepto</div>{concepts([("💵","Mesada semanal"),("🎁","Regalo"),("🎂","Cumple­años"),("💰","Otro")])}</div>{date()}' + result("1,250", "+", "150", "Xavier tendrá", "1,400", "#8CCBFF", "#E3F5FF")
                + f'<div class="btn blue" style="height:62px">{ic("checkmark.circle.fill",25)}Completar depósito</div>')


def gasto(role):
    a = role == "a"
    pick = f'<div><div class="lbl">¿De qué alcancía?</div>{who()}</div>' if a else f'<div class="field" style="height:62px"><b>Tu alcancía</b><span class="row g8 b">{av(XAVIER,46,"#C9F5DE")}Xavier</span></div>'
    return page(role, "Inicio", back("Anotar un gasto", "Guarda un gasto ficticio.") + pick + f'<div><div class="lbl">{"Importe" if a else "¿Cuánto gastaste?"}</div>{amount("50",["25","50","100","200"],"50")}</div>'
                f'<div><div class="lbl">{"Concepto" if a else "¿En qué lo gastaste?"}</div>{concepts([("🧃","Merienda"),("🧸","Juguete"),("📚","Libro"),("🎁","Regalo")])}<div class="field b" style="margin-top:10px">Merienda{ic("pencil",19,"#635C85")}</div></div>{date()}'
                + result("1,250", "−", "50", "A Xavier le quedarán" if a else "Te quedarán", "1,200", "#FFC9B8", "#FFF1DF") + f'<div class="btn coral" style="height:62px">{ic("checkmark.circle.fill",25)}Completar gasto</div>')


def metas_a():
    def c(p, bg, w, wc, n, a, b, pct):
        im = f'<img src="{SKATE}" style="height:92px">' if p == "patines" else f'<span class="em" style="font-size:66px">{p}</span>'
        label = "Compartida" if w == "playa" else ("Xavier" if w == XAVIER else "Sofía")
        return (f'<div class="card" style="padding:12px"><div class="row g12" style="align-items:stretch"><div style="width:124px;border-radius:18px;background:{bg};display:grid;place-items:center;overflow:hidden">{im}</div><div class="grow"><div class="row g8 s b">{av(w,30,wc)}{label}</div><div class="row sb" style="margin-top:4px"><h3>{n}</h3></div>'
                f'<div class="s" style="margin:2px 0 7px">$ {a} de $ {b} · <b style="color:var(--green)">{pct}%</b></div>{bar(pct,12)}</div></div><div class="row g8" style="margin-top:12px"><div class="btn soft grow" style="height:46px;font-size:15.5px">Ver la meta</div><div class="btn lil grow" style="height:46px;font-size:15.5px">Cuánto ahorrar</div></div></div>')
    return page("a", "Metas", title("Metas de ahorro", "Cada paso te acerca a lo que quieres lograr.") + '<div class="row g8"><span class="chip on">Todas</span><span class="chip">Xavier</span><span class="chip">Sofía</span></div>'
                + f'<div class="btn ink">{ic("plus.circle.fill",24)}Crear una meta</div>' + sec("En camino") + c("patines", "#FFE9A8", XAVIER, "#C9F5DE", "Patines", "1,250", "2,000", 62) + c("🚲", "#FFD8E3", SOFIA, "#FFD8E3", "Bicicleta", "640", "3,200", 20) + c("🏖️", "#BFEFF3", "playa", "", "Viaje a la playa", "3,200", "8,000", 40)
                + sec("Completadas") + f'<div class="card row g12">{pic("🎮","#D5F6E3",50)}<div class="grow"><h3>Juego</h3><div class="s">Meta completada · $ 25</div></div>{tile("checkmark","green",36)}</div>')


def historial(role):
    a = role == "a"
    hero = scene(366, 108, f'<div class="abs" style="left:16px;top:20px;width:190px"><h2>Entra y sale</h2><div style="font-weight:600;font-size:14.5px;margin-top:3px">Verde entra (+).<br>Rojo sale (−).</div></div>' + cut(PIG, 130, "right:74px;bottom:0") + cut(PAPA if a else XAVIER, 98, "right:4px;bottom:-6px"), horizon=.68, trees=False, sun=False)
    f = f'<div class="card" style="padding:12px 14px"><div class="row sb" style="margin-bottom:10px"><h3>Filtros</h3><b style="color:var(--blue);font-size:15px">Limpiar</b></div><div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px">' + "".join(f'<div class="field col" style="height:58px;align-items:flex-start;justify-content:center;gap:1px;padding:0 11px"><span class="s" style="font-size:13px">{n}</span><span class="row g8 b" style="font-size:15px">{v}{ic("chevron.up.chevron.down",11)}</span></div>' for n, v in [("Alcancía", "Todas"), ("Movimiento", "Todos"), ("Período", "Todos")]) + "</div></div>"
    rest = ([ABU] if a else []) + [("🏖️", "Aporte de la familia", "Vacaciones · 23 dic", "+ $ 500"), JUEGO, CAR, MON]
    return page(role, "Inicio", back("Movimientos de la familia" if a else "Mis movimientos").replace("font-size:26px", "font-size:23px" if a else "font-size:26px") + hero + f + sec("Hoy") + moves(("💵", "Mesada semanal", "Xavier", "+ $ 150"), ("🧃", "Jugo", "Xavier", "− $ 50")) + sec("Anteriores") + moves(*rest))


def perfil(role):
    a = role == "a"
    me, n, kind = (PAPA, "Papá", "AnimalAdminHombre") if a else (XAVIER, "Xavier", "AnimalMiembroChico")
    grid = "".join(f'<div class="pick {"on" if k==1 else ""}" style="padding:7px 0">{ok(k==1)}<div style="display:grid;place-items:center">{av(kind+str(k),68,c)}</div></div>' for k, c in zip(range(1, 7), ["#CFE6FF", "#C9F5DE", "#FFD8E3", "#FFE9A8", "#ECE6FF", "#BFEFF3"]))
    top = f'<div class="card" style="padding:0 0 16px;overflow:hidden"><div class="scene" style="height:132px;border-radius:0">{land(366,132,.6)}<div class="abs" style="left:127px;top:10px">{av(me,112,"#fff")}</div></div><div style="padding:10px 16px 0"><h1 style="text-align:center;font-size:26px">{n}</h1><div style="text-align:center;margin:4px 0 12px">{tag("Administrador" if a else "Miembro","person.fill")}</div><div class="lbl">Elige tu avatar</div><div style="display:grid;grid-template-columns:repeat(3,1fr);gap:9px">{grid}</div><div class="btn soft" style="height:48px;margin:12px 0;font-size:16px">{ic("camera.fill",20)}Usar una foto</div><div class="field"><span class="s b">{"Nombre para el saludo" if a else "Nombre de mi alcancía"}</span><b>{n}</b></div><div class="field" style="margin:10px 0 12px"><span class="s b">Año de nacimiento</span><b>{"1984" if a else "2013"}</b></div><div class="btn ink">{ic("checkmark.circle.fill",22)}Aplicar cambios</div></div></div>'
    ops = [("person.2.fill", "lila", "Administrar familia" if a else "Mi familia")] + ([("list.bullet", "sun", "Conceptos de depósito")] if a else []) + [("bell.fill", "coral", "Configurar notificaciones"), ("icloud.fill", "blue", "Sincronización"), ("globe", "teal", "Idioma: Español")]
    lst = '<div class="card" style="padding:4px 14px">' + "".join(f'<div class="mv">{tile(i,c,42)}<b class="grow">{t}</b>{ic("chevron.right",13,"#8C86A8")}</div>' for i, c, t in ops) + "</div>"
    end = f'<div class="btn lil">{ic("rectangle.portrait.and.arrow.right",21)}Cerrar sesión</div>' + (f'<div class="btn" style="background:#fff;color:#B82F31;box-shadow:inset 0 0 0 3px #FFD0CC">{ic("trash.fill",20)}Borrar datos de la familia</div>' if a else "")
    return page(role, "Inicio", back("Mi perfil") + top + lst + end)


def camino(h, compact="", w=366):
    ex, ov = trail(w, h, 62, XAVIER, "patines", "1,250", "2,000")
    return scene(w, h, ov.replace("height:40px;border-radius:20px;font-size:18px", "height:30px;border-radius:15px;font-size:15px") + compact, horizon=.38, extra=ex, trees=False, sun=False)


def inicio_m():
    hero = scene(366, 286, f'<h1 class="abs" style="left:18px;top:18px">¡Hola, Xavier!</h1><div class="abs" style="right:12px;top:12px">{av(XAVIER,50,"#fff")}</div><div class="bub" style="left:16px;top:70px"><b>Dinero que tienes</b><div class="xl" style="font-size:52px;color:var(--green);margin-top:4px">$ 1,250</div></div>' + cut(XAVIER, 146, "left:34px;bottom:-14px") + cut(PIG, 232, "right:-24px;bottom:-8px"), horizon=.56, sun=False)
    sh = f'<div class="card row g12" style="background:#FFF3CF;padding:12px 14px">{av("playa",56)}<div class="grow"><h3>Vacaciones</h3><div style="font-size:22px;font-weight:800">$ 3,200</div></div>{SHARED}</div>'
    meta = f'<div class="card" style="padding:12px"><div class="row sb" style="padding:0 4px 10px"><h2>Mi meta: Patines</h2><b style="color:var(--green);font-size:18px">62%</b></div>{camino(168, w=342).replace("height:168px;","height:168px;margin:0 -2px;border-radius:18px;")}<div class="row g8" style="margin-top:10px"><div class="btn soft grow" style="height:48px;font-size:15.5px">Ver mi meta</div><div class="btn lil grow" style="height:48px;font-size:15.5px">Cuánto ahorrar</div></div></div>'
    return page("m", "Inicio", hero + f'<div class="btn coral" style="height:68px;font-size:21px">{ic("pencil",27)}Anotar un gasto</div>' + sh + meta + sec("Movimientos recientes") + moves(MES, JUGO) + f'<div class="btn soft">{ic("clock.arrow.circlepath",21)}Ver mis movimientos</div>')


def metas_m():
    def c(p, bg, n, s, pct, badge, b):
        return f'<div class="card" style="padding:14px"><div class="row g12">{pic(p,bg,64)}<div class="grow">{badge}<h3 style="margin-top:4px">{n}</h3><div class="s">{s}</div></div></div><div style="margin:11px 0">{bar(pct,13)}</div>{b}</div>'
    return page("m", "Metas", title("Mis metas", "Cada paso te acerca a lo que quieres lograr.") + f'<div class="btn ink">{ic("plus.circle.fill",24)}Crear mi meta</div>' + sec("En camino")
                + f'<div class="card" style="padding:12px"><div class="row sb" style="padding:0 4px 10px"><h2>Patines</h2><b class="s">Te faltan $ 750</b></div>{camino(196, w=342)}<div class="row g8" style="margin-top:10px"><div class="btn blue grow" style="height:50px;font-size:16px">Ver mi meta</div><div class="btn soft grow" style="height:50px;font-size:16px">Cuánto ahorrar</div></div></div>'
                + c("🦕", "#D5F6E3", "Libro de dinosaurios", "$ 900 de $ 900", 100, tag("¡Ya te alcanza!", "sparkles", "#C9F5DE", "#0A5C35"), f'<div class="btn" style="height:50px;background:#12804D;font-size:16px">{ic("checkmark.seal.fill",21)}Ver mi meta</div>')
                + c("🏖️", "#D6F4F6", "Viaje a la playa", "$ 3,200 de $ 8,000", 40, SHARED, '<div class="btn soft" style="height:50px;font-size:16px">Ver la meta</div>')
                + sec("Completadas") + f'<div class="card row g12">{pic("🎮","#D5F6E3",50)}<div class="grow"><h3>Juego</h3><div class="s">Meta completada · $ 25</div></div>{tile("checkmark","green",36)}</div>')


def meta_m():
    def st(l, v, bg):
        return f'<div class="grow" style="background:{bg};border-radius:20px;padding:11px 6px;text-align:center"><div class="s b" style="color:#4C4570;font-size:14px">{l}</div><div style="font-size:21px;font-weight:800">$ {v}</div></div>'
    return page("m", "Metas", back("Patines", "Fecha deseada: 31 ene 2027") + camino(262, '<div class="bub" style="left:12px;top:12px"><div class="s b">Estás en camino</div><div class="xl" style="font-size:36px;color:var(--green)">62%</div></div>')
                + f'<div class="row g8">{st("Tienes","1,250","#CFF6E1")}{st("Te falta","750","#FFE7E3")}{st("Cuesta","2,000","#FFF0C2")}</div><div class="btn blue">{ic("calendar",22)}Ver cuánto ahorrar</div><div class="btn soft">{ic("pencil",20)}Editar meta</div><div class="btn off">{ic("checkmark.seal.fill",22)}¡Logré mi meta!</div><div class="s" style="text-align:center;margin-top:-4px">Podrás completar esta meta cuando tengas suficiente dinero disponible.</div>')


def plan_m():
    hero = scene(366, 190, cut(XAVIER, 128, "left:-8px;bottom:-12px") + cut(SKATE, 158, "right:-24px;bottom:0") + '<div class="bub" style="left:93px;top:14px;width:180px;text-align:center"><b>Cada semana</b><div class="xl" style="font-size:46px;color:var(--green);margin:3px 0">$ 150</div><div class="s b">durante 5 semanas</div></div>', horizon=.6, sun=False, trees=False)
    wk = "".join(f'<div class="mv" style="padding:8px 0"><svg width="42" height="44">{coin(21,20,18)}</svg><div class="grow"><b>Semana {k}</b><div class="s">{d}</div></div><div style="text-align:right"><b style="color:var(--green);font-size:18px">+ $ 150</b><div class="s">Llegas a $ {v}</div></div></div>' for k, d, v in [(1, "3 ene", "1,400"), (2, "10 ene", "1,550"), (3, "17 ene", "1,700"), (4, "24 ene", "1,850"), (5, "31 ene", "2,000")])
    return page("m", "Metas", back("Cuánto ahorrar", "Patines · Te faltan $ 750") + hero + sec("Tu plan, semana por semana") + f'<div class="card" style="padding:4px 15px">{wk}</div><div class="card" style="background:var(--sky);font-size:15.5px;font-weight:600">Este plan es una idea. La meta no guarda ni aparta tu dinero.</div>')


def crear_m():
    pics = "".join(f'<div class="pick {"on" if k==1 else ""}" style="height:64px;display:grid;place-items:center;padding:0">{ok(k==1)}<span class="em" style="font-size:36px">{e}</span></div>' for k, e in enumerate(["🎮", "🔭", "🚲", "📚", "🧸", "⚽️", "🎨", "🎁"]))
    prev = scene(366, 132, cut(XAVIER, 118, "right:4px;bottom:-12px") + f'<div class="bub" style="left:12px;top:12px;width:232px;padding:11px 15px"><b>🔭 Telescopio</b><div class="s" style="margin:3px 0 6px">$ 1,250 de $ 1,850</div>{bar(68,11)}<b style="display:block;margin-top:7px;font-size:15px">Te faltan $ 600</b></div>', horizon=.6, trees=False, sun=False, clouds=False, top="#A99BF5", low="#FFE9D6")
    sw = '<span style="width:56px;height:33px;border-radius:17px;background:var(--blue);padding:3px"><i style="display:block;width:27px;height:27px;border-radius:50%;background:#fff;margin-left:23px"></i></span>'
    return page("m", "Metas", back("Crear mi meta", "Piensa en algo que quieras lograr.") + f'<div><div class="lbl">¿Qué quieres lograr?</div><div class="field b" style="font-size:18px">Telescopio</div></div><div><div class="lbl">Elige un dibujo</div><div style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px">{pics}</div></div><div><div class="lbl">¿Cuánto cuesta?</div>{amount("1,850",["500","1,000","2,000"])}</div>'
                f'<div class="field"><b>Elegir fecha deseada</b>{sw}</div><div class="field"><b>¿Cuándo?</b><span class="row g8 b">{ic("calendar",20,"#1769E0")}24 ene 2027</span></div>' + prev + f'<div class="btn blue" style="height:62px">{ic("checkmark.circle.fill",25)}Guardar meta</div>')


def celebra():
    import random
    random.seed(7)
    conf = "".join(f'<rect x="{random.randint(0,W)}" y="{random.randint(50,640)}" width="{random.randint(7,12)}" height="{random.randint(6,15)}" rx="3" fill="{random.choice(["#FF8FA3","#FFC72E","#4FA0FF","#4BD48D","#A78BFA"])}"/>' for _ in range(46))
    return (full(land(W, H, .6, conf, top="#9ED2FF", low="#FFF2CF")) + '<div class="abs" style="left:0;right:0;top:92px;text-align:center;font-size:55px;font-weight:900;line-height:1;letter-spacing:-1px;color:#FFD54A;-webkit-text-stroke:13px #6D3FC4;paint-order:stroke fill;filter:drop-shadow(0 5px 0 rgba(60,20,120,.25))">¡Meta<br>completada!</div>'
            + '<div class="abs" style="left:21px;top:220px;width:360px;height:360px;border-radius:50%;background:radial-gradient(#FFF3B0 20%,rgba(255,243,176,0) 70%)"></div>' + cut(CHEST, 300, "left:51px;top:232px") + cut(XAVIER, 178, "left:8px;top:476px") + cut(PIG, 236, "right:-18px;top:492px")
            + '<div class="bub" style="left:18px;right:18px;bottom:40px;text-align:center;padding:20px"><h2>Libro de dinosaurios</h2><div class="s b" style="font-size:16px;margin:4px 0 14px">Gastaste $ 900 · Te quedan $ 350</div><div class="btn blue">¡Sigue ahorrando!</div></div>' + status())


S = {"administrador/01-bienvenida": (bienvenida, H), "administrador/02-inicio": (inicio_a, 0), "administrador/03-alcancias": (alcancias, 0), "administrador/04-detalle-alcancia": (detalle, 0), "administrador/05-poner-dinero": (deposito, 0),
     "administrador/06-anotar-gasto": (lambda: gasto("a"), 0), "administrador/07-metas": (metas_a, 0), "administrador/08-movimientos": (lambda: historial("a"), 0), "administrador/09-perfil": (lambda: perfil("a"), 0),
     "miembro/01-inicio": (inicio_m, 0), "miembro/02-metas": (metas_m, 0), "miembro/03-detalle-meta": (meta_m, 0), "miembro/04-cuanto-ahorrar": (plan_m, 0), "miembro/05-crear-meta": (crear_m, 0), "miembro/06-anotar-gasto": (lambda: gasto("m"), 0),
     "miembro/07-movimientos": (lambda: historial("m"), 0), "miembro/08-perfil": (lambda: perfil("m"), 0), "miembro/09-meta-completada": (celebra, H)}


def summary(role):
    files = sorted((OUT / role).glob("[0-9]*.png"))
    cells = "".join(f'<div><img src="{f.as_uri()}" style="width:350px;border-radius:30px;display:block;box-shadow:0 8px 24px rgba(33,25,79,.2)"><b style="display:block;margin-top:10px;font-size:20px">{f.stem[3:].replace("-", " ").capitalize()}</b></div>' for f in files)
    return f'<div style="padding:40px;background:#EAF3FF;min-height:100%"><h1 style="margin-bottom:26px;font-size:40px">Cofre de Sueños para iPhone · {role.capitalize()}</h1><div style="display:flex;flex-wrap:wrap;gap:30px;align-items:flex-start">{cells}</div></div>'


def chrome(tmp, key, html, w, h, args):
    f = pathlib.Path(tmp) / f"{key}.html"
    f.write_text(f'<!doctype html><html lang="es"><meta charset="utf-8"><style>:root{{--w:{w}px;--h:{h}px}}{CSS}body{{margin:0 {max(0,(500-w)//2)}px}}</style><body>{html}</body></html>', encoding="utf-8")
    return subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files", f"--user-data-dir={tmp}/{key}", f"--window-size={max(w,500)},{h}", *args, f.as_uri()], capture_output=True, text=True, timeout=90, check=True).stdout


def chrome_height(tmp, html):
    probe = html.replace("min-height:100%", "") + '<script>addEventListener("load",()=>{document.title=Math.ceil(document.body.firstElementChild.getBoundingClientRect().height)})</script>'
    return int(chrome(tmp, "resumen", probe, 1970, 1000, ["--dump-dom"]).split("<title>")[1].split("<")[0])


if __name__ == "__main__":
    want = sys.argv[1:]
    for r in ("administrador", "miembro"):
        (OUT / r).mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(4) as pool:
        def frame(name, html, w, h, scale):
            # Chrome no abre ventanas de menos de 500 puntos: se centra la pantalla y se recorta.
            key = name.replace("/", "-")
            chrome(tmp, key, html, w, h, [f"--force-device-scale-factor={scale}", f"--screenshot={OUT / (name + '.png')}"])
            if w < 500:
                subprocess.run(["sips", "-c", str(h * scale), str(w * scale), str(OUT / (name + ".png"))], capture_output=True, check=True)

        def heights(pages):
            """Mide todas las pantallas en una sola carga de Chrome."""
            probe = "".join(f'<section style="width:{W}px">{x}</section>' for x in pages)
            probe += '<script>addEventListener("load",()=>{document.title=[...document.querySelectorAll("section>*:first-child")].map(e=>Math.ceil(e.getBoundingClientRect().height)).join()})</script>'
            dom = chrome(tmp, f"medir-{len(pages)}", probe, 2000, H, ["--dump-dom"])
            return [int(x) for x in dom.split("<title>")[1].split("<")[0].split(",")]

        chosen = [(n, fn(), h) for n, (fn, h) in S.items() if not want or any(x in n for x in want)]
        sizes = heights([x[1] for x in chosen])

        def render(item):
            (name, html, h), size = item
            h = h or max(H, size + 118)
            frame(name, html, W, h, 3)
            return f"{name} {h}"

        for done in pool.map(render, zip(chosen, sizes)):
            print(done)
        for role in ("administrador", "miembro"):
            html = summary(role)
            frame(f"resumen-iphone-{role}", html, 1970, chrome_height(tmp, html), 1)
