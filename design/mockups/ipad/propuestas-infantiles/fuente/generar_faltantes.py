#!/usr/bin/env python3
"""Propuestas de las pantallas que aún tienen el diseño anterior (iPhone y iPad).

Uso: python3 generar_faltantes.py [nombre ...]
Reutiliza las piezas de generar.py y generar_iphone.py. Los datos son ficticios.
"""
import pathlib
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

import generar as g
import generar_iphone as gi
from generar import CHEST, PAPA, PIG, SOFIA, XAVIER, av, bush, cut, ic, land, pic, tag, tile

PAD_OUT = g.OUT / "pendientes"
PHONE_OUT = gi.OUT / "pendientes"
pad = False  # se fija por proceso de generación de cada HTML


def card(body, style=""):
    return f'<div class="card" style="{style}">{body}</div>'


def btn(text, kind="ink", icon="", style=""):
    return f'<div class="btn {kind}" style="{style}">{ic(icon, 22) if icon else ""}{text}</div>'


def quiet(text, icon="", color="#B82F31"):
    """Acción peligrosa secundaria: contorno, sin relleno."""
    return (f'<div class="btn" style="background:#fff;color:{color};box-shadow:none;border:2.5px solid #FFD3CF">'
            f'{ic(icon, 20) if icon else ""}{text}</div>')


def note(text):
    return f'<div class="s" style="padding:0 6px">{text}</div>'


def field(label, value, icon=""):
    right = f'<span class="row g8 b">{ic(icon, 20, "#1769E0") if icon else ""}{value}</span>'
    return f'<div class="field"><span class="s b">{label}</span>{right}</div>'


def switch(on):
    color, x = ("var(--blue)", 24) if on else ("#D9D4E6", 0)
    return (f'<span style="width:56px;height:32px;border-radius:16px;background:{color};display:block;padding:3px;flex:none">'
            f'<i style="display:block;width:26px;height:26px;border-radius:50%;background:#fff;margin-left:{x}px"></i></span>')


def line(left, title, sub="", right=""):
    s = f'<div class="s">{sub}</div>' if sub else ""
    return f'<div class="mv" style="min-height:66px">{left}<div class="grow"><b>{title}</b>{s}</div>{right}</div>'


def rows(*items, head=""):
    h = f'<h3 style="padding:10px 0 2px">{head}</h3>' if head else ""
    return card(h + "".join(items), "padding:6px 16px")


CHEV = ic("chevron.right", 13, "#8C86A8")


def scene(w, h, body="", **k):
    svg = land(w, h, **k).replace('class="bg"', 'class="abs" style="inset:0;width:100%;height:100%"')
    return f'<div class="scene" style="height:{h}px;flex:none">{svg}{body}</div>'


def banner(title, sub, art, h=150):
    """Cabecera de paisaje: texto a la izquierda y un dibujo a la derecha."""
    w = 927 if pad else 366
    text = (f'<div class="abs" style="left:20px;top:0;bottom:0;width:{w * .58:.0f}px;display:flex;flex-direction:column;justify-content:center">'
            f'<h2 style="font-size:{34 if pad else 20}px">{title}</h2><div class="b" style="margin-top:5px;font-size:{20 if pad else 14}px">{sub}</div></div>')
    if not pad:
        return scene(w, h, text + art, horizon=.56, sun=False, trees=False)
    # En iPad el paisaje ocupa el alto que sobra.
    return scene(w, 250, text + art, horizon=.58, sun=True, trees=False).replace("height:250px;flex:none", "flex:1 1 0;min-height:130px;max-height:380px")


def pig(w=150, style="right:-6px;bottom:-4px"):
    return cut(PIG, w, style)


def who(src, w=120, style="right:14px;bottom:-8px"):
    return cut(src, w, style)


def emoji(e, size=82, style="right:28px;top:34px"):
    return f'<div class="abs em" style="font-size:{size}px;{style}">{e}</div>'


# ---------- Marcos ----------
def frame(role, title, sub, left, right, top="", nav=True):
    """Misma pantalla en una columna (iPhone) o dos (iPad)."""
    if not pad:
        body = f'<div class="p">{gi.back(title, sub)}{top}{left}{right}</div>'
        return body + (gi.tabs(role, "Inicio") if nav else "") + gi.status()
    cols = (f'<div class="row g20" style="align-items:stretch;flex:none">'
            f'<div class="col grow g16">{left}</div><div class="col grow g16">{right}</div></div>')
    body = (f'<div style="zoom:1.15;flex:1;min-height:0;display:flex;flex-direction:column;justify-content:center;gap:18px">{top}{cols}</div>')
    return g.page(role, "Perfil", g.head(title, sub, back=True) + body, "display:flex;flex-direction:column")


def welcome(title, sub, content, art):
    """Pantallas anteriores a entrar: sin barra ni panel lateral."""
    if not pad:
        hero = scene(366, 220, art, horizon=.6, sun=True)
        return f'<div class="p">{gi.back(title, sub)}{hero}{content}</div>{gi.status()}'
    bg = land(1366, 1024, .62).replace('class="bg"', 'class="abs" style="inset:0;width:100%;height:100%"')
    return (f'{bg}<div class="abs" style="left:70px;top:90px;width:560px"><h1 style="font-size:52px">{title}</h1>'
            f'<div class="b" style="font-size:21px;margin-top:10px">{sub}</div></div>'
            f'<div class="abs" style="left:70px;width:560px;bottom:40px;height:600px">{art}</div>'
            f'<div class="abs col g16" style="zoom:1.22;right:52px;top:0;bottom:0;justify-content:center;width:500px">{content}</div>{g.status()}')


# ---------- Pantallas ----------
def recuperar():
    steps = rows(
        line(tile("person.fill", "blue", 42), "Usa tu misma cuenta de iCloud", "La que usaste al crear o aceptar la invitación."),
        line(tile("wifi", "teal", 42), "Conéctate a internet", "Así buscamos tus datos sincronizados."))
    check = btn("Comprobar mi acceso", "ink", "icloud.fill")
    state = card(f'<div class="row g12">{tile("checkmark.circle.fill", "green", 46)}<div class="grow"><b>Encontramos tu familia</b><div class="s">Elige cuál quieres abrir.</div></div></div>')
    fam = rows(line(av(PAPA, 50), "Familia Pérez", "Administrador", CHEV),
               line(av(XAVIER, 50), "Familia de la abuela", "Miembro", CHEV), head="Elige tu familia")
    art = (cut(CHEST, 440, "left:60px;bottom:70px") if pad else cut(CHEST, 150, "left:108px;bottom:8px"))
    return welcome("Recuperar acceso", "Volvamos a encontrar tus alcancías.", steps + check + state + fam, art)


def crear():
    def sym(name, color, label, on=False):
        ok = f'<div class="ok">{ic("checkmark", 13)}</div>' if on else ""
        return (f'<div class="pick {"on" if on else ""}" style="display:grid;place-items:center;gap:6px">{ok}{tile(name, color, 46)}'
                f'<b style="font-size:13.5px">{label}</b></div>')

    name = card('<div class="lbl">Nombre de la alcancía</div><div class="field b" style="font-size:19px">Vacaciones</div>'
                '<div class="lbl" style="margin-top:14px">Símbolo</div><div style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px">'
                + sym("star.fill", "sun", "Estrella", True) + sym("star.fill", "coral", "Corazón") + sym("gift.fill", "lila", "Regalo") + sym("star.fill", "teal", "Sol") +
                '</div>').replace(ic("star.fill", 23) + '</div><b style="font-size:13.5px">Corazón', '<span class="em" style="font-size:24px">❤️</span></div><b style="font-size:13.5px">Corazón').replace(ic("star.fill", 23) + '</div><b style="font-size:13.5px">Sol', '<span class="em" style="font-size:24px">☀️</span></div><b style="font-size:13.5px">Sol')
    money = card('<div class="lbl">Moneda</div><div class="row g8"><div class="chip on">🇩🇴 Pesos</div><div class="chip">🇺🇸 Dólares</div></div>'
                 '<div class="lbl" style="margin-top:14px">Saldo inicial</div><div class="field" style="height:74px"><b style="font-size:34px">$ 500</b></div>'
                 '<div class="s" style="margin-top:6px">En unidades enteras de la moneda elegida.</div>')
    access = rows(line(av(XAVIER, 46), "Xavier", "Podrá verla", switch(True)),
                  line(av(SOFIA, 46, "#FFD8E3"), "Sofía", "Podrá verla", switch(True)), head="¿Quién la comparte?")
    done = note("Los integrantes seleccionados podrán consultar esta alcancía y sus movimientos.") + btn("Completar", "blue", "checkmark.circle.fill")
    top = banner("¡Crea tu alcancía!", "Elige un nombre y un símbolo.", pig(280 if pad else 140))
    cols = (name + money, access + done)
    return frame("a", "Crear alcancía", "Será compartida.", *cols, top)


def detail_card(kind="+ $ 150", concept="Mesada semanal", emo="💵"):
    hero = scene(520 if pad else 366, 190,
                 f'<div class="bub" style="left:16px;top:18px"><b>Depósito</b><div class="xl" style="font-size:46px;color:var(--green);margin-top:4px">{kind}</div><div class="b" style="margin-top:4px">{concept}</div></div>'
                 + emoji(emo, 80, "right:26px;bottom:26px"), horizon=.6, sun=False, trees=False)
    data = rows(line(av(XAVIER, 42), "Xavier", "Alcancía"), line(tile("calendar", "sun", 42), "27 dic 2026", "Fecha"),
                line(tile("person.fill", "lila", 42), "Administrador", "Autor"),
                line(tile("icloud.fill", "blue", 42), "Pendiente de sincronizar", "Se enviará a iCloud."))
    return hero, data


def wide_hero():
    art = emoji("💵", 180, "right:90px;bottom:34px")
    return banner("Depósito · + $ 150", "Mesada semanal", art)


def meadow(src):
    """Paisaje de acompañamiento para completar una columna en iPad."""
    return scene(455, 200, cut(src, 180, "left:130px;bottom:-12px"), horizon=.55, sun=False)


def movimiento_admin():
    hero, data = detail_card()
    actions = (btn("Editar movimiento", "ink", "pencil") + quiet("Anular movimiento", "clock.arrow.circlepath")
               + note("Anular o cambiar el importe genera una corrección. El concepto y la fecha se pueden editar directamente. El original queda en el historial."))
    if not pad:
        return frame("a", "Movimiento", "Detalle del movimiento", hero, data + actions)
    return frame("a", "Movimiento", "Detalle del movimiento", data, actions, wide_hero())


def movimiento_miembro():
    hero, data = detail_card()
    tip = card(f'<div class="row g12">{tile("info.circle.fill", "teal", 46)}<div class="grow"><b>Verde entra, rojo sale</b><div class="s">Si algo no está bien, pide ayuda a tu administrador.</div></div></div>')
    if not pad:
        return frame("m", "Movimiento", "Detalle del movimiento", hero + tip, data)
    return frame("m", "Movimiento", "Detalle del movimiento", data, tip + meadow(XAVIER), wide_hero())


def editar():
    def c(e, label, on=False):
        ok = f'<div class="ok">{ic("checkmark", 13)}</div>' if on else ""
        return f'<div class="pick {"on" if on else ""}">{ok}<div class="em" style="font-size:30px">{e}</div><b style="font-size:13.5px">{label}</b></div>'

    amount = card('<div class="lbl">Monto</div><div class="field" style="height:78px;border-color:var(--blue)"><b style="font-size:40px">$ 200</b></div>'
                  '<div class="s" style="margin-top:8px">Antes: $ 150</div>')
    concept = card('<div class="lbl">Concepto</div><div style="display:grid;grid-template-columns:repeat(4,1fr);gap:8px">'
                   + c("💵", "Mesada", True) + c("🎁", "Regalo") + c("🎂", "Cumpleaños") + c("💰", "Otro") + '</div>')
    date = field("Fecha", "27 dic 2026", "calendar")
    info = card(f'<div class="row g12">{tile("info.circle.fill", "sun", 46)}<div class="grow"><b>Se guardará una corrección</b><div class="s">El movimiento original no se borra.</div></div></div>', "background:#FFF6D8")
    save = btn("Guardar cambios", "blue", "checkmark.circle.fill")
    top = banner("Corrige el movimiento", "Antes: + $ 150. Ahora: + $ 200.", pig(320)) if pad else ""
    return frame("a", "Editar movimiento", "Corrige el movimiento", amount + concept, date + info + save, top)


def familia():
    top = banner("Familia Pérez", "Eres el administrador.", who(PAPA, 270 if pad else 112) + who(XAVIER, 230 if pad else 94, f"right:{255 if pad else 100}px;bottom:-10px"))
    menu = rows(line(tile("person.2.fill", "lila", 44), "Miembros y alcancías", "Nombres, permisos y PIN", CHEV),
                line(tile("envelope.fill", "blue", 44), "Invitaciones", "1 pendiente", CHEV))
    cloud = card(f'<div class="row g12">{tile("icloud.fill", "teal", 46)}<div class="grow"><b>Estado de iCloud</b><div class="s">Todo está al día.</div></div></div>'
                 f'<div style="margin-top:12px">{btn("Volver a comprobar", "soft", "clock.arrow.circlepath")}</div>')
    danger = quiet("Cerrar familia", "trash.fill") + note("Se archiva tu familia y se retira el acceso a sus alcancías. Te pediremos confirmación.")
    return frame("a", "Mi familia", "Tu familia en iCloud", menu, cloud + danger, top)


def miembros():
    top = banner("Tu equipo de ahorro", "Toca a alguien para ver sus permisos.", who(SOFIA, 240 if pad else 94) + who(XAVIER, 250 if pad else 100, f"right:{230 if pad else 86}px;bottom:-10px"))
    people = rows(line(av(XAVIER, 52), "Xavier", "PIN activado", CHEV), line(av(SOFIA, 52, "#FFD8E3"), "Sofía", "Sin PIN", CHEV), head="Miembros")
    banks = rows(line(av(PAPA, 52), "Mi alcancía", "Personal", CHEV), line(av("playa", 52), "Vacaciones", "Compartida", CHEV), head="Mis alcancías y compartidas")
    return frame("a", "Miembros y alcancías", "Tu familia", people + note("El PIN de cada miembro protege el cierre de su sesión."), banks, top)


def miembro():
    head = card(f'<div class="row g12">{av(XAVIER, 72)}<div class="grow"><h2>Xavier</h2><div class="s">Miembro</div></div></div>'
                f'<div style="margin-top:12px">{field("Nombre de la alcancía", "Xavier " + ic("pencil", 17))}</div>')
    co = card(f'<div class="row g12">{tile("star.fill", "sun", 46)}<div class="grow"><b>Cotitular</b></div>{switch(False)}</div>'
              '<div class="s" style="margin-top:8px">Puede poner dinero en su alcancía y registrar depósitos y gastos en las compartidas a las que tiene acceso.</div>')
    dots = '<span style="letter-spacing:10px;font-size:26px;font-weight:800">••••</span>'
    pin = card(f'<div class="row g12" style="margin-bottom:12px">{tile("person.badge.key.fill", "lila", 46)}<div class="grow"><b>PIN para cerrar sesión</b></div>{tag("Activada", "checkmark.circle.fill", "#D5F6E3", "#08703D")}</div>'
               f'<div class="col g8">{field("PIN de 4 dígitos", dots)}{field("Repite el PIN", dots)}{btn("Cambiar PIN", "ink")}'
               f'<div class="b" style="text-align:center;color:#B82F31;padding:6px">Desactivar PIN</div></div>')
    top = banner("Xavier", "Sus permisos y su PIN.", who(XAVIER, 250, "right:80px;bottom:-14px")) if pad else ""
    return frame("a", "Xavier", "Permisos y protección", head + co, pin + quiet("Retirar a Xavier", "trash.fill"), top)


def invitaciones():
    top = banner("¡Ahorremos en familia!", "Invita a alguien a tener su alcancía.", emoji("💌", 170 if pad else 74, "right:70px;bottom:30px" if pad else "right:40px;top:34px"))

    def st(name, state, detail, icon, color, bg):
        return line(tile(icon, color, 46), name, detail, tag(state, "", bg, "#21194F"))

    lst = rows(st("sofia@ejemplo.com", "Pendiente", "Todavía no ha sido aceptada.", "clock.arrow.circlepath", "sun", "#FFE9A8"),
               st("Xavier", "Aceptada", "La persona aceptó la invitación.", "checkmark.circle.fill", "green", "#D5F6E3"),
               st("Tía Ana", "Cancelada", "La invitación ya no está activa.", "trash.fill", "ink", "#ECE9F3"),
               head="Estado de las invitaciones")
    side = btn("Invitar a una persona", "ink", "person.badge.plus") + note("Desliza una invitación pendiente hacia un lado para cancelarla.")
    return frame("a", "Invitaciones", "Quién puede entrar", lst, side, top)


def invitar():
    mail = card('<div class="lbl">Correo de iCloud</div><div class="field b">sofia@ejemplo.com</div>'
                '<div class="s" style="margin-top:8px">Usa el correo de la cuenta de Apple de la persona que quieres invitar.</div>')
    code = card('<div class="s b" style="text-align:center">Código</div>'
                '<div style="text-align:center;font-size:30px;font-weight:800;letter-spacing:4px;padding:8px 0 14px">7KQ2-MX9P</div>'
                + btn("Compartir enlace", "blue", "envelope.fill"))
    steps = rows(*[line(f'<div class="tile" style="width:40px;height:40px;background:var(--sky);font-weight:800">{n}</div>', t)
                   for n, t in ((1, "Comparte la invitación"), (2, "La persona la abre y la acepta"), (3, "Ya puede ver su alcancía"))], head="¿Cómo funciona?")
    top = banner("¡Ahorremos en familia!", "Invita a alguien a tener su alcancía.", emoji("💌", 170, "right:70px;bottom:30px")) if pad else ""
    return frame("a", "Invitar a una persona", "Prepara una invitación privada.", mail + code, steps, top)


def notificaciones():
    def n(icon, color, text, on=True):
        return line(tile(icon, color, 40), text, "", switch(on))

    admin = rows(n("person.badge.plus", "lila", "Un miembro se unió a la familia"), n("pencil", "coral", "Un miembro registró un gasto"), head="Administrador")
    member = rows(n("plus.circle.fill", "blue", "Recibiste un depósito"), n("calendar", "sun", "Hoy toca tu mesada"),
                  n("target", "teal", "Ya tienes suficiente para una meta"), n("star.fill", "green", "¡Completaste una meta!", False), head="Miembro")
    perm = card(f'<div class="row g12">{tile("bell.fill", "coral", 46)}<div class="grow"><b>Permiso en este {"iPad" if pad else "iPhone"}</b><div class="s">Los avisos están permitidos.</div></div></div>'
                f'<div style="margin-top:12px">{btn("Abrir Configuración de iOS", "soft", "slider.horizontal.3")}</div>')
    top = banner("Avisos de la familia", "Para no olvidar la mesada ni las metas.", emoji("🔔", 150, "right:80px;bottom:34px")) if pad else ""
    return frame("a", "Notificaciones", "Elige qué avisos recibir.", admin + perm, member + note("Se aplica a los miembros de esta familia al sincronizar."), top)


def sincronizacion():
    top = banner("Todo está al día", "Última comprobación: 9:41", emoji("☁️", 190 if pad else 80, "right:60px;bottom:30px" if pad else "right:36px;top:30px") + emoji("✅", 64 if pad else 30, "right:60px;bottom:34px" if pad else "right:30px;top:82px"))
    state = card(f'<div class="row g12">{tile("checkmark.circle.fill", "green", 46)}<div class="grow"><b>Alcancía personal</b><div class="s">Actualizada</div></div></div>'
                 f'<div style="margin-top:12px">{btn("Comprobar ahora", "blue", "clock.arrow.circlepath")}</div>')
    pend = card(f'<div class="row g12">{tile("clock.arrow.circlepath", "sun", 46)}<div class="grow"><b>Cambios pendientes</b><div class="s">Guardados en este {"iPad" if pad else "iPhone"}</div></div><b style="font-size:28px">1</b></div>'
                f'<div style="margin-top:12px">{quiet("Descartar cambios rechazados")}</div>')
    info = note("La alcancía personal se vincula automáticamente al confirmar la membresía. «Cambios pendientes» solo aparece cuando hay algo sin enviar.")
    return frame("a", "Sincronización", "Así van tus cambios en iCloud.", state + info, pend, top)


def tengo():
    box = card('<div class="lbl">Código o enlace de iCloud</div><div class="field" style="height:84px;border-color:var(--blue)"><b style="font-size:24px;letter-spacing:3px">7KQ2-MX9P</b></div>'
               f'<div style="margin-top:14px">{btn("Buscar invitación", "ink", "envelope.fill")}</div>')
    art = (cut(XAVIER, 450, "left:0px;bottom:20px") + emoji("💌", 170, "left:390px;bottom:250px") if pad
           else cut(XAVIER, 160, "left:50px;bottom:-12px") + emoji("💌", 80, "right:60px;bottom:52px"))
    return welcome("Tengo una invitación", "Pega el código que te enviaron.", box + note("También puedes abrir el enlace desde Mensajes."), art)


def unirme():
    box = card(f'<div style="text-align:center"><div style="display:grid;place-items:center">{av(PAPA, 96)}</div><h2 style="margin-top:10px">Familia Pérez</h2>'
               '<div class="s b" style="margin-top:4px">Invitación de Papá</div><p style="margin:14px 0 18px" class="b">Únete a esta familia para usar los accesos que te habilitaron.</p></div>'
               + btn("Unirme a la familia", "blue", "checkmark.circle.fill"))
    art = (cut(CHEST, 320, "left:0px;bottom:120px") + cut(XAVIER, 390, "left:240px;bottom:10px") if pad
           else cut(CHEST, 130, "left:40px;bottom:10px") + cut(XAVIER, 150, "right:40px;bottom:-12px"))
    return welcome("Invitación privada", "¡Te están esperando!", box, art)


def cerrar_pin():
    boxes = "".join(f'<div class="pick {"on" if k < 2 else ""}" style="width:64px;height:76px;display:grid;place-items:center;font-size:34px;font-weight:800">{"•" if k < 2 else ""}</div>' for k in range(4))
    keys = "".join(f'<div style="height:52px;border-radius:14px;background:{"#fff" if k else "transparent"};display:grid;place-items:center;font-size:24px;font-weight:700">{k}</div>'
                   for k in ["1", "2", "3", "4", "5", "6", "7", "8", "9", "", "0", "⌫"])
    box = card(f'<div style="text-align:center"><h2>Escribe tu PIN</h2><div class="s" style="margin:4px 0 16px">4 números</div></div>'
               f'<div class="row g12" style="justify-content:center;margin-bottom:16px">{boxes}</div>'
               + btn("Cerrar sesión", "off") + '<div class="b" style="text-align:center;color:var(--blue);padding:14px 0 2px">Cancelar</div>')
    pad_keys = f'<div style="display:grid;grid-template-columns:repeat(3,1fr);gap:8px;background:#E4E0EC;border-radius:22px;padding:10px">{keys}</div>'
    art = cut(XAVIER, 450, "left:60px;bottom:30px") if pad else cut(XAVIER, 150, "left:108px;bottom:-12px")
    help_ = note("Pide ayuda al administrador de tu familia si no sabes el código.")
    if not pad:
        return (f'<div class="p">{gi.back("Cerrar sesión", "Pide ayuda si no sabes el código.")}{box}{pad_keys}</div>{gi.status()}')
    return welcome("Cerrar sesión", "Pide ayuda si no sabes el código.", box + help_ + pad_keys, art)


SCREENS = {
    "administrador/01-recuperar-acceso": recuperar, "administrador/02-crear-alcancia": crear,
    "administrador/03-movimiento": movimiento_admin, "administrador/04-editar-movimiento": editar,
    "administrador/05-mi-familia": familia, "administrador/06-miembros": miembros, "administrador/07-miembro-y-pin": miembro,
    "administrador/08-invitaciones": invitaciones, "administrador/09-invitar": invitar,
    "administrador/10-notificaciones": notificaciones, "administrador/11-sincronizacion": sincronizacion,
    "miembro/01-tengo-una-invitacion": tengo, "miembro/02-unirme": unirme,
    "miembro/03-movimiento": movimiento_miembro, "miembro/04-cerrar-sesion-pin": cerrar_pin,
}


def chrome(tmp, key, html, css, w, h, args):
    f = pathlib.Path(tmp) / f"{key}.html"
    margin = max(0, (500 - w) // 2)
    f.write_text(f'<!doctype html><html lang="es"><meta charset="utf-8"><style>:root{{--w:{w}px;--h:{h}px}}{css}body{{margin:0 {margin}px}}</style><body>{html}</body></html>', encoding="utf-8")
    return subprocess.run([g.CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files", f"--user-data-dir={tmp}/{key}",
                           f"--window-size={max(w, 500)},{h}", *args, f.as_uri()], capture_output=True, text=True, timeout=90, check=True).stdout


def shoot(tmp, out, key, html, css, w, h, scale):
    png = out / f"{key}.png"
    chrome(tmp, key.replace("/", "-"), html, css, w, h, [f"--force-device-scale-factor={scale}", f"--screenshot={png}"])
    if w < 500:
        subprocess.run(["sips", "-c", str(h * scale), str(w * scale), str(png)], capture_output=True, check=True)


def main():
    global pad
    want = sys.argv[1:]
    chosen = {n: f for n, f in SCREENS.items() if not want or any(x in n for x in want)}
    for out in (PAD_OUT, PHONE_OUT):
        for role in ("administrador", "miembro"):
            (out / role).mkdir(parents=True, exist_ok=True)
    pad = False
    phone = {n: f() for n, f in chosen.items()}
    pad = True
    tablet = {n: f() for n, f in chosen.items()}
    with tempfile.TemporaryDirectory() as tmp, ThreadPoolExecutor(4) as pool:
        # Alto de cada pantalla de iPhone, medido en una sola carga.
        probe = "".join(f'<section style="width:{gi.W}px">{x}</section>' for x in phone.values())
        probe += '<script>addEventListener("load",()=>{document.title=[...document.querySelectorAll("section>*:first-child")].map(e=>Math.ceil(e.getBoundingClientRect().height)).join()})</script>'
        dom = chrome(tmp, "medir", probe, gi.CSS, 2000, gi.H, ["--dump-dom"])
        heights = [max(gi.H, int(x) + 118) for x in dom.split("<title>")[1].split("<")[0].split(",")]
        jobs = [pool.submit(shoot, tmp, PHONE_OUT, n, html, gi.CSS, gi.W, h, 3) for (n, html), h in zip(phone.items(), heights)]
        jobs += [pool.submit(shoot, tmp, PAD_OUT, n, html, g.CSS, 1366, 1024, 2) for n, html in tablet.items()]
        for j in jobs:
            j.result()
        if want:
            return
        for out, device, width, height in ((PHONE_OUT, "iPhone", 1970, 480 * 874 / 402), (PAD_OUT, "iPad", 2062, 360)):
            for role in ("administrador", "miembro"):
                files = sorted((out / role).glob("[0-9]*.png"))
                size = "width:300px" if device == "iPhone" else "width:480px"
                cells = "".join(f'<div><img src="{f.as_uri()}" style="{size};border-radius:{34 if device == "iPhone" else 18}px;display:block;box-shadow:0 8px 24px rgba(33,25,79,.18)">'
                                f'<b style="display:block;margin-top:10px">{f.stem[3:].replace("-", " ").capitalize()}</b></div>' for f in files)
                html = (f'<div style="padding:40px;background:#EAF3FF"><h1 style="margin-bottom:26px">Pantallas pendientes para {device} · {role.capitalize()}</h1>'
                        f'<div style="display:flex;flex-wrap:wrap;align-items:flex-start;gap:26px">{cells}</div></div>')
                css = g.CSS + "body{height:auto;min-height:0}"
                m = html + '<script>addEventListener("load",()=>{document.title=Math.ceil(document.body.firstElementChild.getBoundingClientRect().height)})</script>'
                dom = chrome(tmp, f"alto-{device}-{role}", m, css, width, 1000, ["--dump-dom"])
                h = int(dom.split("<title>")[1].split("<")[0])
                shoot(tmp, out, f"resumen-{role}", html, css, width, h, 1)


if __name__ == "__main__":
    main()
