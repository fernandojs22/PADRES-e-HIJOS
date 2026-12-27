#!/usr/bin/env python3
"""Genera las propuestas infantiles para iPad (HTML -> PNG con Chrome).

Uso: python3 generar.py [nombre ...]
Sin argumentos genera todas las pantallas. Requiere Google Chrome en macOS.
Los nombres, saldos y fechas son ficticios.
"""
import pathlib
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent
ROOT = HERE.parents[4]
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
R = (HERE / "recursos").as_uri()
CHEST = (ROOT / "design/assets/icons/cofre-bienvenida-transparente.png").as_uri()
PIG = (ROOT / "design/assets/mascot/tito-alcancia.png").as_uri()
SKATE = (ROOT / "design/assets/goals/patines.png").as_uri()

PAPA, XAVIER, SOFIA = "AnimalAdminHombre1", "AnimalMiembroChico1", "AnimalMiembroChica3"

CSS = """
@font-face{font-family:"SFR";src:url(file:///System/Library/Fonts/SFNSRounded.ttf);font-weight:100 900}
*{box-sizing:border-box;margin:0;padding:0}
:root{--ink:#21194F;--mute:#635C85;--blue:#1769E0;--sky:#DDEFFF;--mint:#C9F5DE;--green:#08703D;
--coral:#D8403F;--rose:#FFE3E0;--sun:#FFE9A8;--lila:#ECE6FF;--cream:#FDF8F2;--line:#E9E4F2}
body{width:var(--w);height:var(--h);font-family:SFR,ui-rounded,system-ui,sans-serif;color:var(--ink);
background:var(--cream);overflow:hidden;position:relative;font-size:18px;line-height:1.25;-webkit-font-smoothing:antialiased}
.abs{position:absolute}.row{display:flex;align-items:center}.col{display:flex;flex-direction:column}.grow{flex:1;min-width:0}
.sb{justify-content:space-between}.g8{gap:8px}.g12{gap:12px}.g16{gap:16px}.g20{gap:20px}
h1{font-size:40px;font-weight:800;letter-spacing:-.4px;line-height:1.08}h2{font-size:25px;font-weight:800}h3{font-size:20px;font-weight:700}
.s{font-size:16px;color:var(--mute);font-weight:500}.b{font-weight:700}.xl{font-size:62px;font-weight:800;letter-spacing:-1px;line-height:1}
.card{background:#fff;border-radius:28px;box-shadow:0 6px 0 rgba(33,25,79,.05),0 12px 28px rgba(33,25,79,.06);padding:22px}
.i{display:inline-block;background:currentColor;-webkit-mask:var(--m) center/contain no-repeat;flex:none}
.tile{border-radius:18px;display:grid;place-items:center;flex:none;box-shadow:inset 0 -4px 0 rgba(0,0,0,.09),inset 0 3px 0 rgba(255,255,255,.45)}
.btn{height:64px;border-radius:24px;display:flex;align-items:center;justify-content:center;gap:12px;font-weight:800;font-size:20px;color:#fff;
box-shadow:inset 0 -5px 0 rgba(0,0,0,.17);white-space:nowrap;padding:0 24px}
.ink{background:var(--ink)}.blue{background:var(--blue)}.coral{background:var(--coral)}
.soft{background:var(--sky);color:var(--ink);box-shadow:inset 0 -4px 0 rgba(23,105,224,.12)}
.lil{background:var(--lila);color:var(--ink);box-shadow:inset 0 -4px 0 rgba(33,25,79,.07)}
.off{background:#E4E0EC;color:#6E6888;box-shadow:none}
.chip{height:48px;border-radius:24px;padding:0 20px;display:inline-flex;align-items:center;gap:10px;font-weight:700;font-size:17px;background:#fff;
border:2px solid var(--line);white-space:nowrap}.chip.on{background:var(--blue);border-color:var(--blue);color:#fff}
.tag{height:30px;border-radius:15px;padding:0 12px;display:inline-flex;align-items:center;gap:7px;font-weight:700;font-size:14.5px;white-space:nowrap}
.av{border-radius:50%;overflow:hidden;flex:none;position:relative;border:4px solid #fff;box-shadow:0 4px 10px rgba(33,25,79,.12)}
.av img{position:absolute;width:104%;left:-2%;top:5%}
.bar{height:16px;border-radius:9px;background:#E8E4F0;overflow:hidden}.bar i{display:block;height:100%;border-radius:9px;background:linear-gradient(#36C77B,#0F9A57)}
.mv{display:flex;align-items:center;gap:16px;padding:13px 0;border-bottom:2px solid var(--line)}.mv:last-child{border:0}
.field{border:2px solid var(--line);border-radius:22px;background:#FBFAFF;padding:0 20px;height:66px;display:flex;align-items:center;justify-content:space-between;gap:12px}
.lbl{font-weight:700;font-size:18px;margin-bottom:10px}
.pick{border:3px solid var(--line);border-radius:24px;background:#fff;padding:12px;text-align:center;position:relative}
.pick.on{border-color:var(--blue);background:#EFF6FF}
.ok{position:absolute;right:-9px;top:-11px;width:32px;height:32px;border-radius:50%;background:var(--blue);color:#fff;display:grid;place-items:center;border:3px solid #fff}
.em{line-height:1;font-family:"Apple Color Emoji"}
.side{position:absolute;left:0;top:0;bottom:0;width:236px;overflow:hidden}
.nav{height:60px;white-space:nowrap;border-radius:22px;display:flex;align-items:center;gap:14px;padding:0 14px;font-weight:700;font-size:19px;margin-bottom:8px}
.nav.on{background:#fff;box-shadow:0 5px 14px rgba(33,25,79,.12)}
.main{position:absolute;left:236px;right:0;top:0;bottom:0;padding:44px 32px 30px}
.stat{position:absolute;top:0;left:0;right:0;height:30px;padding:6px 24px;display:flex;justify-content:space-between;font-weight:600;font-size:14px;z-index:9}
.scene{position:relative;overflow:hidden;border-radius:32px}
.scene>svg.bg{position:absolute;inset:0;width:100%;height:100%}
.home{position:absolute;bottom:8px;left:50%;width:300px;height:5px;margin-left:-150px;border-radius:3px;background:#171232;z-index:9}
.bub{background:#fff;border-radius:26px;padding:18px 24px;box-shadow:0 8px 20px rgba(33,25,79,.13);position:absolute}
"""


def ic(name, size=24, color="inherit"):
    return f'<span class="i" style="--m:url({R}/simbolos/{name}.png);width:{size}px;height:{size}px;color:{color}"></span>'


COLORS = {
    "blue": ("#4FA0FF", "#1769E0"), "green": ("#4BD48D", "#12965A"), "coral": ("#FF8C80", "#DD4644"),
    "sun": ("#FFCF4A", "#F29A0C"), "lila": ("#A78BFA", "#6D4BD8"), "ink": ("#4A3E94", "#21194F"), "teal": ("#4CCFD8", "#1390A3"),
}


def tile(name, color="blue", size=52):
    a, b = COLORS[color]
    return f'<div class="tile" style="width:{size}px;height:{size}px;border-radius:{size*.33:.0f}px;background:linear-gradient({a},{b});color:#fff">{ic(name, int(size*.52))}</div>'


def pic(em, bg="#FFF0C2", size=64):
    inner = f'<img src="{SKATE}" style="width:{size*1.1:.0f}px;margin-left:-{size*.05:.0f}px">' if em == "patines" else f'<span class="em" style="font-size:{size*.6:.0f}px">{em}</span>'
    return f'<div class="tile" style="width:{size}px;height:{size}px;border-radius:{size*.3:.0f}px;background:{bg};box-shadow:none;overflow:hidden">{inner}</div>'


def av(who, size=64, bg="#CFE6FF"):
    if who == "playa":
        return f'<div class="av" style="width:{size}px;height:{size}px;background:#BFEFF3;display:grid;place-items:center"><span class="em" style="font-size:{size*.52:.0f}px">🏖️</span></div>'
    return f'<div class="av" style="width:{size}px;height:{size}px;background:{bg}"><img src="{R}/{who}.png"></div>'


def cut(src, w, style):
    url = src if src.startswith("file") else f"{R}/{src}.png"
    return f'<img class="abs" src="{url}" style="width:{w}px;{style}">'


def tag(text, icon="", bg="#DDEFFF", color="#154A96"):
    return f'<span class="tag" style="background:{bg};color:{color}">{ic(icon, 15) if icon else ""}{text}</span>'


PERSONAL = tag("Personal", "star.fill")
SHARED = tag("Compartida", "person.2.fill", "#ECE6FF", "#50359F")


def bar(p, h=16):
    return f'<div class="bar" style="height:{h}px"><i style="width:{p}%"></i></div>'


# ---------- Paisajes propios en SVG ----------
def tree(x, y, s=1, c="#5CC47E"):
    d = {"#5CC47E": "#3FA866", "#7BD08A": "#57B56D", "#49B5A0": "#2F9684"}.get(c, "#3FA866")
    return (f'<g transform="translate({x} {y}) scale({s})"><ellipse cx="0" cy="3" rx="34" ry="7" fill="#000" opacity=".08"/>'
            f'<rect x="-6" y="-42" width="12" height="44" rx="5" fill="#B07A4B"/><circle cx="-19" cy="-54" r="24" fill="{d}"/>'
            f'<circle cx="19" cy="-54" r="24" fill="{d}"/><circle cx="0" cy="-72" r="31" fill="{c}"/><circle cx="-9" cy="-82" r="10" fill="#fff" opacity=".22"/></g>')


def cloud(x, y, s=1, o=.95):
    return (f'<g transform="translate({x} {y}) scale({s})" fill="#fff" opacity="{o}"><circle cx="0" cy="0" r="22"/><circle cx="28" cy="-13" r="29"/>'
            '<circle cx="62" cy="-3" r="24"/><rect x="-20" y="-2" width="104" height="25" rx="12.5"/></g>')


def flower(x, y, c="#FF8FA3", s=1):
    pet = "".join(f'<circle cx="{dx}" cy="{dy}" r="5" fill="{c}"/>' for dx, dy in [(0, -6), (6, -1), (4, 6), (-4, 6), (-6, -1)])
    return f'<g transform="translate({x} {y}) scale({s})"><path d="M0 6V22" stroke="#3FA866" stroke-width="3"/>{pet}<circle r="4" fill="#FFD85A"/></g>'


def coin(x, y, r=20):
    return (f'<g transform="translate({x} {y}) scale({r/20})"><circle cy="3" r="20" fill="#D98A00"/><circle r="20" fill="#FFC72E"/><circle r="15" fill="#FFDB6B"/>'
            '<path d="M0-9 2.7-3 9-2.6 4.2 1.6 5.8 8 0 4.5-5.8 8-4.2 1.6-9-2.6-2.7-3Z" fill="#E99A00"/></g>')


def bush(w, style):
    """Arbusto que apoya los bustos de los avatares en el paisaje."""
    return (f'<svg class="abs" viewBox="0 0 300 90" style="width:{w}px;{style}"><g fill="#3FA866"><circle cx="45" cy="58" r="32"/><circle cx="255" cy="58" r="32"/><circle cx="100" cy="48" r="38"/><circle cx="200" cy="48" r="38"/>'
            '<circle cx="150" cy="44" r="42"/><rect x="14" y="54" width="272" height="36" rx="18"/></g><g fill="#58C07A"><circle cx="70" cy="66" r="26"/><circle cx="125" cy="60" r="30"/><circle cx="182" cy="62" r="30"/><circle cx="235" cy="67" r="25"/>'
            '<rect x="24" y="64" width="252" height="26" rx="13"/></g><circle cx="92" cy="58" r="6" fill="#FFD0DA"/><circle cx="160" cy="50" r="6" fill="#fff"/><circle cx="222" cy="64" r="6" fill="#FFE08A"/></svg>')


N = [0]


def land(w, h, horizon=.62, extra="", rainbow=False, top="#8CCBFF", low="#E3F5FF", sun=True, trees=True, clouds=True):
    N[0] += 1
    n, y = N[0], h * horizon
    o = [f'<svg class="bg" viewBox="0 0 {w} {h}" preserveAspectRatio="xMidYMax slice"><defs><linearGradient id="s{n}" x2="0" y2="1"><stop stop-color="{top}"/><stop offset="1" stop-color="{low}"/></linearGradient>'
         f'<linearGradient id="a{n}" x2="0" y2="1"><stop stop-color="#A6E3A0"/><stop offset="1" stop-color="#7CCF86"/></linearGradient>'
         f'<linearGradient id="b{n}" x2="0" y2="1"><stop stop-color="#8FDB8E"/><stop offset="1" stop-color="#5DBE78"/></linearGradient></defs><rect width="{w}" height="{h}" fill="url(#s{n})"/>']
    if sun:
        o.append(f'<circle cx="{w*.9}" cy="{h*.16}" r="{h*.17}" fill="#FFF3C4" opacity=".55"/><circle cx="{w*.9}" cy="{h*.16}" r="{h*.1}" fill="#FFDD6E"/>')
    if rainbow:
        cx, r = w * .5, h * .56
        for k, c in enumerate(["#FFA7A0", "#FFD08A", "#FFF0A0", "#B5EBB8", "#A9D3FF", "#CFBFFF"]):
            o.append(f'<circle cx="{cx}" cy="{y+20}" r="{r-k*13}" fill="none" stroke="{c}" stroke-width="13" opacity=".7"/>')
    if clouds:
        o += [cloud(w * .1, h * .2, h / 420 + .25), cloud(w * .43, h * .13, h / 520 + .2, .8), cloud(w * .7, h * .27, h / 480 + .2, .85)]
    o.append(f'<path d="M0 {y+15}Q{w*.16} {y-h*.13} {w*.36} {y+8}T{w*.72} {y-4}T{w} {y-h*.05}V{h}H0Z" fill="#C3ECBE"/>')
    if trees:
        k = max(.42, h / 720)
        o += [tree(w * .07, y + 12, k, "#7BD08A"), tree(w * .13, y + 4, k * .8, "#49B5A0"), tree(w * .8, y + 8, k * .85, "#49B5A0"), tree(w * .95, y + 12, k * 1.05, "#7BD08A")]
    o.append(f'<path d="M0 {y+h*.1}Q{w*.25} {y-h*.02} {w*.52} {y+h*.1}T{w} {y+h*.05}V{h}H0Z" fill="url(#a{n})"/>')
    o.append(f'<path d="M0 {y+h*.25}Q{w*.3} {y+h*.13} {w*.6} {y+h*.24}T{w} {y+h*.2}V{h}H0Z" fill="url(#b{n})"/>')
    return "".join(o) + extra + "</svg>"


def scene(w, h, body="", style="", **k):
    return f'<div class="scene" style="height:{h}px;{style}">{land(w, h, **k)}{body}</div>'


# ---------- Estructura ----------
def status():
    return f'<div class="stat"><span>9:41&nbsp; dom 27 dic</span><span class="row g8">{ic("wifi",16)}<span>100%</span>{ic("battery.100",22)}</span></div><div class="home"></div>'


def side(role, on):
    items = [("Inicio", "house.fill", "blue"), ("Alcancías", "star.fill", "sun"), ("Metas", "target", "coral")]
    if role == "m":
        items.pop(1)
    nav = "".join(f'<div class="nav {"on" if on == n else ""}">{tile(i, c, 40)}{n}</div>' for n, i, c in items)
    who, name, sub = (PAPA, "Mi perfil", "Administrador") if role == "a" else (XAVIER, "Mi perfil", "Xavier")
    top, low = ("#E6E9FF", "#D3E6FF") if role == "a" else ("#A9D8FF", "#E3F5FF")
    return (f'<div class="side">{land(820, 1024, .8, top=top, low=low, sun=False, clouds=False).replace("class=\"bg\"", "class=\"abs\" style=\"inset:0;width:100%;height:100%\"")}'
            f'<div class="abs" style="inset:48px 16px 0"><div class="row g8" style="margin-bottom:26px"><img src="{CHEST}" style="width:62px"><b style="font-size:21px;line-height:1.05">Cofre de<br>Sueños</b></div>{nav}</div>'
            f'<div class="abs row g12" style="left:16px;right:16px;bottom:28px;background:#fff;border-radius:26px;padding:10px;box-shadow:0 6px 16px rgba(33,25,79,.14);{"outline:4px solid #1769E0" if on=="Perfil" else ""}">{av(who,56)}<div><b>{name}</b><div class="s" style="font-size:14.5px">{sub}</div></div></div></div>')


def page(role, on, body, style=""):
    return side(role, on) + f'<div class="main" style="{style}">{body}</div>' + status()


def head(title, sub="", back="", right=""):
    b = f'<div class="card row" style="width:52px;height:52px;border-radius:50%;padding:0;justify-content:center">{ic("chevron.left",20)}</div>' if back else ""
    return f'<div class="row g16" style="margin-bottom:22px;min-height:56px">{b}<div class="grow"><h1>{title}</h1>{f"<div class=s style=margin-top:5px;font-size:17px>{sub}</div>" if sub else ""}</div>{right}</div>'


def mv(p, title, sub, amt, date="", bg=None):
    plus = amt.startswith("+")
    return (f'<div class="mv">{pic(p, bg or ("#D5F6E3" if plus else "#FFE3E0"), 54)}<div class="grow"><b style="font-size:18.5px">{title}</b><div class="s">{sub}</div></div>'
            f'<div style="text-align:right"><b style="font-size:21px;color:{"var(--green)" if plus else "#B82F31"}">{amt}</b>{f"<div class=s style=font-size:15px>{date}</div>" if date else ""}</div>{ic("chevron.right",15,"#8C86A8")}</div>')


def goal_row(p, bg, name, a, b, pct, who=""):
    return (f'<div class="row g16" style="padding:12px 0">{pic(p,bg,66)}<div class="grow"><div class="row sb"><b style="font-size:18.5px">{name}</b><b style="color:var(--green)">{pct}%</b></div>'
            f'<div class="s" style="margin:3px 0 8px">$ {a} de $ {b}{" · "+who if who else ""}</div>{bar(pct,13)}</div></div>')


# ---------- Administrador ----------
def bienvenida():
    x = "".join(flower(a, b, c, 1.3) for a, b, c in [(70, 900, "#FF8FA3"), (130, 950, "#fff"), (720, 930, "#FFB45E"), (640, 975, "#C4B0FF"), (330, 975, "#FF8FA3")])
    left = (f'<div class="abs" style="left:0;top:92px;width:830px;text-align:center"><div style="font-size:92px;font-weight:900;line-height:.93;letter-spacing:-2px;color:#fff;-webkit-text-stroke:18px #1D5FC9;paint-order:stroke fill;filter:drop-shadow(0 8px 0 rgba(20,60,140,.25))">Cofre de<br><span style="color:#FFD54A">Sueños</span></div></div>'
            + cut(CHEST, 430, "left:200px;top:360px") + cut(PAPA, 270, "left:20px;top:560px") + cut(SOFIA, 240, "left:575px;top:565px") + bush(300, "left:5px;top:762px") + bush(270, "left:560px;top:745px") + cut(XAVIER, 250, "left:300px;top:700px") + bush(300, "left:275px;top:882px"))
    btn = (f'<div class="btn ink" style="height:78px;font-size:21px">{ic("person.badge.key.fill",28)}Comenzar como administrador</div>'
           f'<div class="btn soft" style="height:78px;font-size:21px">{ic("envelope.fill",27)}Tengo una invitación</div>')
    card = (f'<div class="card abs col g20" style="right:56px;top:208px;width:446px;padding:40px 34px;border-radius:40px"><h1 style="font-size:48px;text-align:center">¡Bienvenidos!</h1>'
            f'<div class="s" style="font-size:21px;text-align:center;margin-bottom:10px">Un lugar para aprender a ahorrar en familia.</div>{btn}'
            f'<div class="row g12" style="justify-content:center;font-weight:700;height:56px;color:#154A96">{ic("icloud.fill",26)}¿Ya usaste la app? Recuperar acceso</div>'
            '<div class="s" style="text-align:center">Vincula tu cuenta con iCloud.</div></div>')
    return land(1366, 1024, .6, x, rainbow=False).replace('class="bg"', 'class="abs" style="inset:0;width:100%;height:100%"') + left + card + status()


def bank(who, name, amt, badge, bg, tone, w="", goal=""):
    return (f'<div class="card" style="background:{bg};padding:18px;{w}"><div class="row sb" style="align-items:flex-start">{av(who,78,tone)}{badge}</div>'
            f'<h3 style="margin-top:12px;font-size:21px">{name}</h3><div class="s" style="color:#4C4570">Disponible</div><div style="font-size:33px;font-weight:800">$ {amt}</div>{goal}</div>')


BANKS = [(PAPA, "Mi alcancía", "800", PERSONAL, "#DDEFFF", "#fff"), (XAVIER, "Xavier", "1,250", PERSONAL, "#CFF6E1", "#fff"),
         (SOFIA, "Sofía", "640", PERSONAL, "#FFE2EA", "#fff"), ("playa", "Vacaciones", "3,200", SHARED, "#FFEDB8", "#fff")]


def actions(h=92):
    return (f'<div class="btn blue grow" style="height:{h}px;font-size:24px;border-radius:30px">{ic("plus.circle.fill",36)}Poner dinero</div>'
            f'<div class="btn coral grow" style="height:{h}px;font-size:24px;border-radius:30px">{ic("pencil",32)}Anotar un gasto</div>')


def banner(title, sub, w, h=176, cast=""):
    return scene(w, h, f'<div class="abs" style="left:30px;top:32px"><h1 style="font-size:42px">{title}</h1><div style="font-size:20px;font-weight:600;margin-top:6px">{sub}</div></div>{cast}', horizon=.68, trees=False, sun=False)


def inicio_admin():
    cast = cut(CHEST, 218, "right:196px;top:2px") + cut(PAPA, 205, "right:14px;top:26px") + cut(SOFIA, 165, "right:392px;top:62px")
    cards = "".join(bank(*b) for b in BANKS)
    act = "".join([mv("💵", "Mesada semanal", "Xavier", "+ $ 150", "27 dic 2026"), mv("🧃", "Jugo", "Xavier", "− $ 50", "27 dic 2026"), mv("🎁", "Regalo de la abuela", "Sofía", "+ $ 200", "24 dic 2026")])
    goals = goal_row("patines", "#FFF0C2", "Patines", "1,250", "2,000", 62, "Xavier") + goal_row("🚲", "#FFE2EA", "Bicicleta", "640", "3,200", 20, "Sofía") + goal_row("🏖️", "#D6F4F6", "Viaje a la playa", "3,200", "8,000", 40, "Compartida")
    return page("a", "Inicio", banner("Buenos días, Papá", "Así van las alcancías de tu familia.", 1066, 214, cast)
                + f'<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:16px;margin:20px 0">{cards}</div><div class="row g16">{actions(96)}</div>'
                f'<div class="row g16" style="margin-top:20px;align-items:stretch"><div class="card grow" style="padding:20px 24px 8px"><div class="row sb"><h2>Actividad reciente</h2><b style="color:var(--blue)">Ver todos</b></div>{act}</div>'
                f'<div class="card" style="width:440px;padding:20px 24px 8px"><div class="row sb"><h2>Metas en camino</h2><b style="color:var(--blue)">Ver metas</b></div>{goals}</div></div>', "padding-bottom:20px")


def inicio_admin_v():
    cast = cut(CHEST, 210, "right:190px;top:8px") + cut(PAPA, 185, "right:16px;top:32px")
    cards = "".join(bank(*b) for b in BANKS)
    act = "".join([mv("💵", "Mesada semanal", "Xavier", "+ $ 150", "27 dic 2026"), mv("🧃", "Jugo", "Xavier", "− $ 50", "27 dic 2026"), mv("🎁", "Regalo de la abuela", "Sofía", "+ $ 200", "24 dic 2026")])
    return (f'<div style="padding:48px 32px">{banner("Buenos días, Papá", "Así van las alcancías de tu familia.", 960, 210, cast)}<div style="display:grid;grid-template-columns:repeat(2,1fr);gap:16px;margin:20px 0">{cards}</div>'
            f'<div class="row g16">{actions(88)}</div><div class="card" style="margin-top:20px;padding:20px 24px 8px"><div class="row sb"><h2>Actividad reciente</h2><b style="color:var(--blue)">Ver todos</b></div>{act}</div></div>{tabs("a")}{status()}')


def tabs(role):
    it = [("Inicio", "house.fill", "blue"), ("Alcancías", "star.fill", "sun"), ("Metas", "target", "coral")]
    if role == "m":
        it.pop(1)
    return '<div class="card row abs g8" style="bottom:26px;left:50%;transform:translateX(-50%);border-radius:40px;padding:8px">' + "".join(
        f'<div class="nav" style="margin:0;padding:0 22px 0 10px;border-radius:30px;{"background:var(--sky)" if k==0 else ""}">{tile(i,c,42)}{n}</div>' for k, (n, i, c) in enumerate(it)) + f'<div class="nav" style="margin:0;padding:0 22px 0 10px">{av(PAPA if role == "a" else XAVIER, 46)}Mi perfil</div></div>'


def alcancias():
    def g(p, bg, n, pct):
        return f'<div class="row g12" style="margin-top:14px;background:rgba(255,255,255,.75);border-radius:18px;padding:10px 12px">{pic(p,bg,44)}<div class="grow"><div class="row sb b" style="font-size:16px;margin-bottom:6px"><span>{n}</span><span>{pct}%</span></div>{bar(pct,10)}</div></div>'
    none = '<div class="row s" style="margin-top:14px;background:rgba(255,255,255,.75);border-radius:18px;padding:0 14px;height:64px;color:#4C4570">Todavía no tiene metas.</div>'
    goals = [none, g("patines", "#FFF0C2", "Patines", 62), g("🚲", "#fff", "Bicicleta", 20), g("🏖️", "#fff", "Viaje a la playa", 40)]
    cards = "".join(bank(*b, goal=x) for b, x in zip(BANKS, goals))
    add = f'<div class="col g12" style="border:4px dashed #A9C9F5;border-radius:28px;align-items:center;justify-content:center;background:#F4F9FF;text-align:center;padding:20px">{tile("plus","blue",76)}<h2>Agregar alcancía</h2><div class="s">Para una persona<br>o para compartir</div></div>'
    inv = f'<div class="card col" style="background:var(--lila);justify-content:space-between;position:relative;overflow:hidden"><div><h2>Invitaciones</h2><div class="s" style="margin-top:6px;color:#4C4570">Consulta quién aceptó o invita a otra persona.</div></div>{cut("AnimalAdminMujer5",150,"right:-6px;bottom:52px")}<div class="btn ink" style="position:relative">{ic("envelope.fill",24)}Ver invitaciones</div></div>'
    chips = '<div class="row g12" style="margin-bottom:22px"><span class="chip on">Todas</span><span class="chip">Miembros</span><span class="chip">Compartidas</span></div>'
    return page("a", "Alcancías", head("Tus alcancías", "Toca una alcancía para ver su dinero, sus metas y su historial.") + chips + f'<div style="display:grid;grid-template-columns:repeat(3,1fr);grid-auto-rows:334px;gap:20px">{cards}{add}{inv}</div>')


def detalle():
    hero = scene(620, 318, cut(PIG, 290, "right:-8px;bottom:-6px") + cut(XAVIER, 190, "right:220px;bottom:-14px")
                 + f'<div class="bub" style="left:24px;top:26px;padding:20px 26px"><div class="s b">Disponible</div><div class="xl" style="color:var(--green);margin:6px 0 12px">$ 1,250</div>{PERSONAL}</div>', horizon=.6)
    pay = f'<div class="card row g16" style="padding:18px 22px;background:#FFF3CF">{tile("calendar","sun",58)}<div class="grow"><h3>Mesada semanal</h3><div class="s" style="color:#4C4570">$ 150 · Domingo</div></div><div class="btn" style="height:52px;background:#fff;color:var(--ink);font-size:17px">Cambiar mesada</div></div>'
    goals = f'<div class="card" style="padding:18px 24px 10px"><h2>Metas de ahorro</h2>{goal_row("patines","#FFF0C2","Patines","1,250","2,000",62)}{goal_row("🦕","#D5F6E3","Libro de dinosaurios","900","900",100)}<div class="s" style="padding:4px 0 10px">Las metas no reservan dinero.</div></div>'
    act = "".join([mv("💵", "Mesada semanal", "27 dic 2026", "+ $ 150"), mv("🧃", "Jugo", "27 dic 2026", "− $ 50"), mv("✅", "Meta completada: Juego", "20 dic 2026", "− $ 25"), mv("💵", "Mesada semanal", "20 dic 2026", "+ $ 150"), mv("🚗", "Carritos", "18 dic 2026", "− $ 300"), mv("💰", "Encontré monedas", "15 dic 2026", "+ $ 15")])
    return page("a", "Alcancías", head("Xavier", back="1") + f'<div class="row g20" style="align-items:stretch;height:860px"><div class="col g16" style="width:620px">{hero}<div class="row g16">{actions(76)}</div>{pay}{goals}</div>'
                f'<div class="card grow col" style="padding:22px 24px"><h2 style="margin-bottom:6px">Movimientos</h2>{act}<div class="grow"></div><div class="btn lil">{ic("clock.arrow.circlepath",24)}Ver historial completo</div></div></div>')


def pickbank(sel, items):
    return '<div class="row g12">' + "".join(
        f'<div class="pick grow {"on" if n==sel else ""}">{f"<div class=ok>{ic("checkmark",14)}</div>" if n==sel else ""}<div style="display:grid;place-items:center">{av(w,70,c)}</div><b style="display:block;margin-top:8px">{n}</b><div class="s">$ {a}</div></div>'
        for w, n, a, c in items) + "</div>"


FOUR = [(PAPA, "Mi alcancía", "800", "#CFE6FF"), (XAVIER, "Xavier", "1,250", "#C9F5DE"), (SOFIA, "Sofía", "640", "#FFD8E3"), ("playa", "Vacaciones", "3,200", "#BFEFF3")]


def amount(v, chips, sel):
    return (f'<div class="row g16"><div class="row" style="border:3px solid var(--blue);border-radius:26px;height:84px;min-width:216px;padding:0 22px;background:#F6FAFF"><span class="xl" style="font-size:52px">$ {v}</span></div>'
            f'<div class="row g8">' + "".join(f'<span class="chip {"on" if c==sel else ""}" style="height:56px;border-radius:28px;font-size:18.5px;padding:0 15px">$ {c}</span>' for c in chips) + "</div></div>")


def concepts(items, sel, c):
    return '<div style="display:grid;grid-template-columns:repeat(4,1fr);gap:12px">' + "".join(
        f'<div class="pick {"on" if n==sel else ""}" style="padding:12px 6px">{f"<div class=ok>{ic("checkmark",14)}</div>" if n==sel else ""}<div class="em" style="font-size:40px">{e}</div><b style="display:block;margin-top:7px;font-size:16.5px">{n}</b></div>' for e, n in items) + "</div>"


def date():
    return f'<div class="field"><b>Fecha</b><span class="row g12 b">{ic("calendar",24,"#1769E0")}27 dic 2026</span></div>'


def result(title, who, a, op, x, b, sky, note, cast):
    tone = "var(--green)" if op == "+" else "#B82F31"
    return (f'<div class="scene" style="width:390px;height:860px">{land(820,860,.6,top=sky[0],low=sky[1],trees=False)}{cast}'
            f'<div class="bub" style="left:24px;right:24px;top:28px;text-align:center"><h2>{title}</h2><div class="row sb" style="margin-top:18px"><span class="s b">{who}</span><b style="font-size:23px">$ {a}</b></div>'
            f'<div class="row sb" style="margin:8px 0 14px"><span class="s b">{"Vas a poner" if op=="+" else "Vas a gastar"}</span><b style="font-size:23px;color:{tone}">{op} $ {x}</b></div>'
            f'<div style="border-top:3px dashed var(--line);padding-top:14px"><div class="s b">{note}</div><div class="xl" style="margin-top:6px">$ {b}</div></div></div></div>')


def deposito():
    form = (f'<div class="card grow col" style="justify-content:space-between;padding:26px 28px"><div><div class="lbl">¿En qué alcancía?</div>{pickbank("Xavier",FOUR)}</div>'
            f'<div><div class="lbl">Importe</div>{amount("150",["50","100","150","200"],"150")}</div>'
            f'<div><div class="lbl">Concepto</div>{concepts([("💵","Mesada semanal"),("🎁","Regalo"),("🎂","Cumpleaños"),("💰","Otro")],"Mesada semanal","blue")}</div>{date()}'
            f'<div class="btn blue" style="height:76px;font-size:23px">{ic("checkmark.circle.fill",30)}Completar depósito</div></div>')
    return page("a", "Inicio", head("Poner dinero", "¡Cada aporte cuenta! El dinero de la app es ficticio.", "1") + f'<div class="row g20" style="align-items:stretch;height:838px">{form}'
                + result("Así quedará", "Xavier tiene", "1,250", "+", "150", "1,400", ("#8CCBFF", "#E3F5FF"), "Xavier tendrá", cut(PIG, 440, "left:-26px;bottom:60px") + f'<svg class="abs" style="left:0;bottom:330px" width="390" height="150">{coin(150,40,24)}{coin(196,92,28)}{coin(238,30,20)}</svg>').replace("height:860px", "height:838px") + "</div>")


def gasto(role):
    who = "Xavier"
    pick = f'<div><div class="lbl">¿De qué alcancía?</div>{pickbank("Xavier",FOUR)}</div>' if role == "a" else f'<div class="field" style="height:84px"><b>Tu alcancía</b><span class="row g12 b">{av(XAVIER,58,"#C9F5DE")}Xavier</span></div>'
    big = "" if role == "a" else ' style="gap:26px"'
    con = concepts([("🧃", "Merienda"), ("🧸", "Juguete"), ("📚", "Libro"), ("🎁", "Regalo")], "Merienda", "coral")
    typed = f'<div class="field" style="margin-top:12px"><span class="b">Merienda</span>{ic("pencil",22,"#635C85")}</div>'
    form = (f'<div class="card grow col" style="justify-content:space-between;padding:26px 28px">{pick}<div><div class="lbl">{"Importe" if role=="a" else "¿Cuánto gastaste?"}</div>{amount("50",["25","50","100","200"],"50")}</div>'
            f'<div><div class="lbl">{"Concepto" if role=="a" else "¿En qué lo gastaste?"}</div>{con}{typed}</div>{date()}<div class="btn coral" style="height:{70 if role=="a" else 80}px;font-size:23px">{ic("checkmark.circle.fill",30)}Completar gasto</div></div>')
    cast = cut(PIG, 330, "left:-40px;bottom:40px") + cut(XAVIER, 215, "right:-6px;bottom:40px") + bush(260, "right:-30px;bottom:-4px") + '<div class="abs em" style="right:150px;bottom:255px;font-size:70px">🧃</div>'
    t = ("Xavier tiene", "A Xavier le quedarán") if role == "a" else ("Tienes", "Te quedarán")
    return page(role, "Inicio", head("Anotar un gasto", "Guarda un gasto ficticio y consulta cuánto dinero queda." if role == "a" else "Guarda un gasto ficticio y consulta cuánto dinero te queda.", "1") + f'<div class="row g20" style="align-items:stretch;height:838px">{form}'
                + result("Así quedará", t[0], "1,250", "−", "50", "1,200", ("#FFC9B8", "#FFF1DF"), t[1], cast).replace("height:860px", "height:838px") + "</div>")


def goal_card(p, bg, name, badge, a, b, pct, btn="", h=200):
    foot = btn or f'<div class="row g12"><div class="btn soft grow" style="height:54px;font-size:17px;padding:0 10px">Ver la meta</div><div class="btn lil grow" style="height:54px;font-size:17px;padding:0 10px">Cuánto ahorrar</div></div>'
    im = f'<img src="{SKATE}" style="height:{h-44}px;margin-top:36px">' if p == "patines" else f'<span class="em" style="font-size:{h*.56:.0f}px;margin-top:42px">{p}</span>'
    return (f'<div class="card" style="padding:14px;border-radius:32px"><div style="height:{h}px;border-radius:24px;background:{bg};display:grid;place-items:center;position:relative;overflow:hidden">{im}<div class="abs" style="left:12px;top:12px">{badge}</div></div>'
            f'<div style="padding:16px 8px 6px"><div class="row sb"><h2>{name}</h2><b style="font-size:22px;color:var(--green)">{pct}%</b></div><div class="s" style="margin:5px 0 12px;font-size:17px">$ {a} de $ {b}</div>{bar(pct,18)}<div style="height:16px"></div>{foot}</div></div>')


def who(a, n, c="#CFE6FF"):
    return f'<span class="tag" style="background:#fff;height:44px;border-radius:22px;padding:0 16px 0 4px;font-size:16px">{av(a,38,c)}{n}</span>'


def metas_admin():
    chips = f'<div class="row g12" style="margin-bottom:22px"><span class="chip on">Todas</span><span class="chip">Xavier</span><span class="chip">Sofía</span><span class="chip">Vacaciones</span></div>'
    g = (goal_card("patines", "#FFE9A8", "Patines", who(XAVIER, "Xavier", "#C9F5DE"), "1,250", "2,000", 62) + goal_card("🚲", "#FFD8E3", "Bicicleta", who(SOFIA, "Sofía", "#FFD8E3"), "640", "3,200", 20)
         + goal_card("🏖️", "#BFEFF3", "Viaje a la playa", who("playa", "Compartida"), "3,200", "8,000", 40))
    done = (f'<div class="card row g16 grow" style="padding:18px 22px">{pic("🎮","#D5F6E3",70)}<div class="grow"><h3>Juego</h3><div class="s">Meta completada · $ 25 · Xavier</div></div>{tile("checkmark","green",44)}</div>'
            f'<div class="card row g16 grow" style="padding:18px 22px;background:var(--sky)">{tile("info.circle.fill","blue",54)}<div class="s grow" style="color:#4C4570">Al completar una meta, verás su gasto en el historial.</div></div>')
    return page("a", "Metas", head("Metas de ahorro", "Cada paso te acerca a lo que quieres lograr.", right=f'<div class="btn ink">{ic("plus.circle.fill",26)}Crear una meta</div>') + chips
                + f'<h2 style="margin-bottom:14px">En camino</h2><div style="display:grid;grid-template-columns:repeat(3,1fr);gap:20px">{g}</div><h2 style="margin:26px 0 14px">Completadas</h2><div class="row g20" style="align-items:stretch">{done}</div>')


def historial(role):
    a = role == "a"

    def opt(n, items):
        return f'<div style="margin-top:20px"><div class="lbl">{n}</div>' + "".join(f'<div class="row g12" style="height:50px;border-radius:18px;padding:0 14px;font-weight:700;font-size:17px;{"background:var(--sky)" if k==0 else ""}">{x}<span class="grow">{t}</span>{ic("checkmark",17,"#1769E0") if k==0 else ""}</div>' for k, (x, t) in enumerate(items)) + "</div>"
    dot = lambda c: f'<span style="width:18px;height:18px;border-radius:50%;background:{c}"></span>'
    fam = [(dot("#1769E0"), "Todas"), (av(XAVIER, 38, "#C9F5DE"), "Xavier")] + ([(av(SOFIA, 38, "#FFD8E3"), "Sofía")] if a else []) + [(av("playa", 38), "Vacaciones")]
    f = (f'<div class="card" style="width:296px;padding:22px 20px"><h2>Filtros</h2>{opt("Alcancía",fam)}{opt("Movimiento",[(dot("#1769E0"),"Todos"),(dot("#12965A"),"Depósitos"),(dot("#D8403F"),"Gastos")])}'
         f'<div style="margin-top:20px"><div class="lbl">Período</div><div class="field" style="height:54px;font-weight:700">Todos {ic("chevron.up.chevron.down",16)}</div></div><div class="btn lil" style="margin-top:20px;height:54px;font-size:17px">Limpiar filtros</div></div>')
    hoy = mv("💵", "Mesada semanal", "Xavier", "+ $ 150") + mv("🧃", "Jugo", "Xavier", "− $ 50")
    ant = (mv("🎁", "Regalo de la abuela", "Sofía", "+ $ 200", "24 dic 2026") if a else "") + mv("🏖️", "Aporte de la familia", "Vacaciones · Compartida", "+ $ 500", "23 dic 2026") + mv("🎮", "Meta completada: Juego", "Xavier", "− $ 25", "20 dic 2026") + mv("🚗", "Carritos", "Xavier", "− $ 300", "18 dic 2026") + mv("💰", "Encontré monedas", "Xavier", "+ $ 15", "15 dic 2026")
    cast = cut(PAPA if a else XAVIER, 150, "right:26px;top:8px") + cut(PIG, 190, "right:160px;top:14px")
    lst = (scene(750, 142, f'<div class="abs" style="left:26px;top:28px;width:400px"><h2>{"Movimientos de la familia" if a else "Tu dinero entra y sale"}</h2><div style="font-weight:600;margin-top:6px">Verde entra (+). Rojo sale (−).</div></div>{cast}', horizon=.7, trees=False, sun=False)
           + f'<h2 style="margin:18px 0 10px">Hoy</h2><div class="card" style="padding:8px 24px">{hoy}</div><h2 style="margin:18px 0 10px">Anteriores</h2><div class="card" style="padding:8px 24px">{ant}</div>')
    return page(role, "Inicio", head("Movimientos" if a else "Mis movimientos", back="1") + f'<div class="row g20" style="align-items:flex-start">{f}<div class="grow">{lst}</div></div>')


def option(icon, c, t, s, bg="#fff"):
    return f'<div class="card row g16" style="padding:18px 20px;background:{bg}">{tile(icon,c,58)}<div class="grow"><h3>{t}</h3><div class="s">{s}</div></div>{ic("chevron.right",16,"#8C86A8")}</div>'


def perfil(role):
    a = role == "a"
    me, n = (PAPA, "Papá") if a else (XAVIER, "Xavier")
    kind = "AnimalAdminHombre" if a else "AnimalMiembroChico"
    grid = "".join(f'<div class="pick {"on" if k==1 else ""}" style="padding:5px 0;border-radius:20px">{f"<div class=ok>{ic("checkmark",14)}</div>" if k==1 else ""}<div style="display:grid;place-items:center">{av(kind+str(k),62,c)}</div></div>'
                   for k, c in zip(range(1, 7), ["#CFE6FF", "#C9F5DE", "#FFD8E3", "#FFE9A8", "#ECE6FF", "#BFEFF3"]))
    left = (f'<div class="card" style="width:520px;padding:0 0 26px;overflow:hidden"><div class="scene" style="height:236px;border-radius:0">{land(520,236,.6)}<div class="abs" style="left:170px;top:38px">{av(me,180,"#fff")}</div></div>'
            f'<div style="padding:18px 26px 0"><h1 style="text-align:center;font-size:34px">{n}</h1><div style="text-align:center;margin:8px 0 18px">{tag("Administrador" if a else "Miembro","person.fill")}</div><div class="lbl">Elige tu avatar</div><div style="display:grid;grid-template-columns:repeat(6,1fr);gap:9px">{grid}</div>'
            f'<div class="btn soft" style="height:54px;margin:14px 0;font-size:17px">{ic("camera.fill",24)}Usar una foto</div>'
            f'<div class="col g12"><div class="field" style="height:58px"><span class="s b">{"Nombre para el saludo" if a else "Nombre de mi alcancía"}</span><b>{n}</b></div><div class="field" style="height:58px"><span class="s b">Año de nacimiento</span><b>{"1984" if a else "2013"}</b></div></div>'
            f'<div class="btn ink" style="margin-top:14px;height:60px">{ic("checkmark.circle.fill",25)}Aplicar cambios</div></div></div>')
    if a:
        ops = [("person.2.fill", "lila", "Administrar familia", "Miembros, alcancías y permisos"), ("list.bullet", "sun", "Conceptos de depósito", "Mesada, regalo y otros"), ("bell.fill", "coral", "Configurar notificaciones", "Elige qué avisos recibir"), ("icloud.fill", "blue", "Sincronización", "Estado de tus cambios"), ("globe", "teal", "Idioma", "Español")]
    else:
        ops = [("person.2.fill", "lila", "Mi familia", "Tu rol y tu acceso"), ("bell.fill", "coral", "Configurar notificaciones", "Permisos en este iPad"), ("icloud.fill", "blue", "Sincronización", "Estado de tus cambios"), ("globe", "teal", "Idioma", "Español")]
    end = f'<div class="btn lil">{ic("rectangle.portrait.and.arrow.right",24)}Cerrar sesión</div>' + (f'<div class="btn" style="background:#fff;color:#B82F31;box-shadow:inset 0 0 0 3px #FFD0CC">{ic("trash.fill",23)}Borrar datos de la familia</div>' if a else "")
    fam = "" if not a else f'<div class="card row g16" style="background:var(--mint);padding:16px 20px"><div class="row">{av(PAPA,60)}<div style="margin-left:-16px">{av(XAVIER,60,"#C9F5DE")}</div><div style="margin-left:-16px">{av(SOFIA,60,"#FFD8E3")}</div></div><div class="grow"><h3>Tu familia</h3><div class="s" style="color:#3A5C4B">3 personas · 4 alcancías</div></div></div>'
    return page(role, "Perfil", head("Mi perfil") + f'<div class="row g20" style="align-items:flex-start">{left}<div class="col g16 grow">{fam}{"".join(option(*o) for o in ops)}{end}{"" if a else scene(526,250,cut(PIG,330,"right:10px;bottom:-6px")+cut(CHEST,190,"left:22px;bottom:4px"),horizon=.55)}</div></div>')


# ---------- Miembro ----------
def balance(style):
    return f'<div class="bub" style="{style};padding:24px 32px;border-radius:32px"><div class="b" style="font-size:20px">Dinero que tienes</div><div class="xl" style="font-size:76px;color:var(--green);margin-top:8px">$ 1,250</div></div>'


FL = [(60, .9, "#FF8FA3"), (150, .95, "#fff"), (330, .93, "#FFB45E"), (900, .94, "#C4B0FF"), (1000, .9, "#FF8FA3")]


def meadow(w, h):
    return "".join(flower(x * w / 1066, y * h - 14, c, 1) for x, y, c in FL)


def shared_card(style=""):
    return f'<div class="card row g16" style="padding:16px 20px;background:#FFF3CF;{style}">{av("playa",84)}<div class="grow"><h3 style="font-size:21px">Vacaciones</h3><div style="font-size:30px;font-weight:800;margin-top:2px">$ 3,200</div></div>{SHARED}</div>'


def trail(w, h, pct, who, goal, a, b, compact=False):
    """Camino hacia la meta: el avatar se detiene en el progreso real."""
    y = h * .7
    pts = [(w * .09, y), (w * .3, y - h * .13), (w * .5, y + h * .06), (w * .7, y - h * .1), (w * .87, y - h * .02)]
    d = f"M{pts[0][0]} {pts[0][1]}" + "".join(f"C{(p[0]+q[0])/2} {p[1]} {(p[0]+q[0])/2} {q[1]} {q[0]} {q[1]}" for p, q in zip(pts, pts[1:]))
    t = pct / 100 * 4
    k = min(3, int(t))
    u, p, q = t - k, pts[k], pts[k + 1]
    m = (p[0] + q[0]) / 2
    px = (1-u)**3*p[0] + 3*(1-u)**2*u*m + 3*(1-u)*u*u*m + u**3*q[0]
    py = (1-u)**3*p[1] + 3*(1-u)**2*u*p[1] + 3*(1-u)*u*u*q[1] + u**3*q[1]
    s = (f'<path d="{d}" fill="none" stroke="#D9A866" stroke-width="{h*.088}" stroke-linecap="round" transform="translate(0 6)"/><path d="{d}" fill="none" stroke="#FFE7BD" stroke-width="{h*.08}" stroke-linecap="round"/>'
         f'<path d="{d}" fill="none" stroke="#22B06B" stroke-width="{h*.034}" stroke-linecap="round" pathLength="100" stroke-dasharray="{pct} 200"/>')
    for i in range(5):
        x, yy = pts[i]
        s += coin(x, yy, h * .035) if i * 25 <= pct else f'<circle cx="{x}" cy="{yy}" r="{h*.03}" fill="#fff" stroke="#D9A866" stroke-width="4"/>'
    z = h * .33
    gx, gy = pts[4]
    img = f'<img src="{SKATE}" style="height:{z*1.05}px">' if goal == "patines" else f'<span class="em" style="font-size:{z*.85}px">{goal}</span>'
    return s, (cut(who, z, f"left:{px-z/2:.0f}px;top:{py-z*.98:.0f}px") + f'<div class="abs" style="left:{gx:.0f}px;top:{gy-z*1.08:.0f}px;transform:translateX(-50%)">{img}</div>'
               + f'<div class="abs tag" style="left:{px:.0f}px;top:{py+h*.055:.0f}px;transform:translateX(-50%);background:#fff;height:40px;border-radius:20px;font-size:18px;color:var(--green)">$ {a}</div>'
               + f'<div class="abs tag" style="left:{gx:.0f}px;top:{gy+h*.055:.0f}px;transform:translateX(-50%);background:#fff;height:40px;border-radius:20px;font-size:18px">$ {b}</div>')


def mini_goal(w=520):
    ex, ov = trail(w - 32, 230, 62, XAVIER, "patines", "1,250", "2,000")
    return (f'<div class="card" style="padding:16px"><div class="row sb" style="padding:4px 8px 12px"><h2>Mi meta: Patines</h2><b style="font-size:22px;color:var(--green)">62%</b></div>{scene(w-32,230,ov,"border-radius:22px",horizon=.42,extra=ex,trees=False,sun=False)}'
            f'<div class="row g12" style="margin-top:14px"><div class="btn soft grow" style="height:56px;font-size:18px">Ver mi meta</div><div class="btn lil grow" style="height:56px;font-size:18px">{ic("calendar",21)}Cuánto ahorrar</div></div></div>')


def inicio_m():
    hero = scene(1066, 372, f'<h1 class="abs" style="left:34px;top:30px;font-size:46px">¡Hola, Xavier!</h1>{balance("left:34px;top:112px")}' + cut(XAVIER, 300, "right:310px;bottom:-22px") + cut(PIG, 440, "right:-20px;bottom:-14px"), horizon=.58, extra=meadow(1066, 372))
    act = "".join([mv("💵", "Mesada semanal", "27 dic 2026", "+ $ 150"), mv("🧃", "Jugo", "27 dic 2026", "− $ 50"), mv("🎮", "Meta completada: Juego", "20 dic 2026", "− $ 25")])
    return page("m", "Inicio", hero + f'<div class="row g16" style="margin:20px 0;align-items:stretch"><div class="btn coral grow" style="height:116px;font-size:28px;border-radius:32px">{ic("pencil",40)}Anotar un gasto</div>{shared_card("width:520px")}</div>'
                f'<div class="row g16" style="align-items:stretch"><div style="width:530px">{mini_goal(530)}</div><div class="card grow col" style="padding:20px 24px 16px"><h2>Movimientos recientes</h2>{act}<div class="grow"></div><div class="btn soft" style="height:56px;font-size:18px">{ic("clock.arrow.circlepath",22)}Ver mis movimientos</div></div></div>')


def inicio_m_v():
    hero = scene(960, 420, f'<h1 class="abs" style="left:34px;top:32px;font-size:48px">¡Hola, Xavier!</h1>{balance("left:34px;top:124px")}' + cut(XAVIER, 280, "right:260px;bottom:-22px") + cut(PIG, 420, "right:-40px;bottom:-10px"), horizon=.58, extra=meadow(960, 420))
    act = "".join([mv("💵", "Mesada semanal", "27 dic 2026", "+ $ 150"), ])
    return (f'<div style="padding:48px 32px">{hero}<div class="btn coral" style="height:96px;font-size:27px;border-radius:32px;margin:18px 0">{ic("pencil",38)}Anotar un gasto</div>{shared_card()}<div style="height:18px"></div>{mini_goal(960)}'
            f'<div class="card" style="padding:16px 24px 4px;margin-top:18px"><h2>Movimientos recientes</h2>{act}</div></div>{tabs("m")}{status()}')


def metas_m():
    ex, ov = trail(1066, 400, 62, XAVIER, "patines", "1,250", "2,000")
    hero = scene(1066, 400, ov + f'<div class="bub" style="left:26px;top:24px;padding:16px 24px"><h2>Patines</h2><div class="s b" style="margin-top:4px">Te faltan $ 750</div></div>', horizon=.36, extra=ex, trees=False)
    btn = f'<div class="row g16" style="margin:16px 0 22px"><div class="btn blue grow">Ver mi meta</div><div class="btn soft grow">{ic("calendar",23)}Ver cuánto ahorrar</div></div>'

    def small(p, bg, n, s, pct, badge, foot):
        return f'<div class="card" style="padding:18px 20px"><div class="row g16">{pic(p,bg,84)}<div class="grow">{badge}<h3 style="margin-top:6px">{n}</h3><div class="s">{s}</div></div></div><div style="margin:16px 0">{bar(pct,16)}</div>{foot}</div>'
    cards = (small("🦕", "#D5F6E3", "Libro de dinosaurios", "$ 900 de $ 900", 100, tag("¡Ya te alcanza!", "sparkles", "#C9F5DE", "#0A5C35"), f'<div class="btn" style="height:56px;background:#12804D;font-size:18px">{ic("checkmark.seal.fill",24)}Ver mi meta</div>')
             + small("🏖️", "#D6F4F6", "Viaje a la playa", "$ 3,200 de $ 8,000", 40, SHARED, '<div class="btn soft" style="height:56px;font-size:18px">Ver la meta</div>')
             + f'<div class="col" style="border:4px dashed #A9C9F5;border-radius:28px;background:#F4F9FF;align-items:center;justify-content:center;text-align:center;gap:10px">{tile("plus","blue",70)}<h2>Crear mi meta</h2><div class="s">¿Qué quieres lograr?</div></div>')
    return page("m", "Metas", head("Mis metas", "Cada paso te acerca a lo que quieres lograr.") + hero + btn + f'<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:18px">{cards}</div>'
                f'<div class="card row g16" style="margin-top:18px;padding:12px 20px">{tile("checkmark","green",42)}<h3>Completadas</h3><div class="s grow">Juego · $ 25</div>{ic("chevron.right",16,"#8C86A8")}</div>', "padding-bottom:20px")


def meta_m():
    ex, ov = trail(1066, 460, 62, XAVIER, "patines", "1,250", "2,000")
    hero = scene(1066, 460, ov + f'<div class="bub" style="left:26px;top:24px"><div class="s b">Estás en camino</div><div class="xl" style="color:var(--green);margin-top:4px">62%</div></div>', horizon=.36, extra=ex)

    def st(i, c, l, v, bg):
        return f'<div class="card row g16 grow" style="background:{bg}">{tile(i,c,60)}<div><div class="s b" style="color:#4C4570">{l}</div><div style="font-size:32px;font-weight:800">$ {v}</div></div></div>'
    s = f'<div class="row g16" style="margin:18px 0">{st("banknote.fill","green","Tienes","1,250","#CFF6E1")}{st("flag.fill","coral","Te falta","750","#FFE7E3")}{st("star.fill","sun","Tu meta cuesta","2,000","#FFF0C2")}</div>'
    act = (f'<div class="row g16"><div class="btn blue grow" style="height:76px">{ic("calendar",26)}Ver cuánto ahorrar</div><div class="btn soft grow" style="height:76px">{ic("pencil",24)}Editar meta</div></div>'
           f'<div class="row g16" style="margin-top:16px"><div class="btn off" style="height:76px;width:525px">{ic("checkmark.seal.fill",26)}¡Logré mi meta!</div><div class="s grow">Podrás completar esta meta cuando tengas suficiente dinero disponible.</div></div>')
    return page("m", "Metas", head("Patines", "Fecha deseada: 31 ene 2027", "1") + hero + s + act)


def plan_m():
    days = ["3 ene", "10 ene", "17 ene", "24 ene", "31 ene"]
    vals = ["1,400", "1,550", "1,700", "1,850", "2,000"]
    wk = "".join(f'<div class="pick grow" style="padding:18px 8px;{"border-color:#F2B21B;background:#FFF8E0" if k==4 else ""}"><b>Semana {k+1}</b><div class="s">{d}</div><svg width="84" height="84" style="margin:12px 0 8px">{coin(42,40,36)}</svg><div style="font-size:23px;font-weight:800;color:var(--green)">+ $ 150</div><div class="s b" style="margin-top:6px">Llegas a<br>$ {v}</div></div>' for k, (d, v) in enumerate(zip(days, vals)))
    hero = scene(1066, 330, cut(XAVIER, 270, "left:40px;bottom:-22px") + cut(SKATE, 330, "right:10px;bottom:0") + '<div class="bub" style="left:340px;top:42px;width:380px;text-align:center;padding:26px"><div class="b" style="font-size:20px">Ahorra cada semana</div><div class="xl" style="font-size:80px;color:var(--green);margin:8px 0">$ 150</div><div class="s b" style="font-size:18px">durante 5 semanas</div></div>', horizon=.55)
    return page("m", "Metas", head("Cuánto ahorrar", "Patines · Te faltan $ 750", "1") + hero + f'<h2 style="margin:24px 0 14px">Tu plan, semana por semana</h2><div class="row g12">{wk}</div>'
                f'<div class="card row g16" style="margin-top:22px;background:var(--sky);padding:18px 22px">{tile("info.circle.fill","blue",54)}<div style="font-size:18px;font-weight:600">Este plan es una idea para ayudarte.<br>La meta no guarda ni aparta tu dinero.</div></div>')


def crear_m():
    pics = "".join(f'<div class="pick {"on" if k==1 else ""}" style="padding:10px 0;height:78px;display:grid;place-items:center">{f"<div class=ok>{ic("checkmark",14)}</div>" if k==1 else ""}{f"<span class=em style=font-size:42px>{e}</span>"}</div>' for k, e in enumerate(["🎮", "🔭", "🚲", "📚", "🧸", "⚽️", "🎨", "🎁"]))
    form = (f'<div class="card grow col" style="justify-content:space-between;padding:28px"><div><div class="lbl">¿Qué quieres lograr?</div><div class="field b" style="height:72px;font-size:21px">Telescopio</div></div>'
            f'<div><div class="lbl">Elige un dibujo</div><div style="display:grid;grid-template-columns:repeat(8,1fr);gap:10px">{pics}</div></div>'
            f'<div><div class="lbl">¿Cuánto cuesta?</div>{amount("1,850",["500","1,000","2,000"],"")}</div>'
            f'<div><div class="field"><b>Elegir fecha deseada</b><span style="width:62px;height:36px;border-radius:18px;background:var(--blue);display:block;padding:4px"><i style="display:block;width:28px;height:28px;border-radius:50%;background:#fff;margin-left:26px"></i></span></div><div class="field" style="margin-top:12px"><b>¿Cuándo quieres lograrlo?</b><span class="row g12 b">{ic("calendar",24,"#1769E0")}24 ene 2027</span></div></div>'
            f'<div class="btn blue" style="height:80px;font-size:23px">{ic("checkmark.circle.fill",30)}Guardar meta</div></div>')
    prev = (f'<div class="scene" style="width:390px">{land(820,838,.6,trees=False,top="#A99BF5",low="#FFE9D6")}<div class="bub" style="left:24px;right:24px;top:28px;text-align:center"><h2>¡Vamos por tu meta!</h2>'
            f'<div class="em" style="font-size:112px;margin:18px 0 12px">🔭</div><h2>Telescopio</h2><div class="s b" style="margin:6px 0 14px">$ 1,250 de $ 1,850</div>{bar(68,18)}<div style="font-size:20px;font-weight:800;margin-top:14px">Te faltan $ 600</div><div class="s">4 semanas con tu mesada de $ 150</div></div>{cut(XAVIER,320,"left:35px;bottom:40px")}{bush(430,"left:-20px;bottom:-24px")}</div>')
    return page("m", "Metas", head("Crear mi meta", "Piensa en algo que quieras comprar o lograr.", "1") + f'<div class="row g20" style="align-items:stretch;height:838px">{form}{prev}</div>')


def celebra():
    import random
    random.seed(4)
    conf = "".join(f'<rect x="{random.randint(0,1366)}" y="{random.randint(0,760)}" width="{random.randint(10,18)}" height="{random.randint(8,24)}" rx="4" fill="{random.choice(["#FF8FA3","#FFC72E","#4FA0FF","#4BD48D","#A78BFA"])}" transform="rotate({random.randint(0,60)} {random.randint(0,1366)} 400)" opacity=".9"/>' for _ in range(70))
    body = (f'<div class="abs" style="left:0;right:0;top:88px;text-align:center"><div style="font-size:104px;font-weight:900;line-height:.95;letter-spacing:-2px;color:#FFD54A;-webkit-text-stroke:20px #6D3FC4;paint-order:stroke fill;filter:drop-shadow(0 8px 0 rgba(60,20,120,.25))">¡Meta<br>completada!</div></div>'
            + '<div class="abs" style="left:433px;top:350px;width:500px;height:500px;border-radius:50%;background:radial-gradient(#FFF3B0 20%,rgba(255,243,176,0) 70%)"></div>'
            + cut(CHEST, 460, "left:453px;top:370px") + cut(XAVIER, 330, "left:120px;top:500px") + bush(350, "left:70px;top:752px") + cut(PIG, 480, "right:60px;top:530px")
            + f'<div class="bub" style="left:383px;top:800px;width:600px;text-align:center;padding:22px 26px"><h2>Libro de dinosaurios</h2><div class="s b" style="font-size:18px;margin:4px 0 14px">Gastaste $ 900 · Te quedan $ 350</div><div class="btn blue">¡Sigue ahorrando!</div></div>')
    return land(1366, 1024, .62, conf, top="#9ED2FF", low="#FFF2CF").replace('class="bg"', 'class="abs" style="inset:0;width:100%;height:100%"') + body + status()


def resumen(role):
    """Hoja con las pantallas de un rol. Usa los PNG ya generados."""
    files = sorted((OUT / role).glob("[0-9]*.png"))
    cells = "".join(f'<div><img src="{f.as_uri()}" style="height:480px;border-radius:18px;display:block;box-shadow:0 8px 24px rgba(33,25,79,.18)"><b style="display:block;margin-top:10px">{f.stem[3:].replace("-", " ").capitalize()}</b></div>' for f in files)
    return f'<div style="padding:40px;background:#EAF3FF;height:100%"><h1 style="margin-bottom:26px">Cofre de Sueños para iPad · {role.capitalize()}</h1><div style="display:flex;flex-wrap:wrap;gap:26px">{cells}</div></div>'


L, V = (1366, 1024), (1024, 1366)
SCREENS = {
    "administrador/01-bienvenida": (bienvenida, L), "administrador/02-inicio": (inicio_admin, L), "administrador/03-alcancias": (alcancias, L),
    "administrador/04-detalle-alcancia": (detalle, L), "administrador/05-poner-dinero": (deposito, L), "administrador/06-anotar-gasto": (lambda: gasto("a"), L),
    "administrador/07-metas": (metas_admin, L), "administrador/08-movimientos": (lambda: historial("a"), L), "administrador/09-perfil": (lambda: perfil("a"), L),
    "administrador/10-inicio-vertical": (inicio_admin_v, V),
    "miembro/01-inicio": (inicio_m, L), "miembro/02-metas": (metas_m, L), "miembro/03-detalle-meta": (meta_m, L), "miembro/04-cuanto-ahorrar": (plan_m, L),
    "miembro/05-crear-meta": (crear_m, L), "miembro/06-anotar-gasto": (lambda: gasto("m"), L), "miembro/07-movimientos": (lambda: historial("m"), L),
    "miembro/08-perfil": (lambda: perfil("m"), L), "miembro/09-meta-completada": (celebra, L), "miembro/10-inicio-vertical": (inicio_m_v, V),
}
SUMMARIES = {f"resumen-{x}": (lambda x=x: resumen(x), (2062, 2280)) for x in ("administrador", "miembro")}

if __name__ == "__main__":
    want = sys.argv[1:]
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(4) as pool:
        def render(item):
            name, (fn, (w, h)) = item
            key = name.replace("/", "-")
            html = pathlib.Path(tmp) / f"{key}.html"
            html.write_text(f'<!doctype html><html lang="es"><meta charset="utf-8"><style>:root{{--w:{w}px;--h:{h}px}}{CSS}</style><body>{fn()}</body></html>', encoding="utf-8")
            png = OUT / f"{name}.png"
            subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files", f"--user-data-dir={tmp}/{key}",
                            f"--force-device-scale-factor={1 if name.startswith('resumen') else 2}", f"--window-size={w},{h}", f"--screenshot={png}", html.as_uri()], stderr=subprocess.DEVNULL, timeout=90, check=True)
            return name

        for done in pool.map(render, [i for i in SCREENS.items() if not want or any(x in i[0] for x in want)]):
            print(done)
        for done in pool.map(render, [i for i in SUMMARIES.items() if not want or any(x in i[0] for x in want)]):
            print(done)
