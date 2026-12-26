"""Modelos voxel de los 8 tipos de tanque del Modo Estrategia.

Cada tipo reutiliza el marco del tanque modular (12 x 16 voxels, frente en
z=0, orugas de generar_modelos.py) y cambia casco, torreta y cañón para que
se reconozca de un vistazo. Los Maestros (Explorador y Pesado) llevan
detalles dorados. El casco va en la pintura del ejército (oliva o arena) y
la torreta en el color de la tripulación (azul o rojo), como en el modo
normal.

Lo llama generar_modelos.py (todos()); las alturas y posiciones que necesita
Godot están copiadas en scripts/estrategia/modelos_estrategia.gd.
"""

from __future__ import annotations

from voxel import Modelo

RAMPAS = {
    "oliva": ("oliva_sombra", "oliva_medio", "oliva_luz"),
    "arena": ("arena_sombra", "arena_medio", "arena_luz"),
    "azul": ("azul_sombra", "azul_medio", "azul_luz"),
    "rojo": ("rojo_sombra", "rojo_medio", "rojo_luz"),
}

TIPOS = ("explorador", "lanzaminas", "francotirador", "ingeniero", "mortero", "cazacarros", "medio", "pesado")
CASCO_X, CASCO_Y, CASCO_Z = 12, 10, 16


# --------------------------------------------------------------------------
# Cascos (pintura del ejército)
# --------------------------------------------------------------------------

def _escapes(m: Modelo, y: int) -> None:
    m.poner(2, y, CASCO_Z - 1, "contorno")
    m.poner(9, y, CASCO_Z - 1, "contorno")


def casco_explorador(m: Modelo, medio: str) -> None:
    # cuña baja y rápida, con faros
    m.caja(2, 2, 1, 9, 3, 14, medio)
    m.caja(3, 4, 4, 8, 4, 13, medio)
    m.vaciar(2, 3, 1, 9, 3, 1)
    m.poner(3, 2, 1, "blanco")
    m.poner(8, 2, 1, "blanco")
    m.caja(3, 4, 12, 8, 4, 13, "acero_sombra")  # rejilla
    m.caja(2, 3, 14, 9, 3, 14, "oro_medio")  # franja de Maestro
    _escapes(m, 3)


def casco_lanzaminas(m: Modelo, medio: str) -> None:
    m.caja(1, 2, 1, 10, 4, 14, medio)
    m.caja(0, 4, 1, 11, 4, 9, medio)  # guardabarros
    m.vaciar(0, 4, 1, 11, 4, 1)
    # bandeja de minas atrás, con franjas de peligro
    m.caja(1, 5, 9, 10, 5, 15, "acero_sombra")
    for z in range(9, 16):
        for x in (1, 10):
            m.poner(x, 5, z, "arena_luz" if (z + x) % 2 == 0 else "contorno")
    for cx, cz in ((3, 10), (6, 10), (3, 13), (6, 13), (8, 11.5)):
        m.cilindro_y(cx + 0.5, cz + 0.5, 1.2, 6, 6, "acero_sombra")
        m.poner(int(cx), 7, int(cz), "brasa")  # espoleta
    # rampa trasera por la que caen
    m.caja(4, 2, 15, 7, 3, 15, "acero_medio")
    _escapes(m, 3)


def casco_francotirador(m: Modelo, medio: str, pintura: str) -> None:
    # estrecho y largo, con red de camuflaje
    m.caja(2, 2, 1, 9, 4, 14, medio)
    m.vaciar(2, 4, 1, 9, 4, 2)
    m.caja(3, 5, 10, 8, 5, 14, "madera_sombra" if pintura == "oliva" else "oliva_sombra")
    for x, z in ((3, 10), (5, 11), (7, 10), (4, 13), (8, 12), (6, 14)):
        m.poner(x, 5, z, "madera_luz")
    _escapes(m, 3)


def casco_ingeniero(m: Modelo, medio: str) -> None:
    m.caja(1, 2, 1, 10, 4, 14, medio)
    m.caja(0, 4, 1, 11, 4, 14, medio)
    m.vaciar(0, 4, 1, 11, 4, 1)
    # pala excavadora delante
    m.caja(0, 1, 0, 11, 3, 0, "acero_medio")
    m.caja(0, 3, 0, 11, 3, 0, "acero_luz")
    # cajas de herramientas y bidón atrás
    m.caja(1, 5, 11, 4, 6, 14, "madera_luz")
    m.caja(1, 6, 11, 4, 6, 11, "madera_sombra")
    m.caja(8, 5, 12, 10, 7, 14, "acero_medio")
    m.poner(9, 7, 13, "blanco")
    _escapes(m, 3)


def casco_mortero(m: Modelo, medio: str, pintura: str) -> None:
    # plataforma abierta con sacos alrededor del puesto
    sacos = "arena_sombra" if pintura == "arena" else "arena_luz"
    m.caja(1, 2, 1, 10, 4, 14, medio)
    m.caja(0, 4, 1, 11, 4, 14, medio)
    m.vaciar(0, 4, 1, 11, 4, 1)
    for z in (5, 13):
        m.caja(2, 5, z, 9, 5, z, sacos)
    for x in (2, 9):
        m.caja(x, 5, 5, x, 5, 13, sacos)
    m.caja(3, 5, 14, 8, 6, 15, "madera_luz")  # proyectiles
    for x in (4, 6):
        m.poner(x, 7, 14, "brasa")
    _escapes(m, 3)


def casco_cazacarros(m: Modelo, medio: str) -> None:
    # casamata baja e inclinada: el cañón sale del propio casco
    m.caja(1, 2, 0, 10, 4, 15, medio)
    m.caja(0, 4, 0, 11, 4, 15, medio)
    m.caja(1, 5, 3, 10, 6, 13, medio)
    m.caja(2, 7, 5, 9, 7, 12, medio)
    m.vaciar(1, 6, 3, 10, 6, 3)
    m.vaciar(0, 4, 0, 11, 4, 0)
    m.caja(4, 4, 1, 7, 6, 2, "acero_sombra")  # mantelete del cañón
    for x in (1, 4, 7, 10):
        m.poner(x, 5, 4, "acero_luz")
    m.caja(3, 5, 14, 8, 5, 15, "acero_sombra")
    _escapes(m, 4)


def casco_medio(m: Modelo, medio: str) -> None:
    m.caja(1, 2, 1, 10, 4, 14, medio)
    m.caja(0, 4, 1, 11, 4, 14, medio)
    m.caja(2, 5, 3, 9, 5, 13, medio)
    m.vaciar(0, 4, 1, 11, 4, 1)
    m.vaciar(2, 5, 3, 9, 5, 3)
    m.caja(9, 5, 11, 10, 6, 13, "madera_luz")
    m.caja(1, 5, 12, 2, 6, 13, "acero_sombra")  # bidones
    m.poner(1, 6, 12, "acero_medio")
    _escapes(m, 3)


def casco_pesado(m: Modelo, medio: str, sombra: str) -> None:
    m.caja(3, 2, 1, 8, 3, 14, sombra)
    m.caja(0, 4, 0, 11, 6, 15, medio)
    m.vaciar(0, 6, 0, 11, 6, 1)
    m.vaciar(0, 5, 0, 11, 5, 0)
    # faldones sobre las orugas con remaches dorados
    for x in (0, 11):
        m.caja(x, 2, 1, x, 3, 14, medio)
        for z in (2, 5, 8, 11, 14):
            m.poner(x, 3, z, "oro_medio")
    for x in (1, 4, 7, 10):
        m.poner(x, 5, 1, "oro_luz")
    m.caja(2, 6, 12, 9, 6, 14, "acero_sombra")
    _escapes(m, 4)


def casco(tipo: str, pintura: str) -> Modelo:
    sombra, medio, luz = RAMPAS[pintura]
    m = Modelo(f"estr_casco_{tipo}_{pintura}", CASCO_X, CASCO_Y, CASCO_Z)
    if tipo == "pesado":
        casco_pesado(m, medio, sombra)
    elif tipo in ("francotirador", "mortero"):
        {"francotirador": casco_francotirador, "mortero": casco_mortero}[tipo](m, medio, pintura)
    else:
        {
            "explorador": casco_explorador,
            "lanzaminas": casco_lanzaminas,
            "ingeniero": casco_ingeniero,
            "cazacarros": casco_cazacarros,
            "medio": casco_medio,
        }[tipo](m, medio)
    m.sombrear((sombra, medio, luz))
    return m


# --------------------------------------------------------------------------
# Torretas (color de la tripulación)
# --------------------------------------------------------------------------

def torreta(tipo: str, equipo: str) -> Modelo:
    sombra, medio, luz = RAMPAS[equipo]
    if tipo == "explorador":
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 6, 9, 6)
        m.cilindro_y(3, 3, 2.3, 0, 1, medio)
        m.caja(2, 2, 2, 3, 2, 3, "acero_medio")
        m.caja(4, 2, 4, 4, 8, 4, "contorno")  # antena
        m.caja(5, 7, 4, 5, 8, 4, "oro_luz")  # banderín de Maestro
    elif tipo == "lanzaminas":
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 6, 4, 6)
        m.caja(1, 0, 1, 4, 1, 4, medio)
        m.caja(2, 2, 2, 3, 2, 3, "acero_medio")
        m.poner(4, 2, 4, "acero_luz")  # baliza
        m.poner(4, 3, 4, "brasa")
    elif tipo == "francotirador":
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 8, 5, 10)
        m.caja(1, 0, 1, 6, 1, 8, medio)
        m.caja(2, 2, 3, 5, 2, 7, medio)
        m.vaciar(1, 1, 1, 6, 1, 1)
        # mira telescópica en el lado derecho
        m.caja(6, 2, 2, 6, 3, 6, "acero_sombra")
        m.poner(6, 3, 2, "blanco")
        m.poner(6, 2, 6, "blanco")
    elif tipo == "ingeniero":
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 8, 10, 10)
        m.caja(1, 0, 3, 6, 2, 8, medio)
        m.caja(3, 3, 5, 4, 3, 6, "acero_medio")
        # brazo grúa que sube hacia delante, con su gancho
        for k in range(6):
            m.caja(3, 3 + k, 5 - k // 2, 4, 3 + k, 5 - k // 2, "arena_luz" if k % 2 == 0 else "contorno")
        m.caja(3, 8, 0, 4, 8, 2, "arena_luz")
        m.caja(3, 5, 0, 3, 7, 0, "contorno")  # cable
        m.caja(2, 4, 0, 4, 4, 0, "acero_luz")  # llave
        m.poner(3, 3, 0, "acero_luz")
    elif tipo == "mortero":
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 8, 10, 8)
        m.cilindro_y(4, 4, 3.4, 0, 0, medio)  # anillo del puesto
        m.cilindro_y(4, 4, 2.2, 0, 0, sombra)
        m.caja(3, 1, 4, 4, 2, 5, "acero_sombra")  # afuste
        # tubo grueso apuntando al cielo, hacia delante
        for k in range(7):
            z = 5 - k // 2
            m.caja(2, 1 + k, z - 1, 5, 1 + k, z, "acero_medio")
        m.caja(2, 8, 0, 5, 8, 2, "acero_sombra")  # boca
        m.vaciar(3, 8, 1, 4, 8, 1)
        m.caja(2, 7, 2, 5, 7, 2, medio)  # anilla de la tripulación
    elif tipo == "cazacarros":
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 4, 3, 4)
        m.cilindro_y(2, 2, 1.8, 0, 1, medio)  # cúpula del jefe de carro
        m.poner(1, 2, 1, "acero_luz")
    elif tipo == "medio":
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 8, 5, 8)
        m.caja(1, 0, 1, 6, 2, 6, medio)
        for x in (1, 6):
            for z in (1, 6):
                m.quitar(x, 2, z)
        m.caja(2, 0, 0, 5, 1, 0, sombra)
        m.caja(3, 3, 3, 4, 3, 5, "acero_medio")
        m.poner(3, 3, 4, "acero_luz")
        m.caja(5, 3, 6, 5, 4, 6, "contorno")
        m.caja(0, 1, 3, 0, 1, 5, "acero_sombra")  # lanzahumos
    else:  # pesado
        m = Modelo(f"estr_torreta_{tipo}_{equipo}", 10, 5, 10)
        m.caja(1, 0, 1, 8, 2, 8, medio)
        m.vaciar(1, 2, 1, 8, 2, 1)
        m.caja(2, 0, 0, 7, 1, 0, sombra)
        m.caja(1, 3, 4, 8, 3, 7, medio)
        m.caja(2, 4, 5, 3, 4, 6, "acero_medio")
        m.caja(1, 2, 8, 8, 2, 8, "oro_medio")  # franja de Maestro
        m.poner(6, 4, 6, "oro_luz")  # estrella del jefe
        m.caja(7, 4, 7, 7, 4, 8, "contorno")
    m.sombrear((sombra, medio, luz))
    return m


# --------------------------------------------------------------------------
# Cañones: (grosor en voxels, largo en voxels); el pivote queda en la base
# del cañón (z = largo) y el cañón sale hacia delante.
# --------------------------------------------------------------------------

CANONES = {
    "explorador": (1, 6),
    "lanzaminas": (1, 5),
    "francotirador": (1, 12),
    "ingeniero": (1, 4),
    "cazacarros": (3, 10),
    "medio": (2, 9),
    "pesado": (3, 11),
}


def canon(tipo: str) -> Modelo:
    g, largo = CANONES[tipo]
    lado = g + 2
    m = Modelo(f"estr_canon_{tipo}", lado, lado, largo * 2)
    m.caja(1, 1, 1, g, g, largo - 1, "acero_medio")
    m.caja(0, 0, 0, lado - 1, lado - 1, 1, "oro_medio" if tipo == "pesado" else "acero_sombra")
    if g == 3:
        for x in (0, lado - 1):
            for y in (0, lado - 1):
                for z in (0, 1):
                    m.quitar(x, y, z)
    m.pintar_si(lambda x, y, z: z > 1 and y == g, "acero_luz")
    if tipo == "francotirador":  # silenciador y bípode
        m.caja(0, 0, 2, lado - 1, lado - 1, 4, "acero_sombra")
    return m


# --------------------------------------------------------------------------
# Obstáculos del tablero
# --------------------------------------------------------------------------

def bidones() -> Modelo:
    """Tres bidones rojos con franja de aviso: explotan si les disparas."""
    m = Modelo("estr_bidones", 12, 9, 12)
    for (cx, cz, alto) in ((3.5, 3.5, 8), (8.5, 4.5, 7), (5.5, 8.5, 6)):
        m.cilindro_y(cx, cz, 2.7, 0, alto, "rojo_medio")
        m.cilindro_y(cx, cz, 2.7, alto - 3, alto - 2, "oro_luz")
        m.cilindro_y(cx, cz, 2.7, 1, 1, "rojo_sombra")
        m.cilindro_y(cx, cz, 2.0, alto, alto, "rojo_luz")
        m.poner(round(cx) - 1, alto, round(cz) - 1, "contorno")
    return m


def rampa() -> Modelo:
    """Un montículo de tablones con flechas doradas: se salta desde cualquier lado."""
    m = Modelo("estr_rampa", 14, 5, 14)
    for nivel in range(4):
        m.caja(nivel, nivel, nivel, 13 - nivel, nivel, 13 - nivel, "madera_luz" if nivel % 2 == 0 else "madera_sombra")
    m.caja(4, 4, 4, 9, 4, 9, "acero_medio")
    # una flecha dorada en cada ladera, apuntando hacia fuera: «salta por aquí»
    for lado in range(4):
        for paso in range(3):
            ancho = 2 - paso if paso < 2 else 0
            for k in range(-ancho, ancho + 1):
                a = 6 + k if k < 0 else 7 + k
                b = paso
                y = paso
                x, z = {0: (a, b), 1: (a, 13 - b), 2: (b, a), 3: (13 - b, a)}[lado]
                m.poner(x, y, z, "oro_luz")
    m.caja(6, 4, 6, 7, 4, 7, "oro_medio")
    return m


def bloque() -> Modelo:
    """Un bloque de hormigón con franjas de aviso y argollas: se empuja a tiros."""
    m = Modelo("estr_bloque", 12, 11, 12)
    m.caja(1, 0, 1, 10, 9, 10, "acero_medio")
    m.caja(1, 9, 1, 10, 9, 10, "acero_luz")
    m.caja(1, 0, 1, 10, 0, 10, "acero_sombra")
    # franjas amarillas y negras en la base
    for x in range(1, 11):
        color = "oro_medio" if (x // 2) % 2 == 0 else "contorno"
        m.poner(x, 1, 1, color)
        m.poner(x, 1, 10, color)
        m.poner(1, 1, x, color)
        m.poner(10, 1, x, color)
    # argollas en las caras
    for (x, z) in ((5, 0), (6, 0), (5, 11), (6, 11)):
        m.poner(x, 6, z, "contorno")
        m.poner(x, 5, z, "acero_luz")
    for (x, z) in ((0, 5), (0, 6), (11, 5), (11, 6)):
        m.poner(x, 6, z, "contorno")
        m.poner(x, 5, z, "acero_luz")
    # grietas
    for (x, y, z) in ((3, 7, 1), (4, 6, 1), (4, 5, 1), (8, 4, 10), (7, 3, 10)):
        m.poner(x, y, z, "acero_sombra")
    return m


def todos() -> list[Modelo]:
    modelos: list[Modelo] = [bidones(), rampa(), bloque()]
    for tipo in TIPOS:
        for pintura in ("oliva", "arena"):
            modelos.append(casco(tipo, pintura))
        for equipo in ("azul", "rojo"):
            modelos.append(torreta(tipo, equipo))
        if tipo in CANONES:
            modelos.append(canon(tipo))
    return modelos
