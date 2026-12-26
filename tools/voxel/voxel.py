"""Herramientas voxel de BLINDADO: paleta, modelos, .vox (MagicaVoxel) y .obj.

Convenciones (docs/arte.md):
- 1 voxel = 1/8 de unidad de Godot.
- Ejes del modelo: x a la derecha, y hacia arriba, z hacia atrás (en Godot,
  -Z es "adelante", así que el cañón de un tanque apunta a -z).
- El pivote es SIEMPRE el centro de la base de la caja SIZE del modelo (no
  de los voxels ocupados). Así un módulo puede llevar el pivote donde haga
  falta dejando huecos vacíos en su caja (por ejemplo, el cañón).
- El .obj no lleva colores: cada cara apunta con su UV a una celda de
  assets/paleta.png (32×1), igual que hace MagicaVoxel al exportar.
"""

from __future__ import annotations

import math
import struct
from pathlib import Path

# Paleta única del juego (máximo 32 colores). Si añades uno, añádelo también
# a la tabla de docs/arte.md.
PALETA: list[tuple[str, str]] = [
    ("contorno", "15131b"),
    ("oliva_sombra", "3d4a24"),
    ("oliva_medio", "5f7233"),
    ("oliva_luz", "8fa04c"),
    ("arena_sombra", "8a6e42"),
    ("arena_medio", "b8975c"),
    ("arena_luz", "e0c68e"),
    ("acero_sombra", "474b55"),
    ("acero_medio", "767c88"),
    ("acero_luz", "aeb4be"),
    ("azul_sombra", "1f4488"),
    ("azul_medio", "3a78d4"),
    ("azul_luz", "7fb6f4"),
    ("rojo_sombra", "84202a"),
    ("rojo_medio", "d2463a"),
    ("rojo_luz", "f48a6c"),
    ("oro_sombra", "a8701a"),
    ("oro_medio", "eeb030"),
    ("oro_luz", "ffe27c"),
    ("brasa", "f07a22"),
    ("suelo_oscuro", "2c2833"),
    ("suelo_claro", "3a3542"),
    ("madera_sombra", "5a3c24"),
    ("madera_luz", "8c6238"),
    ("blanco", "f2eee2"),
    ("hielo", "9fe2ff"),
    ("voltio", "f6ec3c"),
    ("plomo", "34343e"),
    ("espejo", "dce4ee"),
    ("excavadora", "7c5430"),
    ("soldadura", "2cc6b2"),
    ("radar", "52e05a"),
]
assert len(PALETA) <= 32
C: dict[str, int] = {nombre: i for i, (nombre, _) in enumerate(PALETA)}
ESCALA = 1.0 / 8.0


def color_rgb(indice: int) -> tuple[int, int, int]:
    h = PALETA[indice][1]
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


class Modelo:
    """Rejilla de voxels con tamaño fijo (la caja SIZE que define el pivote)."""

    def __init__(self, nombre: str, sx: int, sy: int, sz: int) -> None:
        self.nombre = nombre
        self.sx, self.sy, self.sz = sx, sy, sz
        self.v: dict[tuple[int, int, int], int] = {}

    # --- primitivas -------------------------------------------------------
    def poner(self, x: int, y: int, z: int, color: str | int) -> None:
        if 0 <= x < self.sx and 0 <= y < self.sy and 0 <= z < self.sz:
            self.v[(x, y, z)] = C[color] if isinstance(color, str) else color

    def quitar(self, x: int, y: int, z: int) -> None:
        self.v.pop((x, y, z), None)

    def caja(self, x0, y0, z0, x1, y1, z1, color) -> None:
        """Caja con extremos incluidos."""
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.poner(x, y, z, color)

    def vaciar(self, x0, y0, z0, x1, y1, z1) -> None:
        for x in range(min(x0, x1), max(x0, x1) + 1):
            for y in range(min(y0, y1), max(y0, y1) + 1):
                for z in range(min(z0, z1), max(z0, z1) + 1):
                    self.quitar(x, y, z)

    def cilindro_y(self, cx: float, cz: float, r: float, y0: int, y1: int, color) -> None:
        for x in range(self.sx):
            for z in range(self.sz):
                if (x + 0.5 - cx) ** 2 + (z + 0.5 - cz) ** 2 <= r * r:
                    for y in range(y0, y1 + 1):
                        self.poner(x, y, z, color)

    def cilindro_z(self, cx: float, cy: float, r: float, z0: int, z1: int, color) -> None:
        for x in range(self.sx):
            for y in range(self.sy):
                if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 <= r * r:
                    for z in range(min(z0, z1), max(z0, z1) + 1):
                        self.poner(x, y, z, color)

    def esfera(self, cx: float, cy: float, cz: float, r: float, color) -> None:
        for x in range(self.sx):
            for y in range(self.sy):
                for z in range(self.sz):
                    if (x + 0.5 - cx) ** 2 + (y + 0.5 - cy) ** 2 + (z + 0.5 - cz) ** 2 <= r * r:
                        self.poner(x, y, z, color)

    def pintar_si(self, condicion, color) -> None:
        """Repinta los voxels existentes que cumplen condicion(x, y, z)."""
        for (x, y, z) in list(self.v):
            if condicion(x, y, z):
                self.v[(x, y, z)] = C[color] if isinstance(color, str) else color

    def sombrear(self, ramp: tuple[str, str, str], eje_luz: str = "y") -> None:
        """Aplica una rampa (sombra, medio, luz) a los voxels de la rampa media:
        la cara superior más clara y la base más oscura, para que el modelo
        se lea aunque la luz sea plana."""
        sombra, medio, luz = (C[c] for c in ramp)
        ocupados = set(self.v)
        for (x, y, z), c in list(self.v.items()):
            if c != medio:
                continue
            if (x, y + 1, z) not in ocupados:
                self.v[(x, y, z)] = luz
            elif (x, y - 1, z) not in ocupados and y > 0:
                self.v[(x, y, z)] = sombra

    # --- exportación ------------------------------------------------------
    def guardar_vox(self, ruta: Path) -> None:
        escribir_vox(ruta, self.sx, self.sy, self.sz, self.v)

    def guardar_obj(self, ruta: Path) -> None:
        escribir_obj(ruta, self.sx, self.sy, self.sz, self.v)


# --- formato .vox (MagicaVoxel, versión 150) --------------------------------
# MagicaVoxel usa Z hacia arriba: guardamos (x, z, y) para que el modelo
# salga de pie al abrirlo. El índice de color de MagicaVoxel es 1-based.

def _chunk(ident: bytes, contenido: bytes, hijos: bytes = b"") -> bytes:
    return ident + struct.pack("<ii", len(contenido), len(hijos)) + contenido + hijos


def escribir_vox(ruta: Path, sx: int, sy: int, sz: int, voxels: dict) -> None:
    size = _chunk(b"SIZE", struct.pack("<iii", sx, sz, sy))
    datos = struct.pack("<i", len(voxels))
    for (x, y, z), c in sorted(voxels.items()):
        # Invertimos z para que, en MagicaVoxel, el frente del modelo quede
        # mirando a la cámara por defecto.
        datos += struct.pack("<BBBB", x, sz - 1 - z, y, c + 1)
    xyzi = _chunk(b"XYZI", datos)
    rgba = b""
    for i in range(256):
        if i < len(PALETA):
            r, g, b = color_rgb(i)
            rgba += struct.pack("<BBBB", r, g, b, 255)
        else:
            rgba += struct.pack("<BBBB", 0, 0, 0, 255)
    paleta = _chunk(b"RGBA", rgba)
    main = _chunk(b"MAIN", b"", size + xyzi + paleta)
    ruta.parent.mkdir(parents=True, exist_ok=True)
    ruta.write_bytes(b"VOX " + struct.pack("<i", 150) + main)


def leer_vox(ruta: Path) -> tuple[int, int, int, dict]:
    """Lee un .vox (un solo modelo). Los colores se buscan en la paleta del
    juego por cercanía, por si se ha editado en MagicaVoxel con otra paleta."""
    datos = ruta.read_bytes()
    assert datos[:4] == b"VOX ", f"{ruta} no es un .vox"
    pos = 8
    sx = sy = sz = 0
    crudos: list[tuple[int, int, int, int]] = []
    paleta_vox: list[tuple[int, int, int]] = []
    while pos < len(datos):
        ident = datos[pos:pos + 4]
        n, m = struct.unpack("<ii", datos[pos + 4:pos + 12])
        cuerpo = datos[pos + 12:pos + 12 + n]
        if ident == b"MAIN":
            pos += 12
            continue
        if ident == b"SIZE":
            sx, sz, sy = struct.unpack("<iii", cuerpo[:12])
        elif ident == b"XYZI":
            (k,) = struct.unpack("<i", cuerpo[:4])
            for i in range(k):
                x, zv, y, c = struct.unpack("<BBBB", cuerpo[4 + 4 * i:8 + 4 * i])
                crudos.append((x, y, zv, c))
        elif ident == b"RGBA":
            for i in range(256):
                r, g, b, _a = struct.unpack("<BBBB", cuerpo[4 * i:4 * i + 4])
                paleta_vox.append((r, g, b))
        pos += 12 + n + m
    voxels: dict = {}
    for x, y, zv, c in crudos:
        z = sz - 1 - zv
        if paleta_vox:
            voxels[(x, y, z)] = color_mas_cercano(paleta_vox[c - 1])
        else:
            voxels[(x, y, z)] = c - 1
    return sx, sy, sz, voxels


def color_mas_cercano(rgb: tuple[int, int, int]) -> int:
    mejor, distancia = 0, 1 << 30
    for i in range(len(PALETA)):
        r, g, b = color_rgb(i)
        d = (r - rgb[0]) ** 2 + (g - rgb[1]) ** 2 + (b - rgb[2]) ** 2
        if d < distancia:
            mejor, distancia = i, d
    return mejor


# --- formato .obj ------------------------------------------------------------
# Caras visibles solo (las que tocan aire), unidas en rectángulos del mismo
# color por cada capa (mallado voraz) para que haya pocos triángulos.

_CARAS = [
    # (normal, eje fijo, ejes que recorren la cara)
    ((1, 0, 0), 0, 1, 2),
    ((-1, 0, 0), 0, 1, 2),
    ((0, 1, 0), 1, 0, 2),
    ((0, -1, 0), 1, 0, 2),
    ((0, 0, 1), 2, 0, 1),
    ((0, 0, -1), 2, 0, 1),
]


def escribir_obj(ruta: Path, sx: int, sy: int, sz: int, voxels: dict) -> None:
    dims = (sx, sy, sz)
    pivote = (sx / 2.0, 0.0, sz / 2.0)
    vs: list[str] = []
    vts: list[str] = []
    vns: list[str] = []
    fs: list[str] = []
    uv_de_color: dict[int, int] = {}
    n_paleta = 32
    # para el contorno: cada cara como rectángulo (normal, eje, plano, mínimos, máximos)
    rectangulos: list[tuple] = []
    puntos: list[list[float]] = []

    for ni, (normal, eje, ua, ub) in enumerate(_CARAS):
        vns.append("vn %d %d %d" % normal)
        signo = normal[eje]
        for capa in range(dims[eje]):
            # máscara 2D de caras visibles en esta capa
            mascara: dict[tuple[int, int], int] = {}
            for a in range(dims[ua]):
                for b in range(dims[ub]):
                    p = [0, 0, 0]
                    p[eje], p[ua], p[ub] = capa, a, b
                    c = voxels.get(tuple(p))
                    if c is None:
                        continue
                    q = list(p)
                    q[eje] += signo
                    if tuple(q) in voxels:
                        continue
                    mascara[(a, b)] = c
            # mallado voraz
            usados: set[tuple[int, int]] = set()
            for a in range(dims[ua]):
                for b in range(dims[ub]):
                    if (a, b) in usados or (a, b) not in mascara:
                        continue
                    c = mascara[(a, b)]
                    ancho = 1
                    while (a, b + ancho) in mascara and mascara[(a, b + ancho)] == c and (a, b + ancho) not in usados:
                        ancho += 1
                    alto = 1
                    while True:
                        fila_ok = all(
                            (a + alto, b + k) in mascara
                            and mascara[(a + alto, b + k)] == c
                            and (a + alto, b + k) not in usados
                            for k in range(ancho)
                        )
                        if not fila_ok:
                            break
                        alto += 1
                    for da in range(alto):
                        for db in range(ancho):
                            usados.add((a + da, b + db))
                    plano = capa + (1 if signo > 0 else 0)
                    esquinas = []
                    for (da, db) in ((0, 0), (alto, 0), (alto, ancho), (0, ancho)):
                        p = [0.0, 0.0, 0.0]
                        p[eje] = plano
                        p[ua] = a + da
                        p[ub] = b + db
                        esquinas.append(p)
                    # orden antihorario visto desde fuera
                    eje_n = [0, 0, 0]
                    eje_n[eje] = signo
                    e1 = [esquinas[1][i] - esquinas[0][i] for i in range(3)]
                    e2 = [esquinas[2][i] - esquinas[0][i] for i in range(3)]
                    cruz = (
                        e1[1] * e2[2] - e1[2] * e2[1],
                        e1[2] * e2[0] - e1[0] * e2[2],
                        e1[0] * e2[1] - e1[1] * e2[0],
                    )
                    if sum(cruz[i] * eje_n[i] for i in range(3)) < 0:
                        esquinas.reverse()
                    base = len(vs) + len(puntos) + 1
                    puntos.extend(esquinas)
                    rectangulos.append(
                        (
                            normal,
                            eje,
                            plano,
                            [min(e[i] for e in esquinas) for i in range(3)],
                            [max(e[i] for e in esquinas) for i in range(3)],
                        )
                    )
                    if c not in uv_de_color:
                        vts.append("vt %.5f 0.5" % ((c + 0.5) / n_paleta))
                        uv_de_color[c] = len(vts)
                    t = uv_de_color[c]
                    n = ni + 1
                    fs.append(
                        "f %d/%d/%d %d/%d/%d %d/%d/%d"
                        % (base, t, n, base + 1, t, n, base + 2, t, n)
                    )
                    fs.append(
                        "f %d/%d/%d %d/%d/%d %d/%d/%d"
                        % (base, t, n, base + 2, t, n, base + 3, t, n)
                    )

    vs.extend(_vertices_con_empuje(puntos, rectangulos, pivote))

    ruta.parent.mkdir(parents=True, exist_ok=True)
    cabecera = [
        "# BLINDADO - generado por tools/voxel (1 voxel = 1/8 de unidad)",
        "# Colores: UV en assets/paleta.png (32x1). Pivote: centro de la base.",
        "# Color de vértice: hacia dónde se hincha el contorno (suma de las",
        "# normales de las caras que tocan el vértice), guardado como n*0.5+0.5.",
        "o " + ruta.stem,
    ]
    ruta.write_text("\n".join(cabecera + vs + vts + vns + fs) + "\n", encoding="utf-8")


def _vertices_con_empuje(puntos: list, rectangulos: list, pivote: tuple) -> list[str]:
    """Líneas "v x y z r g b". Con caras planas, hinchar cada cara por su propia
    normal deja huecos en las aristas y el contorno casi no se ve; sumando las
    normales distintas de todas las caras que tocan el vértice (también las que
    solo lo tocan con un borde, por el mallado voraz) la copia hinchada queda
    cerrada y el contorno se ve igual de grueso por todos los lados."""
    lineas = []
    for p in puntos:
        normales = set()
        for normal, eje, plano, minimo, maximo in rectangulos:
            if abs(p[eje] - plano) > 1e-6:
                continue
            if all(minimo[i] - 1e-6 <= p[i] <= maximo[i] + 1e-6 for i in range(3) if i != eje):
                normales.add(normal)
        empuje = [sum(n[i] for n in normales) for i in range(3)]
        empuje = [max(-1, min(1, e)) for e in empuje]
        lineas.append(
            "v %.4f %.4f %.4f %.3f %.3f %.3f"
            % (
                (p[0] - pivote[0]) * ESCALA,
                (p[1] - pivote[1]) * ESCALA,
                (p[2] - pivote[2]) * ESCALA,
                empuje[0] * 0.5 + 0.5,
                empuje[1] * 0.5 + 0.5,
                empuje[2] * 0.5 + 0.5,
            )
        )
    return lineas


def escribir_paleta_png(ruta: Path) -> None:
    from PIL import Image

    img = Image.new("RGB", (32, 1), color_rgb(0))
    for i in range(len(PALETA)):
        img.putpixel((i, 0), color_rgb(i))
    ruta.parent.mkdir(parents=True, exist_ok=True)
    img.save(ruta)


def anillo(r_ext: float, r_int: float, x: float, y: float) -> bool:
    d = math.hypot(x, y)
    return r_int <= d <= r_ext
