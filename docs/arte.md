# BLINDADO — Guía de arte

## Estilo
- Modelos **voxel** hechos en MagicaVoxel y exportados a `.obj`.
- Se dibujan con aspecto **"3D pixel art"**: render interno a baja resolución, luz por escalones, contorno y paleta limitada.
- **Sin texturas**: los voxels van pintados con colores lisos de la paleta.

## Paleta (fuente única: `assets/paleta.png`, 32 colores como máximo)
| Uso | Colores |
|---|---|
| Militar base | verde oliva, arena, gris acero (cada uno con 3 tonos: sombra, medio y luz) |
| Equipo | azul y rojo, **solo en la torreta** y en las insignias |
| Pieza Maestra | brillo dorado |
| Aleaciones | Hielo azul claro · Voltio amarillo · Plomo gris oscuro · Espejo plateado · Excavadora marrón · Soldadura turquesa · Radar verde radar |
| Contorno | 1 color oscuro casi negro |
| Fuego y reactor | brasa naranja |
| Arena de guerra | suelo oscuro y suelo claro (el ajedrezado) |
| Cajas y vallas | madera (sombra y luz) |
| Textos y destellos | blanco hueso |

Antes de usar un color nuevo hay que añadirlo a la paleta y a esta tabla.
La paleta se define en `tools/voxel/voxel.py` (lista `PALETA`, en este orden) y de ahí sale `assets/paleta.png`.

## Generador de modelos
- `python tools/voxel/generar_modelos.py` crea cada modelo desde código: escribe el `.vox` en `assets/voxel/` y, a partir de él, el `.obj` en `assets/modelos/`.
- Si retocas un `.vox` en MagicaVoxel, **no** vuelvas a lanzar el generador completo (lo sobrescribiría): usa `python tools/voxel/generar_modelos.py --solo-obj`, que solo convierte los `.vox` a `.obj`.
- El pivote es siempre el centro de la base de la caja del modelo (SIZE en MagicaVoxel), no de los voxels ocupados.
- Los `.obj` no llevan color: cada cara apunta con su UV a una celda de `assets/paleta.png`, y el material común `shaders/voxel.tres` la lee.

## Escala de los voxels
- **1 voxel = 1/8 de unidad de Godot.** Un tanque básico mide unos 16×12 voxels de planta.
- Pivote de cada módulo: en el centro de la base. La torreta gira sobre su propio pivote.

## Tanque modular
| Módulo | Qué lo cambia | Cómo |
|---|---|---|
| Casco | Blindaje | 3 tamaños (S/M/L) |
| Cañón | Daño (según el Peso) | 3 grosores |
| Orugas | Velocidad | ancha/lenta o fina/rápida |
| Torreta | Equipo | color de equipo + insignia |

Archivos: `assets/voxel/<modulo>_<variante>.vox` → `assets/modelos/<modulo>_<variante>.obj`
(por ejemplo `casco_L.vox`, `canon_grueso.obj`).
Los tanques del Modo Estrategia llevan delante el prefijo `estr_`
(`estr_<modulo>_<tipo>_<variante>`, por ejemplo `estr_casco_mortero_oliva.obj`),
para que no se mezclen con los módulos del modo normal. Salen de
`tools/voxel/modelos_estrategia.py`.

## Cámara
- Ortográfica, inclinada 35° y girada 45°.
- Gira en pasos de 90° con Q/E o con los gatillos superiores.
- La cámara siempre se mueve en pasos de píxel entero, para evitar el temblor.
- Los controles de movimiento van relativos a la cámara.
- Los muros que tapen un tanque se vuelven semitransparentes.
- **Única excepción: los planos de cine del mando del Modo Estrategia**
  (`scripts/estrategia/planos_accion.gd`). Dentro de cada cono de acción se ve
  el tanque real con cámara en perspectiva (travelling lateral para mover,
  contrapicado de 3/4 para disparar, cenital para terminar), fondo y luz de
  recorte del color de la acción. Se pintan a 96×80 para que casen con el
  pixel art, pasan por el mismo filtro de paleta y solo se pintan con el
  menú abierto.

## Pipeline de render (Godot 4)
1. Resolución interna de **480×270**, con stretch mode `viewport` y filtro `nearest`.
2. Shader **toon**: 2 o 3 escalones de luz.
3. **Contorno** de 2 px (en píxeles de la imagen interna, igual con cualquier zoom) en tanques y objetos. Los tanques lo llevan del color de su tripulación (azul la tuya, rojo la rival); los objetos, oscuro. Cada vértice del .obj guarda en su color hacia dónde hincharse (tools/voxel).
4. Shader final de **paleta**: fuerza toda la imagen a `assets/paleta.png`.

## Efectos y legibilidad
- Si un tanque está sobrecalentado echa humo gris, y se tiene que ver desde cualquier punto de la arena.
- Cada aleación se reconoce por su color de brillo, y nunca hay dos aleaciones con colores parecidos.
- Al morir, el tanque se deshace en cubitos con los colores de su paleta.
- Las piezas rivales se ven tapadas y sin brillo.

## Checklist para cada asset nuevo
- [ ] Solo usa colores de la paleta
- [ ] Respeta la escala (1 voxel = 1/8 de unidad) y tiene el pivote correcto
- [ ] Se lee bien a 480×270 desde las 4 vistas de cámara
- [ ] El color de equipo está solo donde toca
