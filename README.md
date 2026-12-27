# BLINDADO

**[▶ Juega gratis en itch.io](https://3valtyos.itch.io/blindado)** · [Juega aquí (GitHub Pages)](https://3valtyos.github.io/blindado/) · [Vídeo](https://youtu.be/dhcbTiiBGa4) · [YouTube](https://www.youtube.com/@3valtyos) · [TikTok](https://www.tiktok.com/@3valtyos)

![BLINDADO](docs/img/captura.png)

> 📄 **[PROMPT.md](PROMPT.md)**: el juego entero descrito en un solo documento (reglas, cifras, pantallas, arte, bots y código), para entenderlo o rehacerlo desde cero.

Juego de tanques voxel con acabado de pixel art, hecho con **Godot 4.3**.

- **Modo normal**: dos contra dos (tú y un aliado bot contra dos bots).
  Reparto → Taller → Despliegue → Guerra en tiempo real de 45 s, y entre
  rondas la Forja. Gana quien se lleve 3 rondas.
- **Modo Estrategia**: batallas por turnos en un tablero de 10 × 10 contra un
  bot, al mejor de 3.

Las reglas completas están en [`docs/reglamento.md`](docs/reglamento.md) y
[`docs/modo_estrategia.md`](docs/modo_estrategia.md).

## Controles

| | Teclado y ratón | Mando |
|---|---|---|
| Mover | WASD | Stick izquierdo |
| Apuntar | Ratón | Stick derecho |
| Disparar | Clic o ESPACIO | RT o A |
| Turbo (con doble acople) | SHIFT | LT |
| Girar la cámara | Q / E | LB / RB |
| Pausa | ESC | Start |
| Sonido sí / no | M | Select |
| Pantalla completa | F11 | — |

Fuera de la guerra, el stick izquierdo del mando mueve el puntero, A hace clic
y B hace clic derecho.

En **móvil** (horizontal) se toca como si fuera el ratón. En la guerra salen
dos joysticks bajo el dedo: a la izquierda mueve, a la derecha apunta y,
empujado a fondo, dispara. Una columna de botones a un lado hace de teclado
(II pausa, < > girar la cámara, T turbo, <- atrás...). Para probarlo en el
PC: arrancar con `-- --tactil`.

## Requisitos

- Windows 10 u 11 de 64 bits y una tarjeta gráfica con OpenGL 3.3.
- Android 6 o posterior, 64 bits (arm64), con OpenGL ES 3.0.
- Navegador con WebGL 2 (Chrome, Firefox, Edge o Safari recientes).

## Desde el código

- Abrir el proyecto con Godot 4.3 (estándar, no .NET).
- Tests: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
- Exportar para Windows (necesita las plantillas de exportación de 4.3):
  `godot --headless --export-release "Windows Desktop" build/windows/BLINDADO.exe`
  sale un único `.exe` con todo dentro. Para que el `.exe` lleve el icono del
  juego hay que indicar la ruta de `rcedit` en la configuración del editor
  (Exportar > Windows > rcedit).
- Exportar para la web: preset «Web» (sin hilos, así funciona en cualquier
  hosting, itch.io incluido, sin cabeceras especiales):
  `godot --headless --export-release "Web" build/web/index.html`. Para
  probarlo en local hay que servir la carpeta (`python -m http.server` dentro
  de `build/web`), no abrir el archivo. Para itch.io: comprimir el contenido
  de `build/web` en un .zip y subirlo como juego HTML.
- Exportar para Android: preset «Android» (APK arm64, sin Gradle). Necesita
  en la configuración del editor la ruta del SDK de Android (con build-tools
  y platform-tools), la del JDK y un keystore de depuración; para publicar
  en Google Play, un keystore de publicación propio.
- Herramientas para regenerar modelos, fuente y sonidos: ver `tools/`.

La guía de trabajo del proyecto está en [`CLAUDE.md`](CLAUDE.md) y la guía
visual en [`docs/arte.md`](docs/arte.md).

## Créditos

Diseño, programación, arte y sonido: Carlos. Modelos voxel, fuente pixel y
efectos de sonido generados para este juego (`tools/`). Hecho con Godot Engine
(licencia MIT); su aviso de licencia y los de sus componentes se ven en el
juego, en el menú → CRÉDITOS.
