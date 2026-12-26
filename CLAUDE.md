# BLINDADO — Guía para Claude

Juego de tanques 2v2 (también 1v1 y contra bots) hecho con **Godot 4 + GDScript**, arte **voxel** (MagicaVoxel → .obj) con acabado "3D pixel art". Lo desarrolla una sola persona.

La partida: **Reparto → Taller → Despliegue → Guerra (45 s)** y luego **Forja → Guerra** hasta ganar 3 rondas (al mejor de 5). Las piezas siguen las probabilidades del Mus a 8 reyes, pero en el juego nunca aparecen cartas.

## Documentos de referencia (léelos antes de tocar esas áreas)
- `docs/reglamento.md`: las reglas completas. **Es la fuente de verdad del diseño.**
- `docs/arte.md`: la guía visual (paleta, cámara, shaders y modelos).

Si el código y el reglamento no coinciden, **no elijas tú cuál vale**: avísame y pregúntame.

## Reglas de oro
1. **Todos los números de diseño van en un único sitio:** `scripts/reglas/constantes.gd`. Eso incluye niveles, pesos, cantidades de la bolsa, daño, velocidades, escudos, tiempos y calor. Nunca escribas un número de balance directamente en otro script.
2. **La lógica no depende de los nodos.** Lo que hay en `scripts/reglas/` (bolsa, cálculo del tanque, acoples, aleaciones) son clases puras (`RefCounted`) que no usan escenas. Así se pueden testear y los bots las pueden reutilizar.
3. **El "camuflaje del Mus" es sagrado.** Nada puede cambiar el Nivel ni el Peso de una pieza: ni las aleaciones, ni el progreso, ni lo que se compre. Además, el progreso es solo estético.
4. **Nunca hay bloqueos totales.** Se puede ralentizar, pero nunca paralizar ni aturdir.
5. **Cada tanque tiene como máximo 2 aleaciones distintas activas.**
6. Antes de hacer online, todo tiene que funcionar **en local y contra bots**.

## Estructura del proyecto
```
scenes/       reparto/, taller/, despliegue/, guerra/, ui/
scripts/
  reglas/     constantes.gd, pieza.gd, bolsa.gd, calculo_tanque.gd, acoples.gd, aleaciones.gd
  combate/    tanque.gd, bala.gd, calor.gd, arena.gd
  bots/       bot_taller.gd, bot_combate.gd, perfiles (prudente, agresivo, apoyo)
  ui/
assets/
  voxel/      originales .vox (MagicaVoxel)
  modelos/    .obj exportados
  kenney/     relleno temporal para el prototipo (se sustituye después)
shaders/      pixelado, toon, contorno, paleta
tools/        voxel/ (genera .vox y .obj desde código), fuente/ (fuente pixel) y sonido/ (efectos .wav)
tests/        tests GUT (unitarios de reglas)
docs/
```

## Estilo de código
- Usa GDScript con tipos estáticos siempre (`var vida: int`, `func f() -> void`).
- Nombres de dominio en español e iguales a los del reglamento: `pieza`, `nivel`, `peso`, `blindaje`, `punteria`, `acople`, `tripode`, `doble_acople`, `aleacion`, `escotilla_cerrada`.
- Clases en `PascalCase`, variables y funciones en `snake_case`, constantes en `MAYUSCULAS`.
- Comunica las cosas con señales, no con referencias cruzadas entre escenas.
- Cuando un script pase de unas 300 líneas, propón dividirlo.

## Comandos
- Tests: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
- Formato: `gdformat <archivo>` / Lint: `gdlint <archivo>` (son de gdtoolkit: `pip install gdtoolkit`)
- Modelos voxel: `python tools/voxel/generar_modelos.py` (o `--solo-obj` tras retocar un `.vox` en MagicaVoxel)
- Fuente pixel: `python tools/fuente/generar_fuente.py`
- Sonidos (8 bits, .wav): `python tools/sonido/generar_sonidos.py`

## Cómo trabajamos
- Con tareas no triviales, primero haces un plan corto y yo lo apruebo. Después lo implementas.
- Trabajamos en pasos pequeños, y cada paso acaba con un commit en git.
- Si cambias algo en `scripts/reglas/`, añade o actualiza su test en `tests/`.
- Si tocas el balance, actualiza `constantes.gd` **y** dime qué línea del reglamento cambia.
- Agentes disponibles: `guardian-reglas` (comprueba que el código cumple el reglamento), `tester` (escribe y ejecuta tests GUT) y `director-arte` (revisa la coherencia visual).

## Hoja de ruta (en orden)
1. **Prototipo de guerra:** arena con cubos de Kenney, 2 tanques, movimiento relativo a la cámara, disparo y sobrecalentamiento.
2. **Reglas puras + tests:** bolsa de 40 piezas, reparto, Taller, cálculo de cualidades y acoples.
3. **Flujo completo de la partida** con UI provisional, y la revancha.
4. **Bots** (Taller + combate, con 3 perfiles). Que se pueda jugar solo.
5. **Arte:** shaders de pixel art, modelos voxel modulares y animación del reparto.
6. Aleaciones (las 5 de lanzamiento), multijugador local y modo 1v1.
7. Más adelante: online, temporadas y reto diario.
