"""Genera los efectos de sonido de BLINDADO (estilo 8 bits) como .wav.

Uso (desde la raíz del proyecto):
    python tools/sonido/generar_sonidos.py

Solo usa la biblioteca estándar de Python. Cada sonido es una función que
devuelve una lista de muestras entre -1 y 1; se guardan en assets/sonidos/
a 22050 Hz, mono, 16 bits. La semilla es fija: siempre salen iguales.
"""

from __future__ import annotations

import math
import random
import struct
import wave
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DIR = RAIZ / "assets" / "sonidos"
F = 22050
rng = random.Random(31)


# --- piezas básicas -----------------------------------------------------------

def n(segundos: float) -> int:
    return int(F * segundos)


def ruido(segundos: float) -> list[float]:
    return [rng.uniform(-1.0, 1.0) for _ in range(n(segundos))]


def paso_bajo(muestras: list[float], corte: float | list[float]) -> list[float]:
    """Filtro de un polo; el corte (Hz) puede cambiar en el tiempo."""
    salida, y = [], 0.0
    for i, x in enumerate(muestras):
        c = corte[i] if isinstance(corte, list) else corte
        a = 1.0 - math.exp(-2.0 * math.pi * c / F)
        y += a * (x - y)
        salida.append(y)
    return salida


def paso_alto(muestras: list[float], corte: float) -> list[float]:
    bajo = paso_bajo(muestras, corte)
    return [x - b for x, b in zip(muestras, bajo)]


def onda(frecuencia, segundos: float, forma: str = "seno") -> list[float]:
    """frecuencia: número o función f(t) en Hz."""
    salida, fase = [], 0.0
    for i in range(n(segundos)):
        t = i / F
        f = frecuencia(t) if callable(frecuencia) else frecuencia
        fase += f / F
        p = fase % 1.0
        if forma == "seno":
            salida.append(math.sin(2 * math.pi * fase))
        elif forma == "cuadrada":
            salida.append(1.0 if p < 0.5 else -1.0)
        elif forma == "pulso":
            salida.append(1.0 if p < 0.25 else -1.0)
        elif forma == "triangulo":
            salida.append(4 * abs(p - 0.5) - 1)
        else:  # diente de sierra
            salida.append(2 * p - 1)
    return salida


def envolvente(muestras: list[float], ataque: float, caida: float, curva: float = 2.0) -> list[float]:
    total = len(muestras)
    a = max(1, n(ataque))
    salida = []
    for i, x in enumerate(muestras):
        if i < a:
            g = i / a
        else:
            resto = (i - a) / max(1, total - a)
            g = max(0.0, 1.0 - resto) ** curva
        _ = caida
        salida.append(x * g)
    return salida


def mezclar(*pistas: tuple[list[float], float, float]) -> list[float]:
    """pistas: (muestras, volumen, retraso en segundos)."""
    largo = max(len(m) + n(r) for m, _, r in pistas)
    salida = [0.0] * largo
    for muestras, volumen, retraso in pistas:
        d = n(retraso)
        for i, x in enumerate(muestras):
            salida[d + i] += x * volumen
    return salida


def cuantizar(muestras: list[float], niveles: int = 16) -> list[float]:
    """Pocos niveles de amplitud: el toque "8 bits"."""
    return [round(x * niveles) / niveles for x in muestras]


def nota(semitonos: int) -> float:
    return 440.0 * 2 ** ((semitonos - 9) / 12) * 2  # 0 = Do5


def guardar(nombre: str, muestras: list[float], volumen: float = 0.8) -> None:
    pico = max(1e-6, max(abs(x) for x in muestras))
    datos = b"".join(
        struct.pack("<h", int(max(-1.0, min(1.0, x / pico * volumen)) * 32767)) for x in muestras
    )
    DIR.mkdir(parents=True, exist_ok=True)
    with wave.open(str(DIR / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(F)
        w.writeframes(datos)
    print(f"{nombre:18s} {len(muestras) / F:5.2f} s")


# --- los sonidos -----------------------------------------------------------------

def disparo() -> list[float]:
    golpe = envolvente(onda(lambda t: 140 * math.exp(-t * 18) + 45, 0.28), 0.002, 0.28, 2.5)
    chasquido = envolvente(paso_bajo(ruido(0.22), 3200), 0.001, 0.22, 3.0)
    return cuantizar(mezclar((golpe, 1.0, 0), (chasquido, 0.7, 0)))


def impacto() -> list[float]:
    metal = mezclar(
        (envolvente(onda(620, 0.18, "cuadrada"), 0.001, 0.18, 3), 0.25, 0),
        (envolvente(onda(910, 0.14, "cuadrada"), 0.001, 0.14, 3), 0.18, 0),
        (envolvente(paso_alto(ruido(0.12), 900), 0.001, 0.12, 2), 0.8, 0),
    )
    return cuantizar(metal)


def impacto_escudo() -> list[float]:
    zap = onda(lambda t: 1300 - 3600 * t, 0.22, "triangulo")
    trem = [x * (0.6 + 0.4 * math.sin(2 * math.pi * 40 * i / F)) for i, x in enumerate(zap)]
    return cuantizar(envolvente(trem, 0.003, 0.22, 1.5))


def explosion() -> list[float]:
    largo = 1.3
    cortes = [2400 * math.exp(-i / F * 3.5) + 120 for i in range(n(largo))]
    estruendo = envolvente(paso_bajo(ruido(largo), cortes), 0.004, largo, 1.6)
    grave = envolvente(onda(lambda t: 70 * math.exp(-t * 2) + 30, largo), 0.004, largo, 2.0)
    return cuantizar(mezclar((estruendo, 1.0, 0), (grave, 0.8, 0)), 24)


def rotura() -> list[float]:
    pistas = []
    for k in range(7):
        trozo = envolvente(paso_bajo(ruido(0.09), 1800 - k * 150), 0.001, 0.09, 2)
        pistas.append((trozo, 0.9 - k * 0.1, k * 0.045 + rng.uniform(0, 0.02)))
    return cuantizar(mezclar(*pistas))


def sobrecalentado() -> list[float]:
    vapor = envolvente(paso_alto(ruido(0.9), 2500), 0.05, 0.9, 1.2)
    alarma = mezclar(
        (envolvente(onda(880, 0.09, "cuadrada"), 0.002, 0.09, 1), 0.25, 0.0),
        (envolvente(onda(660, 0.09, "cuadrada"), 0.002, 0.09, 1), 0.25, 0.12),
    )
    return cuantizar(mezclar((vapor, 0.7, 0), (alarma, 1.0, 0)))


def turbo() -> list[float]:
    subida = envolvente(onda(lambda t: 200 + 900 * t, 0.4, "diente"), 0.01, 0.4, 1.2)
    soplo = envolvente(paso_alto(ruido(0.4), 1200), 0.05, 0.4, 1.0)
    return cuantizar(mezclar((paso_bajo(subida, 2500), 0.5, 0), (soplo, 0.6, 0)))


def caja_golpe() -> list[float]:
    golpe = envolvente(onda(lambda t: 90 * math.exp(-t * 6) + 40, 0.45), 0.002, 0.45, 2.2)
    madera = envolvente(paso_bajo(ruido(0.2), 900), 0.001, 0.2, 2.5)
    return cuantizar(mezclar((golpe, 1.0, 0), (madera, 0.8, 0)))


def caja_crujido() -> list[float]:
    pistas = []
    for k in range(5):
        chirrido = envolvente(onda(320 + k * 30 + rng.uniform(-20, 20), 0.05, "diente"), 0.002, 0.05, 1)
        pistas.append((paso_bajo(chirrido, 1400), 0.6, k * 0.04))
    pistas.append((envolvente(paso_bajo(ruido(0.25), 700), 0.01, 0.25, 1.5), 0.5, 0))
    return cuantizar(mezclar(*pistas))


def caja_abre() -> list[float]:
    pop = envolvente(onda(lambda t: 200 + 1400 * t, 0.12, "cuadrada"), 0.001, 0.12, 2)
    brillo = mezclar(
        *[
            (envolvente(onda(nota(s), 0.18, "pulso"), 0.002, 0.18, 2), 0.3, 0.06 + i * 0.05)
            for i, s in enumerate((12, 16, 19, 24))
        ]
    )
    return cuantizar(mezclar((pop, 0.6, 0), (brillo, 1.0, 0)))


def pieza_sale() -> list[float]:
    return cuantizar(envolvente(onda(lambda t: 300 + 2200 * t, 0.12, "pulso"), 0.002, 0.12, 1.5))


def carta() -> list[float]:
    return cuantizar(envolvente(paso_alto(paso_bajo(ruido(0.14), 5000), 1500), 0.03, 0.14, 1.5))


def tension() -> list[float]:
    pistas = []
    t, k = 0.0, 0
    while t < 1.5:
        golpe = envolvente(paso_bajo(ruido(0.05), 900), 0.001, 0.05, 2)
        pistas.append((golpe, 0.3 + 0.5 * t / 1.5, t))
        t += 0.13 - 0.08 * (t / 1.5)
        k += 1
    return cuantizar(mezclar(*pistas))


def revelar() -> list[float]:
    return cuantizar(
        mezclar(
            (envolvente(onda(nota(7), 0.3, "pulso"), 0.002, 0.3, 2), 0.5, 0),
            (envolvente(onda(nota(12), 0.4, "pulso"), 0.002, 0.4, 2), 0.5, 0.07),
        )
    )


def revelar_maestra() -> list[float]:
    pistas = [
        (envolvente(onda(nota(s), 0.35, "cuadrada"), 0.002, 0.35, 2), 0.35, i * 0.07)
        for i, s in enumerate((0, 4, 7, 12, 16, 19, 24))
    ]
    return cuantizar(mezclar(*pistas))


def acople() -> list[float]:
    subida = envolvente(onda(lambda t: nota(0) * (1 + 2 * t), 0.35, "cuadrada"), 0.005, 0.35, 1.2)
    return cuantizar(mezclar((subida, 0.5, 0), (envolvente(onda(nota(24), 0.25, "pulso"), 0.002, 0.25, 2), 0.4, 0.3)))


def boton() -> list[float]:
    return cuantizar(envolvente(onda(nota(12), 0.05, "pulso"), 0.001, 0.05, 1.5))


def cuenta() -> list[float]:
    return cuantizar(envolvente(onda(nota(9), 0.08, "cuadrada"), 0.001, 0.08, 1.2))


def descarte() -> list[float]:
    return cuantizar(envolvente(onda(lambda t: 700 - 1800 * t, 0.18, "pulso"), 0.002, 0.18, 1.5))


def escotilla() -> list[float]:
    golpe = envolvente(onda(lambda t: 160 * math.exp(-t * 10) + 60, 0.3, "cuadrada"), 0.001, 0.3, 2.5)
    clic = envolvente(paso_alto(ruido(0.05), 2000), 0.001, 0.05, 2)
    return cuantizar(mezclar((paso_bajo(golpe, 1200), 0.8, 0), (clic, 0.5, 0.0), (clic, 0.4, 0.08)))


def victoria() -> list[float]:
    melodia = [(0, 0.12), (4, 0.12), (7, 0.12), (12, 0.3), (7, 0.12), (12, 0.6)]
    pistas, t = [], 0.0
    for s, d in melodia:
        pistas.append((envolvente(onda(nota(s), d + 0.1, "cuadrada"), 0.003, d, 1.3), 0.4, t))
        pistas.append((envolvente(onda(nota(s - 12), d + 0.1, "triangulo"), 0.003, d, 1.3), 0.5, t))
        t += d
    return cuantizar(mezclar(*pistas))


def derrota() -> list[float]:
    melodia = [(7, 0.2), (6, 0.2), (5, 0.2), (4, 0.7)]
    pistas, t = [], 0.0
    for s, d in melodia:
        pistas.append((envolvente(onda(nota(s - 12), d + 0.1, "cuadrada"), 0.003, d, 1.2), 0.4, t))
        t += d
    return cuantizar(mezclar(*pistas))


def a_la_guerra() -> list[float]:
    pistas = [
        (envolvente(onda(nota(s - 12), 0.16, "cuadrada"), 0.002, 0.16, 1.2), 0.4, i * 0.14)
        for i, s in enumerate((0, 0, 0, 7))
    ]
    pistas.append((envolvente(onda(nota(-5), 0.5, "triangulo"), 0.002, 0.5, 1.5), 0.6, 0.56))
    return cuantizar(mezclar(*pistas))


def main() -> None:
    for funcion in (
        disparo, impacto, impacto_escudo, explosion, rotura, sobrecalentado, turbo,
        caja_golpe, caja_crujido, caja_abre, pieza_sale, carta, tension, revelar,
        revelar_maestra, acople, boton, cuenta, descarte, escotilla, victoria, derrota,
        a_la_guerra,
    ):
        guardar(funcion.__name__, funcion())


if __name__ == "__main__":
    main()
