"""Genera los modelos voxel de BLINDADO.

Uso (desde la raíz del proyecto):
    python tools/voxel/generar_modelos.py            # código -> .vox -> .obj
    python tools/voxel/generar_modelos.py --solo-obj # .vox ya editados -> .obj

Con --solo-obj no se toca ningún .vox: sirve para retocar un modelo en
MagicaVoxel y volver a sacar su .obj con la misma escala, pivote y paleta.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from voxel import C, PALETA, Modelo, escribir_obj, escribir_paleta_png, leer_vox  # noqa: E402

RAIZ = Path(__file__).resolve().parents[2]
DIR_VOX = RAIZ / "assets" / "voxel"
DIR_OBJ = RAIZ / "assets" / "modelos"

RAMPAS = {
    "oliva": ("oliva_sombra", "oliva_medio", "oliva_luz"),
    "arena": ("arena_sombra", "arena_medio", "arena_luz"),
    "acero": ("acero_sombra", "acero_medio", "acero_luz"),
    "azul": ("azul_sombra", "azul_medio", "azul_luz"),
    "rojo": ("rojo_sombra", "rojo_medio", "rojo_luz"),
    "oro": ("oro_sombra", "oro_medio", "oro_luz"),
}

# Marco del tanque: 12 voxels de ancho (x) y 16 de largo (z); el frente es z=0.
TANQUE_X, TANQUE_Y, TANQUE_Z = 12, 8, 16


# --------------------------------------------------------------------------
# Tanque modular
# --------------------------------------------------------------------------

def orugas(variante: str) -> Modelo:
    m = Modelo(f"orugas_{variante}", TANQUE_X, TANQUE_Y, TANQUE_Z)
    ancho = 3 if variante == "anchas" else 2
    for x0 in (0, TANQUE_X - ancho):
        m.caja(x0, 0, 0, x0 + ancho - 1, 3, TANQUE_Z - 1, "acero_sombra")
        # extremos redondeados
        for z in (0, TANQUE_Z - 1):
            for y in (0, 3):
                for x in range(x0, x0 + ancho):
                    m.quitar(x, y, z)
        # tacos de la cadena arriba y abajo
        for z in range(TANQUE_Z):
            if z % 2 == 0:
                for x in range(x0, x0 + ancho):
                    for y in (0, 3):
                        if (x, y, z) in m.v:
                            m.poner(x, y, z, "contorno")
        # ruedas en la cara exterior
        x_ext = 0 if x0 == 0 else TANQUE_X - 1
        for zr in (2, 6, 9, 13):
            for dz in (0, 1):
                for y in (1, 2):
                    m.poner(x_ext, y, zr + dz, "acero_medio")
            m.poner(x_ext, 2, zr, "acero_luz")
    return m


ALTURA_CASCO = {"S": 5, "M": 6, "L": 7}  # y de la cara superior (donde va la torreta)


def casco(tamano: str, pintura: str) -> Modelo:
    sombra, medio, luz = RAMPAS[pintura]
    m = Modelo(f"casco_{tamano}_{pintura}", TANQUE_X, TANQUE_Y, TANQUE_Z)
    if tamano == "S":
        m.caja(2, 2, 2, 9, 4, 13, medio)
        m.vaciar(2, 4, 2, 9, 4, 2)  # bisel delantero
        m.caja(4, 4, 11, 7, 4, 12, "acero_sombra")  # rejilla del motor
    elif tamano == "M":
        m.caja(1, 2, 1, 10, 4, 14, medio)
        m.caja(0, 4, 1, 11, 4, 14, medio)  # guardabarros sobre las orugas
        m.caja(2, 5, 3, 9, 5, 13, medio)
        m.vaciar(0, 4, 1, 11, 4, 1)
        m.vaciar(2, 5, 3, 9, 5, 3)
        m.caja(8, 5, 11, 9, 5, 13, "madera_luz")  # caja de herramientas
        m.caja(3, 5, 12, 6, 5, 13, "acero_sombra")
    else:  # L
        m.caja(3, 2, 1, 8, 3, 14, sombra)
        m.caja(0, 4, 0, 11, 6, 15, medio)
        m.vaciar(0, 6, 0, 11, 6, 1)  # bisel delantero en dos escalones
        m.vaciar(0, 5, 0, 11, 5, 0)
        for x in (1, 4, 7, 10):  # remaches del glacis
            m.poner(x, 5, 1, "acero_luz")
        m.caja(2, 6, 12, 9, 6, 14, "acero_sombra")
        m.caja(0, 6, 14, 0, 6, 15, "acero_sombra")
        m.caja(11, 6, 14, 11, 6, 15, "acero_sombra")
    # tubos de escape atrás
    zt = TANQUE_Z - 1
    m.poner(2, 3 if tamano != "L" else 4, zt, "contorno")
    m.poner(9, 3 if tamano != "L" else 4, zt, "contorno")
    m.sombrear((sombra, medio, luz))
    return m


def torreta(equipo: str) -> Modelo:
    sombra, medio, luz = RAMPAS[equipo]
    m = Modelo(f"torreta_{equipo}", 8, 5, 8)
    m.caja(1, 0, 1, 6, 2, 6, medio)
    for x in (1, 6):
        for z in (1, 6):
            m.quitar(x, 2, z)
    m.caja(2, 0, 0, 5, 1, 0, sombra)  # mantelete delantero
    m.caja(3, 3, 3, 4, 3, 5, "acero_medio")  # escotilla
    m.poner(3, 3, 4, "acero_luz")
    m.caja(5, 3, 6, 5, 4, 6, "contorno")  # antena
    m.sombrear((sombra, medio, luz))
    return m


CANON_GROSOR = {"fino": 1, "medio": 2, "grueso": 3}


def canon(grosor: str) -> Modelo:
    g = CANON_GROSOR[grosor]
    lado = g + 2
    m = Modelo(f"canon_{grosor}", lado, lado, 20)
    # el pivote (centro de la base de la caja) queda en z=10: el cañón nace ahí
    m.caja(1, 1, 1, g, g, 9, "acero_medio")
    m.caja(0, 0, 0, lado - 1, lado - 1, 1, "acero_sombra")  # freno de boca
    if g == 3:
        for x in (0, lado - 1):
            for y in (0, lado - 1):
                for z in (0, 1):
                    m.quitar(x, y, z)
    m.pintar_si(lambda x, y, z: z > 1 and y == g, "acero_luz")
    return m


# --------------------------------------------------------------------------
# Piezas (cartas del reparto y bandeja)
# --------------------------------------------------------------------------

def pieza_remache() -> Modelo:
    m = Modelo("pieza_remache", 10, 9, 10)
    m.cilindro_y(5, 5, 1.6, 0, 3, "acero_sombra")
    m.esfera(5, 3.5, 5, 4.6, "acero_medio")
    m.vaciar(0, 0, 0, 9, 3, 9)
    m.cilindro_y(5, 5, 1.6, 0, 3, "acero_sombra")
    m.pintar_si(lambda x, y, z: y >= 7 and x <= 5 and z <= 5, "acero_luz")
    return m


def pieza_perno() -> Modelo:
    m = Modelo("pieza_perno", 8, 12, 8)
    m.cilindro_y(4, 4, 1.7, 0, 8, "acero_medio")
    for y in range(0, 9, 2):
        m.pintar_si(lambda x, yy, z, y=y: yy == y, "acero_sombra")
    m.cilindro_y(4, 4, 3.7, 9, 11, "acero_medio")
    m.pintar_si(lambda x, y, z: y == 11, "acero_luz")
    return m


def pieza_placa() -> Modelo:
    m = Modelo("pieza_placa", 12, 4, 10)
    m.caja(0, 0, 1, 11, 1, 8, "oliva_medio")
    m.caja(0, 0, 1, 11, 0, 8, "oliva_sombra")
    for x, z in ((1, 2), (10, 2), (1, 7), (10, 7), (5, 2), (6, 7)):
        m.poner(x, 2, z, "acero_luz")
    m.caja(3, 1, 4, 8, 1, 5, "arena_medio")  # franja de pintura
    m.pintar_si(lambda x, y, z: y == 1 and (z == 1 or x == 0), "oliva_luz")
    return m


def pieza_engranaje() -> Modelo:
    import math

    m = Modelo("pieza_engranaje", 13, 13, 4)
    cx = cy = 6.5
    for x in range(13):
        for y in range(13):
            dx, dy = x + 0.5 - cx, y + 0.5 - cy
            r = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            diente = math.cos(ang * 8) > 0.3
            if 1.6 <= r <= 4.4 or (4.4 < r <= 6.2 and diente):
                for z in (1, 2):
                    m.poner(x, y, z, "acero_medio")
            if 1.6 <= r <= 2.6:
                for z in (0, 1, 2, 3):
                    m.poner(x, y, z, "acero_luz")
    m.pintar_si(lambda x, y, z: z == 2 and y >= 8, "acero_luz")
    m.pintar_si(lambda x, y, z: z == 1 and y <= 4, "acero_sombra")
    return m


def pieza_oruga() -> Modelo:
    m = Modelo("pieza_oruga", 13, 8, 6)
    m.caja(1, 0, 1, 11, 7, 4, "acero_sombra")
    m.vaciar(2, 1, 1, 10, 6, 4)
    for (x, y) in ((1, 0), (11, 0), (1, 7), (11, 7)):
        m.vaciar(x, y, 1, x, y, 4)
    m.caja(0, 2, 1, 0, 5, 4, "acero_sombra")
    m.caja(12, 2, 1, 12, 5, 4, "acero_sombra")
    for x in range(1, 12, 2):
        m.pintar_si(lambda xx, y, z, x=x: xx == x and y in (0, 7), "contorno")
    for cx in (3.5, 9.5):
        m.cilindro_z(cx, 4, 2.2, 1, 4, "acero_medio")
        m.cilindro_z(cx, 4, 0.8, 0, 5, "acero_luz")
    return m


def pieza_canon() -> Modelo:
    m = Modelo("pieza_canon", 7, 7, 15)
    m.caja(1, 0, 9, 5, 2, 13, "oliva_medio")
    m.cilindro_z(3.5, 3.5, 1.6, 1, 12, "acero_medio")
    m.cilindro_z(3.5, 3.5, 2.4, 0, 1, "acero_sombra")
    m.pintar_si(lambda x, y, z: y == 4 and 1 < z < 12, "acero_luz")
    m.sombrear(RAMPAS["oliva"])
    return m


def pieza_torreta() -> Modelo:
    m = Modelo("pieza_torreta", 10, 7, 14)
    m.caja(1, 0, 5, 8, 3, 12, "oliva_medio")
    for x in (1, 8):
        for z in (5, 12):
            m.quitar(x, 3, z)
    m.caja(3, 4, 8, 5, 4, 10, "acero_medio")
    m.caja(4, 1, 0, 5, 2, 4, "acero_medio")
    m.caja(3, 0, 0, 6, 3, 1, "acero_sombra")
    m.sombrear(RAMPAS["oliva"])
    return m


def pieza_reactor() -> Modelo:
    m = Modelo("pieza_reactor", 8, 13, 8)
    m.caja(1, 0, 1, 6, 11, 6, "acero_medio")
    for x, z in ((1, 1), (6, 1), (1, 6), (6, 6)):
        m.caja(x, 0, z, x, 11, z, "acero_sombra")
    for y0 in (2, 6):
        m.caja(2, y0, 1, 5, y0 + 2, 6, "brasa")
        m.caja(1, y0, 2, 6, y0 + 2, 5, "brasa")
        m.caja(2, y0, 2, 5, y0 + 2, 5, "brasa")
    for y in (1, 5, 9):
        m.caja(1, y, 1, 6, y, 6, "acero_sombra")
    m.caja(2, 12, 2, 5, 12, 5, "acero_luz")
    m.poner(3, 12, 3, "oro_medio")
    m.poner(4, 12, 4, "oro_medio")
    return m


def _interrogacion(m: Modelo, color: str, x0: int, y0: int, cara: str) -> None:
    patron = [
        ".###.",
        "#...#",
        "....#",
        "...#.",
        "..#..",
        ".....",
        "..#..",
    ]
    for fila, linea in enumerate(patron):
        for col, ch in enumerate(linea):
            if ch != "#":
                continue
            y = y0 + (len(patron) - 1 - fila)
            # "col" crece hacia la derecha de quien mira esa cara desde fuera.
            if cara == "frente":
                m.poner(m.sx - 1 - (x0 + col), y, 0, color)
            elif cara == "atras":
                m.poner(x0 + col, y, m.sz - 1, color)
            elif cara == "izquierda":
                m.poner(0, y, x0 + col, color)
            else:
                m.poner(m.sx - 1, y, m.sz - 1 - (x0 + col), color)


def pieza_tapada(maestra: bool) -> Modelo:
    nombre = "pieza_tapada_maestra" if maestra else "pieza_tapada"
    m = Modelo(nombre, 9, 9, 9)
    sombra, medio, luz = RAMPAS["oro" if maestra else "acero"]
    m.caja(0, 0, 0, 8, 8, 8, medio)
    for e in (0, 8):
        for f in (0, 8):
            m.caja(e, 0, f, e, 8, f, sombra)
            m.caja(e, f, 0, e, f, 8, sombra)
            m.caja(0, e, f, 8, e, f, sombra)
    m.pintar_si(lambda x, y, z: y == 8 and 0 < x < 8 and 0 < z < 8, luz)
    signo = "blanco" if maestra else "arena_luz"
    for cara in ("frente", "atras", "izquierda", "derecha"):
        _interrogacion(m, signo, 2, 1, cara)
    return m


def _caja_cuerpo(m: Modelo, alto: int) -> None:
    m.caja(0, 0, 0, 13, alto - 1, 13, "madera_luz")
    for y in (3, 6):
        if y < alto:
            m.pintar_si(lambda x, yy, z, y=y: yy == y, "madera_sombra")
    for e in (0, 13):
        for f in (0, 13):
            m.caja(e, 0, f, e, alto - 1, f, "acero_medio")
    # flecha de "arriba" pintada en arena en las cuatro caras
    flecha = [(6, 8), (5, 7), (6, 7), (7, 7), (4, 6), (6, 6), (8, 6), (6, 5), (6, 4), (6, 2), (6, 1)]
    for (u, y) in flecha:
        if y >= alto:
            continue
        m.poner(u + 1, y, 0, "arena_luz")
        m.poner(u + 1, y, 13, "arena_luz")
        m.poner(0, y, u + 1, "arena_luz")
        m.poner(13, y, u + 1, "arena_luz")


def _caja_tapa(m: Modelo, y: int) -> None:
    m.caja(0, y, 0, 13, y, 13, "madera_sombra")
    m.caja(1, y, 1, 12, y, 12, "madera_luz")
    for e in (0, 13):
        for f in (0, 13):
            m.poner(e, y, f, "acero_medio")
    m.caja(0, y, 6, 13, y, 7, "acero_sombra")  # fleje


def caja_suministros() -> Modelo:
    """La caja entera (para la UI o la arena)."""
    m = Modelo("caja_suministros", 14, 11, 14)
    _caja_cuerpo(m, 10)
    _caja_tapa(m, 10)
    return m


def caja_cuerpo() -> Modelo:
    """La caja sin tapa, para la animación del reparto."""
    m = Modelo("caja_cuerpo", 14, 10, 14)
    _caja_cuerpo(m, 10)
    m.vaciar(1, 2, 1, 12, 9, 12)  # hueca por dentro
    m.caja(1, 1, 1, 12, 1, 12, "madera_sombra")  # paja del fondo
    m.pintar_si(lambda x, y, z: y == 1 and (x + z) % 3 == 0 and 0 < x < 13 and 0 < z < 13, "arena_medio")
    return m


def caja_tapa() -> Modelo:
    m = Modelo("caja_tapa", 14, 1, 14)
    _caja_tapa(m, 0)
    return m


def paracaidas() -> Modelo:
    """Cúpula a franjas roja y blanca con 4 cuerdas que bajan a la caja
    (las cuerdas acaban en las esquinas de una caja de 14 voxels)."""
    m = Modelo("paracaidas", 29, 24, 29)
    cx, cy, cz = 14.5, 13.0, 14.5
    import math
    for x in range(29):
        for y in range(13, 24):
            for z in range(29):
                dx, dy, dz = x + 0.5 - cx, (y + 0.5 - cy) / 0.65, z + 0.5 - cz
                d = math.sqrt(dx * dx + dy * dy + dz * dz)
                if 12.2 <= d <= 14.0:
                    sector = int((math.atan2(dz, dx) + math.pi) / (2 * math.pi) * 8) % 8
                    m.poner(x, y, z, "rojo_medio" if sector % 2 == 0 else "blanco")
    m.pintar_si(lambda x, y, z: y == 13, "rojo_sombra")  # borde de la tela
    for sx in (-1, 1):
        for sz in (-1, 1):
            x0, z0 = 14 + sx * 6, 14 + sz * 6
            x1, z1 = 14 + sx * 10, 14 + sz * 10
            for paso in range(15):
                f = paso / 14
                m.poner(round(x0 + (x1 - x0) * f), paso, round(z0 + (z1 - z0) * f), "acero_sombra")
    return m


# --------------------------------------------------------------------------
# Arena
# --------------------------------------------------------------------------

def sacos() -> Modelo:
    m = Modelo("cobertura_sacos", 16, 6, 6)
    for fila, (y0, desfase) in enumerate(((0, 0), (2, 2), (4, 0))):
        ancho_fila = 16 if fila < 2 else 12
        for x0 in range(desfase, desfase + ancho_fila, 4):
            if x0 + 3 >= 16:
                continue
            z0, z1 = (0, 5) if fila < 2 else (1, 4)
            m.caja(x0, y0, z0, x0 + 3, y0 + 1, z1, "arena_medio")
            m.caja(x0 + 3, y0, z0, x0 + 3, y0 + 1, z1, "arena_sombra")
            m.poner(x0 + 1, y0 + 1, z0, "arena_luz")
    m.sombrear(RAMPAS["arena"])
    return m


def muro() -> Modelo:
    m = Modelo("cobertura_muro", 16, 8, 4)
    m.caja(0, 0, 0, 15, 7, 3, "acero_medio")
    for y in (2, 5):
        m.pintar_si(lambda x, yy, z, y=y: yy == y and z in (0, 3), "acero_sombra")
    for x in (4, 11):
        m.pintar_si(lambda xx, y, z, x=x: xx == x and z in (0, 3) and y not in (2, 5), "acero_sombra")
    m.vaciar(13, 7, 0, 15, 7, 3)
    m.vaciar(15, 6, 0, 15, 6, 3)
    m.sombrear(RAMPAS["acero"])
    return m


def valla() -> Modelo:
    m = Modelo("cobertura_valla", 16, 6, 3)
    for x in (1, 14):
        m.caja(x, 0, 0, x, 5, 2, "acero_sombra")
    m.caja(0, 1, 1, 15, 2, 1, "madera_luz")
    m.caja(0, 4, 1, 15, 5, 1, "madera_luz")
    m.pintar_si(lambda x, y, z: y in (1, 4) and x % 5 == 3, "madera_sombra")
    return m


def bidon() -> Modelo:
    m = Modelo("cobertura_bidon", 6, 8, 6)
    m.cilindro_y(3, 3, 2.7, 0, 7, "oliva_medio")
    for y in (1, 6):
        m.cilindro_y(3, 3, 2.7, y, y, "acero_medio")
    m.cilindro_y(3, 3, 2.0, 7, 7, "oliva_luz")
    m.poner(2, 7, 2, "contorno")
    return m


def roca_grande() -> Modelo:
    """Roca de 2×2 unidades que ocupa una celda entera de la arena."""
    import random
    rng = random.Random(7)
    m = Modelo("roca_grande", 16, 13, 16)
    for (cx, cy, cz, r) in ((8, 4, 8, 7.2), (5, 7, 6, 4.5), (10, 8, 9, 4.8), (7, 10, 9, 3.4)):
        m.esfera(cx, cy, cz, r, "acero_medio")
    m.vaciar(0, 0, 0, 15, -1, 15)
    for (x, y, z) in list(m.v):
        if rng.random() < 0.08:
            m.v[(x, y, z)] = C["acero_sombra"]
    m.sombrear(RAMPAS["acero"])
    m.pintar_si(lambda x, y, z: (x, y + 1, z) not in m.v and y >= 9 and (x * 3 + z) % 4 == 0, "oliva_medio")
    return m


def roca_pequena() -> Modelo:
    m = Modelo("roca_pequena", 10, 6, 9)
    m.esfera(5, 1.5, 4.5, 4.3, "acero_medio")
    m.esfera(3, 3, 4, 2.6, "acero_medio")
    m.sombrear(RAMPAS["acero"])
    return m


def caja_madera() -> Modelo:
    """Caja de madera de 1×1 unidades: se rompe a disparos."""
    m = Modelo("caja_madera", 8, 8, 8)
    m.caja(0, 0, 0, 7, 7, 7, "madera_luz")
    for e in (0, 7):
        for f in (0, 7):
            m.caja(e, 0, f, e, 7, f, "madera_sombra")
            m.caja(e, f, 0, e, f, 7, "madera_sombra")
            m.caja(0, e, f, 7, e, f, "madera_sombra")
    m.pintar_si(lambda x, y, z: (x == y and z in (0, 7)) or (z == y and x in (0, 7)), "madera_sombra")
    return m


def bunker() -> Modelo:
    """Búnker de hormigón de 4×4 unidades con una tronera: tapa la vista."""
    m = Modelo("bunker", 32, 14, 32)
    m.caja(1, 0, 1, 30, 11, 30, "acero_medio")
    m.caja(0, 0, 0, 31, 2, 31, "acero_sombra")  # zócalo
    m.caja(3, 12, 3, 28, 13, 28, "acero_medio")  # techo escalonado
    m.vaciar(6, 6, 0, 25, 8, 1)  # tronera
    m.caja(6, 6, 2, 25, 8, 2, "contorno")
    m.vaciar(6, 6, 30, 25, 8, 31)
    m.caja(6, 6, 29, 25, 8, 29, "contorno")
    for x in (8, 16, 24):
        m.pintar_si(lambda xx, y, z, x=x: xx == x and y < 12 and z in (1, 30), "acero_sombra")
    m.sombrear(RAMPAS["acero"])
    m.caja(12, 14, 12, 19, 13, 19, "acero_luz")
    m.caja(4, 13, 24, 7, 13, 27, "oliva_medio")  # musgo
    return m


def _viga(m: Modelo, a: tuple, b: tuple, grosor: int, color: str) -> None:
    pasos = max(abs(b[i] - a[i]) for i in range(3)) * 2 + 1
    for k in range(pasos + 1):
        f = k / pasos
        x, y, z = (round(a[i] + (b[i] - a[i]) * f) for i in range(3))
        m.caja(x, y, z, x + grosor - 1, y + grosor - 1, z + grosor - 1, color)


def erizo() -> Modelo:
    """Erizo antitanque: tres vigas de acero cruzadas."""
    m = Modelo("erizo", 10, 9, 10)
    _viga(m, (0, 0, 0), (8, 7, 8), 2, "acero_sombra")
    _viga(m, (8, 0, 0), (0, 7, 8), 2, "acero_medio")
    _viga(m, (4, 0, 8), (4, 7, 0), 2, "acero_medio")
    return m


def hierba() -> Modelo:
    """Matojo decorativo (no choca con nada)."""
    m = Modelo("hierba", 5, 3, 5)
    for (x, y, z, c) in ((1, 0, 2, "oliva_medio"), (1, 1, 2, "oliva_luz"), (2, 0, 1, "oliva_sombra"),
                         (3, 0, 3, "oliva_medio"), (3, 1, 3, "oliva_luz"), (3, 2, 3, "oliva_luz"),
                         (2, 0, 3, "oliva_medio"), (0, 0, 4, "oliva_sombra"), (4, 0, 0, "oliva_medio")):
        m.poner(x, y, z, c)
    return m


def todos() -> list[Modelo]:
    modelos: list[Modelo] = [orugas("anchas"), orugas("finas")]
    for tamano in ("S", "M", "L"):
        for pintura in ("oliva", "arena", "acero"):
            modelos.append(casco(tamano, pintura))
    modelos += [torreta("azul"), torreta("rojo")]
    modelos += [canon(g) for g in ("fino", "medio", "grueso")]
    modelos += [
        pieza_remache(),
        pieza_perno(),
        pieza_placa(),
        pieza_engranaje(),
        pieza_oruga(),
        pieza_canon(),
        pieza_torreta(),
        pieza_reactor(),
        pieza_tapada(False),
        pieza_tapada(True),
        caja_suministros(),
        caja_cuerpo(),
        caja_tapa(),
        paracaidas(),
        sacos(),
        muro(),
        valla(),
        bidon(),
        roca_grande(),
        roca_pequena(),
        caja_madera(),
        bunker(),
        erizo(),
        hierba(),
    ]
    from modelos_estrategia import todos as todos_estrategia  # noqa: PLC0415

    modelos += todos_estrategia()
    return modelos


def escribir_paleta_gd(ruta: Path) -> None:
    """La misma paleta para la UI de Godot, para no escribir colores sueltos."""
    lineas = [
        "class_name Paleta",
        "extends RefCounted",
        "# GENERADO por tools/voxel/generar_modelos.py a partir de la lista PALETA",
        "# (la misma de assets/paleta.png). No lo edites a mano.",
        "",
    ]
    for nombre, hexa in PALETA:
        lineas.append('const %s: Color = Color("%s")' % (nombre.upper(), hexa))
    ruta.write_text("\n".join(lineas) + "\n", encoding="utf-8")


def main() -> None:
    escribir_paleta_png(RAIZ / "assets" / "paleta.png")
    escribir_paleta_gd(RAIZ / "scripts" / "ui" / "paleta.gd")
    if "--solo-obj" in sys.argv:
        for ruta in sorted(DIR_VOX.glob("*.vox")):
            sx, sy, sz, v = leer_vox(ruta)
            escribir_obj(DIR_OBJ / (ruta.stem + ".obj"), sx, sy, sz, v)
            print("obj", ruta.stem)
        return
    for m in todos():
        m.guardar_vox(DIR_VOX / f"{m.nombre}.vox")
        # El .obj sale SIEMPRE del .vox, igual que si se hubiese editado a mano.
        sx, sy, sz, v = leer_vox(DIR_VOX / f"{m.nombre}.vox")
        assert v == m.v, f"{m.nombre}: el .vox no conserva los voxels"
        escribir_obj(DIR_OBJ / f"{m.nombre}.obj", sx, sy, sz, v)
        print(f"{m.nombre:28s} {len(m.v):5d} voxels")


if __name__ == "__main__":
    main()
