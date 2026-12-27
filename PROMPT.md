# PROMPT — «BLINDADO»: el juego completo

> Este documento describe el juego entero: idea, reglas, cifras, pantallas, arte, sonido, bots y estructura del código. Con él, una persona o una IA puede entenderlo, seguir mejorándolo o construirlo desde cero **sin ningún otro archivo**. Corresponde a la versión 1.0.0 de este repositorio (diciembre de 2026). Las fuentes de verdad dentro del repositorio son `docs/reglamento.md`, `docs/modo_estrategia.md`, `docs/arte.md` y `scripts/reglas/constantes.gd`; si este documento y esos archivos no coinciden, mandan ellos.

Eres el desarrollador principal de un videojuego de tanques en **Godot 4.3 + GDScript**, en español de España. Lee el documento entero antes de escribir código. Si algo no está claro, elige la opción más sencilla que respete el espíritu del juego, anótala como «decisión de diseño» y sigue. Todo número de diseño (vida, daño, tiempos, velocidades, probabilidades) va en **un único archivo** (`constantes.gd`); nunca se escribe un número de balance suelto en otro script.

### Glosario rápido
- **Pieza:** lo que te toca en el reparto. Tiene **Nivel** (1–8) y **Peso** (toneladas).
- **Bolsa:** las 40 piezas de las que se reparte. Siguen las cantidades de la baraja del Mus a 8 reyes.
- **Taller:** la fase en la que cambias piezas que no te gustan por otras de la bolsa.
- **Escotilla cerrada:** el botón para decir «ya he terminado en el Taller».
- **Blindaje / Puntería / Peso:** las tres cualidades del tanque. Salen solo de las piezas.
- **Acople, Trípode, Doble acople:** tener 2, 3 o 2+2 piezas del mismo Nivel. Dan ventajas en combate.
- **Maestra:** pieza de Nivel 1 (Remache) o 8 (Reactor), las mejores del Mus. Brillan en dorado.
- **Aleación:** efecto extra de una pieza (Hielo, Pólvora…). Solo actúa en la guerra y **nunca cambia Nivel ni Peso**.
- **Forja:** entre rondas, la tripulación que ha perdido añade una aleación a una pieza.
- **Tripulación:** equipo de 2 tanques (azul = la tuya, rojo = la rival).
- **Modo Estrategia:** el segundo modo, por turnos, 1 contra 1, sobre un tablero de 10 × 10.

---

## 1. Qué es el juego

- **Nombre:** BLINDADO.
- **Género:** acción de tanques en arena (modo normal) y táctica por turnos (Modo Estrategia). Partidas cortas.
- **Premisa:** cada partida empieza con un reparto secreto de piezas. Con lo que te toca montas tu tanque, lo mejoras en el Taller y sales a una guerra de 45 segundos. Las piezas reproducen exactamente las probabilidades del Mus, pero **en el juego nunca aparece una carta**: solo piezas de taller. Quien conozca el Mus reconocerá la jugada (el «Juego» de 31, los pares, la Grande y la Chica); quien no, solo ve tanques.
- **Jugadores:** 1 persona contra bots. Modo normal: tú + un compañero bot contra dos bots (2 contra 2). Modo Estrategia: tú contra un bot (1 contra 1).
- **Duración:** modo normal, de 2 a 3 minutos (al mejor de 5 rondas). Modo Estrategia, de 6 a 8 minutos (al mejor de 3).
- **Plataformas:** Windows (.exe), web (HTML5, en el navegador del ordenador y del móvil en horizontal) y Android (APK, preparado).
- **Idioma y tono:** español de España. Textos cortos, en MAYÚSCULAS en los botones y carteles, frases directas («¡ESCOTILLA CERRADA!», «¡A LA GUERRA!»).
- **Reglas de oro (obligatorias):**
  1. Todos los números de diseño en `scripts/reglas/constantes.gd`.
  2. La lógica de reglas (bolsa, cálculo del tanque, acoples, aleaciones) son clases puras (`RefCounted`) sin escenas, para poder testearlas y que los bots las reutilicen.
  3. **El camuflaje del Mus es sagrado:** nada cambia el Nivel ni el Peso de una pieza (ni aleaciones, ni progreso, ni compras). El progreso, si lo hay, es solo estético.
  4. **Nunca hay bloqueos totales:** se puede ralentizar, nunca paralizar ni aturdir.
  5. Cada tanque tiene **como máximo 2 aleaciones distintas** activas.

---

## 2. Tecnología

- **Motor:** Godot 4.3 estable, renderizador Compatibility (para que funcione en web y móvil). GDScript con **tipos estáticos siempre** (`var vida: int`, `func f() -> void`).
- **Nombres:** de dominio, en español e iguales al reglamento (`pieza`, `nivel`, `peso`, `blindaje`, `punteria`, `acople`, `tripode`, `doble_acople`, `aleacion`, `escotilla_cerrada`). Clases en `PascalCase`, variables y funciones en `snake_case`, constantes en `MAYUSCULAS`.
- **Comunicación:** con señales, no con referencias cruzadas entre escenas. Un script que pase de unas 300 líneas se divide.
- **Tests:** GUT (`addons/gut`). Unitarios de reglas y bots en `tests/`. Comando: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit` (162 tests en la 1.0.0).
- **Formato y lint:** `gdformat` y `gdlint` (gdtoolkit).
- **Herramientas en Python** (`tools/`): generan desde código los modelos voxel (`.vox` y `.obj`), la fuente pixel y los efectos de sonido de 8 bits (`.wav`). Nada se descarga de internet.
- **Guardado:** solo ajustes (volumen, pantalla completa, «ya vi la guía de la primera batalla») en `user://ajustes.cfg`. Las partidas no se guardan.
- **Exportación:** presets para Windows, Web (sin hilos, para que funcione en cualquier hosting) y Android (arm64).

### Estructura del proyecto
```
scenes/       menu, partida, reparto, taller, despliegue, guerra, forja, estrategia, ui
scripts/
  reglas/     constantes, pieza, bolsa, calculo_tanque, acoples, aleaciones (puras, con tests)
  combate/    tanque, bala, calor, arena, mapas, cobertura, camara_guerra, arbitro_guerra, efectos…
  bots/       bot_taller, bot_combate, bot_forja, perfil_bot, tirador_bot,
              bot_colocacion y bot_batalla_estrategia (Modo Estrategia)
  estrategia/ todas las pantallas y piezas del Modo Estrategia
  ui/         menu, ajustes, controles_tactiles, postproceso…
assets/       voxel/ (.vox), modelos/ (.obj), paleta.png, fuente pixel, sonidos
shaders/      voxel (toon), contorno, paleta
tools/        voxel/, fuente/, sonido/
tests/        tests GUT
docs/         reglamento, modo_estrategia, arte
```

---

## 3. Las piezas y la bolsa

La bolsa tiene **40 piezas**. El juego reparte y baraja solo.

| Nivel | Pieza | Peso (t) | En la bolsa |
|---|---|---|---|
| 1 | Remache (Maestra) | 1 | 8 |
| 2 | Perno | 4 | 4 |
| 3 | Placa | 5 | 4 |
| 4 | Engranaje | 6 | 4 |
| 5 | Oruga | 7 | 4 |
| 6 | Cañón | 10 | 4 |
| 7 | Torreta | 10 | 4 |
| 8 | Reactor (Maestra) | 10 | 8 |

**Clave del camuflaje:** el Nivel equivale al valor de la carta en el Mus (1 = As/Dos, 8 = Rey/Tres) y el Peso a lo que la carta cuenta para el «Juego». Así las probabilidades son idénticas a las del Mus a 8 reyes.

- A cada jugador le tocan **4 piezas**.
- Cada pieza muestra su Nivel (número grande) y su Peso (número pequeño).
- Aproximadamente **1 de cada 5 piezas** sale de la caja con una aleación (franja de color en la carta).

### Tabla de traducción (solo para quien sabe Mus)
| BLINDADO | Mus |
|---|---|
| Pieza | Carta |
| Nivel / Peso | Valor de la carta / valor para el juego |
| Taller / Escotilla cerrada | Mus / No hay mus |
| Blindaje | Grande |
| Puntería | Chica |
| Acople, trípode, doble acople | Pares, medias, duples |
| Tonelaje | Juego / Punto |

---

## 4. Las cualidades del tanque

Todo sale de las 4 piezas; no hay pruebas ni apuestas.

| Cualidad | Cálculo | En combate |
|---|---|---|
| **Blindaje** | (suma de los Niveles de tus 2 piezas más altas) × 10 | Vida del tanque, de 20 a 160 |
| **Puntería** | 10 − (suma de los Niveles de tus 2 piezas más bajas), entre 1 y 7 | Dispersión: con 7 la bala va recta; cada punto menos abre el cono 3° |
| **Peso** | suma de las toneladas de las 4 piezas | Daño por disparo y velocidad |

### Peso → daño y velocidad
| Peso | Daño por disparo | Velocidad |
|---|---|---|
| **31 t (peso perfecto)** | 20 | Media (4,4 u/s) |
| 32 o 40 t | 25 | Lenta (3,5 u/s) |
| 33 a 37 t | 15 | Lenta |
| Menos de 31 t | 10 | Rápida: de 4,8 u/s (4 t) a 5,6 u/s (30 t) |

38 y 39 t no existen: igual que en el Mus no hay cartas que sumen esas cifras.

**El dilema de diseño:** las piezas altas dan vida y daño, pero quitan puntería y velocidad. Ningún tanque lo tiene todo.

### Acoples (piezas del mismo Nivel)
| Combinación | Ventaja |
|---|---|
| Sin piezas iguales | Ninguna |
| **Acople** (2 iguales) | **Escudo**: absorbe los primeros 30 de daño |
| **Trípode** (3 iguales) | Escudo + **Refrigeración**: el calor del cañón baja el doble de rápido |
| **Doble acople** (2 parejas o 4 iguales) | Escudo + Refrigeración + **Turbo**: un acelerón (×2,2 durante 0,6 s) cada 6 s |

Si el acople es de piezas Maestras (dos Reactores o dos Remaches), el Escudo absorbe **50** en vez de 30.

---

## 5. Aleaciones (11 en el lanzamiento)

Efectos extra que solo actúan en la guerra. **No cambian Nivel ni Peso.**

| Aleación | Tipo | Efecto (por pieza) | Color |
|---|---|---|---|
| Hielo | Disparo | Tus impactos frenan al rival un 30 % durante 2 s (tope 60 %) | Azul claro |
| Voltio | Disparo | Tus impactos suben un 20 % el calor del cañón rival | Amarillo |
| Pólvora | Disparo | +25 % de daño y bala más gorda | Naranja brasa |
| Metralla | Disparo | 1 bala extra en abanico (9°) con la mitad de daño | Dorado |
| Rebote | Disparo | Tus balas rebotan una vez en los muros | Azul |
| Plomo | Defensa | +20 de vida, pero un 10 % más lento (nunca por debajo del 60 %) | Gris oscuro |
| Espejo | Defensa | El primer impacto que recibes cada 10 s rebota hacia quien disparó | Plateado |
| Excavadora | Movimiento | Rompes coberturas al chocar y embistes (10 de daño, una vez por segundo) | Marrón |
| Turbina | Movimiento | +12 % de velocidad | Blanco |
| Soldadura | Equipo | Reparas 2 de vida por segundo a tu compañero si está a menos de 5 u | Turquesa |
| Radar | Información | Ves la barra de calor de los enemigos (no se acumula) | Verde radar |

- **Se acumulan:** con N piezas con la misma aleación, el efecto se multiplica por N (con los topes indicados).
- **Máximo 2 distintas por tanque.** Si llega una tercera, actúan las 2 con más piezas.
- Cada tanque lleva un **aura de cubitos** del color de sus aleaciones; sus balas salen del color de su aleación de disparo.
- Los avisos de las aleaciones rivales (rayos del Voltio, esquirlas del Espejo, grietas de la Excavadora, chispas de la Soldadura) se ven en los **bordes de tu pantalla**, nunca tapando los tanques.

---

## 6. El modo normal, fase a fase

Flujo: **Reparto → Taller → Despliegue → Guerra (45 s)**, y luego **Forja → Guerra** hasta que una tripulación gana **3 rondas** (al mejor de 5). Al terminar, **REVANCHA** o **MENÚ**.

### 6.1 Reparto (a tu ritmo)
Las piezas llegan en una caja y las descubres tú, una a una:
1. **La caja llega (≈4 s):** baja en paracaídas (2,4 s), cae el último tramo (0,35 s), tiembla (1,2 s) y salta la tapa. Salen 4 piezas tapadas (0,5 s cada una).
2. **Cada pieza se descubre al tocarla**, en el orden que quieras.
3. **Pista de rareza (0,7 s):** antes de girar, brilla en dorado si es Maestra.
4. **Revelación (1,1 s):** la pieza gira con rebote y su nombre sale en grande («¡REACTOR! · NIVEL 8 · 10 t»).
5. **Recuento (0,6 s):** el peso total sube rodando y, si encaja con otra, salta «¡ACOPLE!» o «¡TRÍPODE!».
6. **La última pieza:** antes de tocarla sale una pregunta según lo que te falta («¿31 TONELADAS?», «¿DOBLE ACOPLE?»); al tocarla tiembla 1,6 s antes de girar.
- Con las 4 descubiertas, el botón **AL TALLER** pasa de fase. Las piezas de los rivales se ven tapadas en el borde, sin brillo.

### 6.2 Taller (15 s, 2 rondas como máximo)
- Ves tus 4 piezas con su papel: las 2 más bajas cuentan para la Puntería, las 2 más altas para el Blindaje; el resto es «relleno».
- Descartas de 0 a 4 piezas y recibes otras tantas de la bolsa (llegan en abanico, ≈1 s).
- Hasta 2 rondas de Taller y cuenta atrás de 15 s. **¡ESCOTILLA CERRADA!** termina antes.
- Es la única decisión antes del combate: arriesgar buscando un acople o las 31 t, o quedarse con lo seguro.

### 6.3 Despliegue (5 s)
Una pantalla enseña los cuatro tanques con sus cualidades en barras (blindaje, puntería, peso, acoples y aleaciones) y pasa sola a la guerra.

### 6.4 Guerra (45 s)
- **Arena grande** (unas 10 pantallas, mapa de casillas de 2 u) en vista isométrica, distinta en cada ronda. Muros y rocas para cubrirse; sacos terreros (60 de vida) y cajas (30) que se rompen a disparos.
- **Cuenta atrás:** «3, 2, 1, ¡A LA GUERRA!» (3 s).
- **Cámara:** sigue a tu tanque y se adelanta hasta 3,5 u hacia donde apuntas. Gira en pasos de 90°. Minimapa y flechas hacia los tanques que no se ven. Los muros que tapan un tanque se vuelven semitransparentes.
- **Controles** relativos a la cámara (arriba = hacia el fondo de la pantalla):

| Acción | Teclado y ratón | Mando | Móvil |
|---|---|---|---|
| Mover | WASD | Stick izquierdo | Joystick virtual izquierdo |
| Apuntar | Ratón | Stick derecho | Joystick derecho |
| Disparar | Clic o ESPACIO | RT o A | Joystick derecho (dispara al apuntar) |
| Turbo (doble acople) | SHIFT | LT | Botón |
| Girar cámara | Q / E | LB / RB | Botones |
| Pausa | ESC | Start | Botón II |
| Sonido | M | Select | — |
| Pantalla completa | F11 | — | — |

- **Disparar es gratis** (sin munición), una bala cada 0,3 s, a 18 u/s, con alcance de 1,15 s (≈21 u).
- **Sobrecalentamiento:** cada disparo suma 20 de calor (máximo 100); se enfría 25 por segundo. Si se llena, el cañón se bloquea **3 s** y el tanque echa humo visible desde toda la arena. **Mientras disparas vas a mitad de velocidad:** o corres o disparas.
- **Sensación de combate:** los impactos empujan (0,22 de velocidad por punto de daño: frenan, no paralizan); parón de 0,035 s al acertar y 0,07 s al destruir; la cámara retrocede un poco al disparar; los tanques destruidos se deshacen en cubitos y dejan chatarra humeante; **la última caída de cada ronda va a cámara lenta** (×0,25 durante 0,9 s).
- **Victoria de la ronda:** destruir los dos tanques rivales. Si se acaban los 45 s, gana la tripulación con más vida total. Empate exacto: muerte súbita, el primer impacto gana.

### 6.5 Forja (15 s, entre rondas)
- Cada tanque de la tripulación que **ha perdido** la última ronda elige **1 de 3 aleaciones** y la pieza que la recibe.
- Si ya tiene 2 aleaciones distintas, solo se le ofrecen esas dos. Una pieza solo cambia de aleación si no quedan piezas libres. Si se acaba el tiempo, se elige sola.
- Da al que pierde una forma de remontar sin tocar el Mus.
- Cada ronda empieza en una arena nueva, con vida completa y las mismas piezas.

---

## 7. El Modo Estrategia (1 contra 1, por turnos)

Gana quien mejor **coloca y manda** su ejército. Se reparten **tanques** en lugar de piezas, se despliegan en un tablero de 10 × 10 y la batalla se juega **por turnos y sin azar**.

| | Modo normal | Modo Estrategia |
|---|---|---|
| Se reparten | Piezas | Tanques |
| Decisión principal | Moverte y disparar bien | Dónde colocas y cómo mandas |
| Combate | Tiempo real | Por turnos, sin azar |
| Jugadores | 2 contra 2 | 1 contra 1 |
| Duración | 2–3 min | 6–8 min (al mejor de 3) |

### 7.1 Flujo de una ronda
1. **Intro** (se salta con clic): RONDA y mapa, maqueta del tablero y una caja en paracaídas.
2. **Tu mano:** 5 tanques tapados (6 si perdiste la ronda anterior) que se dan la vuelta. Una **báscula** marca cuánto pesan tus 4 mejores y qué te da ese peso.
3. **Taller:** marcas hasta 2 («AL DESGUACE») y CAMBIAR, una vez por ronda.
4. **Colocación (60 s):** eliges 4 de tus tanques y los colocas en tus 3 filas, con su orientación. El rival hace lo mismo a la vez, tapado por niebla. Arrastrar coloca, clic derecho quita, R gira, Q/E giran la vista. Al acabar el tiempo se completa solo con tus tanques más fuertes.
5. **Revelación (≈3 s)** y **batalla** por turnos (máximo 12 turnos).
- Al mejor de 3 rondas.

### 7.2 Los 8 tipos (ocupan el lugar de los Niveles del Mus: mismo peso y misma cantidad en la bolsa)
| Nivel | Tanque | Peso | Bolsa | Vida | Daño | Alcance | Vel. | Habilidad |
|---|---|---|---|---|---|---|---|---|
| 1 | Explorador (Maestro) | 1 | 8 | 50 | 12 | 1–2 | 3 | Daño ×1,5 extra por la espalda |
| 2 | Lanzaminas | 4 | 4 | 80 | 10 | 1–2 | 1 | Siembra 2 minas delante al empezar (40 cada una, el rival no las ve) |
| 3 | Francotirador | 5 | 4 | 50 | 30 | 2–6, solo en línea recta | 1 | Dispara un turno sí y otro no |
| 4 | Ingeniero | 6 | 4 | 70 | 10 | 1–2 | 2 | Al empezar su fase repara 20 a sí mismo y a los aliados pegados |
| 5 | Mortero | 7 | 4 | 50 | 15 en área | 3–5 | 1 | Por encima de obstáculos; las vecinas del objetivo reciben la mitad |
| 6 | Cazacarros | 10 | 4 | 100 | 26 | 1–4, solo delante | 1 | Solo dispara hacia donde mira |
| 7 | Medio | 10 | 4 | 120 | 15 | 1–3 | 2 | Ninguna |
| 8 | Pesado (Maestro) | 10 | 8 | 140 | 14 | 1–2 | 1 | Provoca: los enemigos a 2 casillas o menos solo pueden dispararle a él |

Cada tanque se mueve **Vel. + 2** casillas por turno.

### 7.3 Peso del ejército (los 4 desplegados)
- **31 t exactas:** +10 % de vida a todos.
- **32 a 40 t (pesado):** −10 % de vida y su fase va después.
- **Menos de 31 t (ligero):** +35 % de vida y su fase va primero.
- El ejército con más iniciativa (ligero > 31 > pesado; Duples suma) **elige** si juega primero o cede el turno. Si empatan, alterna por rondas.
- **Escuadrones** (tanques iguales pegados en horizontal o vertical): pareja +15 % de daño; 3 o 4 unidos +15 % de daño y de vida; dos parejas (Duples) = su fase va primero. De Maestros, la ventaja se duplica.

### 7.4 La batalla
- Tablero de 10 × 10: filas 0–2 tuyas, 3–6 tierra de nadie, 7–9 del rival. Una casilla, un tanque.
- Cada **turno** tiene dos **fases**: primero juega un ejército con todos sus tanques y después el otro.
- En su fase, cada tanque (en el orden que quieras) puede **MOVER** una vez y **DISPARAR** una vez, en cualquier orden, o **TERMINAR**. **Deshacer** el movimiento mientras no haya disparado.
- **Mover:** por caminos libres; se pasa entre aliados, no entre enemigos. Al acabar mira hacia su último paso (eso decide su frente).
- **Disparar:** daño × lado del impacto (**frente ×0,5, lado ×1, espalda ×2**). **Se ve el daño exacto antes de disparar.** Distancias Manhattan; daño redondeado.
- Gana quien deja al rival sin tanques; tras 12 turnos, quien tenga más vida.

### 7.5 Mapas (cruce, barrizal, ruinas, fábrica)
Simétricos ((x, y) ↔ (9−x, 9−y)) y con obstáculos solo en la tierra de nadie:
- **Roca:** no se pasa y tapa los disparos (salvo el Mortero).
- **Muro:** como la roca, con 40 de vida; se rompe a tiros.
- **Cobertura** (sacos): no se pasa, no tapa, pero quien está pegado recibe la mitad desde ese lado.
- **Bidón:** explota al dispararle y hace 30 a las 8 casillas de alrededor, en cadena.
- **Barro:** cuesta 2 de movimiento. **Ruina:** dentro se recibe la mitad.
- **Rampa:** se salta y caes en la casilla de detrás (2 por el precio de 1).
- **Bloque:** como una roca, pero al dispararle se empuja una casilla; si choca con un tanque le hace 25.

### 7.6 El mando (la interfaz de la batalla)
- Al elegir un tanque se despliega junto a él un **abanico de tres conos**: **MOVER**, **DISPARAR** y **TERMINAR** (teclas 1, 2, 3). Dentro de cada cono hay un **plano de cine** con ese mismo tanque: travelling lateral levantando polvo (mover; en dorado y marcha atrás si es DESHACER), contrapicado con retroceso y fogonazo (disparar) y plano cenital (terminar).
- **Mover:** zona azul en onda, ruta con el coste («3/4»), fantasma en el destino, escuditos donde cubren los sacos y miras sobre los enemigos a los que llegarías.
- **Disparar:** rojo hasta donde llega, gris donde algo tapa; trayectoria (en arco el Mortero) y **daño exacto con su multiplicador** («−8 ×0,5», «−24 ×2», «¡BAJA!»). Los lados de la casilla objetivo se colorean: gris el frente, blanco los lados, dorada la espalda.
- Ratón sobre cualquier tanque: su ficha; si es enemigo, contorno naranja de dónde puede dispararte. **ALT** enseña dónde te pueden disparar en su fase. **H** abre la leyenda del mapa. **Z** deshace. **ENTER** o FIN DEL TURNO pasa la fase (avisa si aún te queda algo útil).
- Fase del rival: la cámara sigue al tanque que actúa; ESPACIO la acelera a ×3. X pone las animaciones a ×2.
- La primera batalla tiene una guía con bocadillos que sale una sola vez.
- Al final, la **clave de la batalla**: MVP, margen de vida («¡POR LOS PELOS!») y **VER JUGADA**, que repite a cámara lenta el turno que la decidió.

---

## 8. Bots

Se juega solo desde el primer día.

### Modo normal: 3 perfiles
| Perfil | Distancia de pelea | Deja de disparar con | Se retira con | Taller: le importa | Forja: le gusta |
|---|---|---|---|---|---|
| **Prudente** | 9–14 u | 60 % de calor | 45 % de vida | Vida y acoples | Defensa |
| **Agresivo** | 4–8 u | 100 % | 15 % | Daño y velocidad | Disparo |
| **Apoyo** | 7–11 u, a ≤7 u de su compañero | 80 % | 30 % | Puntería y velocidad | Equipo e información |

- **Bot de Taller:** para cada descarte posible simula 48 robos de la bolsa y se queda con el que más mejora su valoración (si mejora menos de un 3 %, no cambia). «Piensa» entre 2 y 5,5 s.
- **Bot de combate:** revisa su plan cada 0,25 s; tarda en reaccionar (0,35–0,5 s), falla al apuntar y corrige con el tiempo, y adelanta el tiro al movimiento del rival.
- **Bot de Forja:** elige según su perfil y le gusta acumular la misma aleación.

### Modo Estrategia
- **Colocación:** usa el Taller si no llega a 31, elige sus 4 y coloca los de corto alcance delante y los de largo detrás.
- **Batalla:** para cada tanque prueba disparar desde donde está o desde cada casilla alcanzable (y luego retirarse) y hace primero la mejor jugada: más daño (y rematar), menos exposición y, si no tiene a quién disparar, acercarse. Sin azar.

---

## 9. Pantallas y menús

- **Menú principal:** logo BLINDADO (amarillo, fuente pixel), subtítulo «TANQUES · DOS CONTRA DOS», maqueta voxel girando con un tanque, sacos, bidones y una valla. Botones: **JUGAR**, **CÓMO SE JUEGA**, **PANTALLA COMPLETA: SÍ/NO**, **SONIDO: 100 % (M)** (recorre 100, 75, 50, 25 y 0 %), **SALIR** (oculto en la web), CRÉDITOS y versión. Franjas amarillas y negras arriba y abajo. Pista de teclas abajo.
- **Elige modo:** dos tarjetas grandes, **NORMAL** (2 VS 2 · 2–3 MIN · PIEZAS · AL MEJOR DE 5 · «TÚ CONDUCES Y DISPARAS») y **ESTRATEGIA** (1 VS 1 · 6–8 MIN · TANQUES · AL MEJOR DE 3 · «TÚ COLOCAS Y ELLOS LUCHAN»).
- **Pausa (ESC):** continuar, ajustes, salir al menú.
- **Fin de partida:** quién gana, marcador de rondas, REVANCHA y MENÚ.
- **Móvil:** se juega en horizontal; en la guerra salen dos joysticks virtuales y botones de turbo, cámara y pausa; fuera de la guerra se toca como si fuera el ratón. Se activa en Android, iOS y en la web abierta desde un móvil.

---

## 10. Arte: voxel con acabado «3D pixel art»

- **Modelos voxel** generados desde código (`tools/voxel/generar_modelos.py`) o retocados en MagicaVoxel; exportados a `.obj` sin color (cada cara apunta con su UV a una celda de la paleta). **1 voxel = 1/8 de unidad**; pivote en el centro de la base.
- **Tanque modular:** casco (3 tamaños según Blindaje: S, M desde 80, L desde 120), cañón (3 grosores según el daño), orugas (anchas/lentas o finas/rápidas) y torreta con color de equipo e insignia. Los del Modo Estrategia tienen un modelo propio por tipo (prefijo `estr_`).
- **Pipeline de render:**
  1. Resolución interna **480 × 270**, ampliada sin suavizar (stretch `viewport`, filtro `nearest`).
  2. **Luz por escalones** (toon, 2–3 niveles).
  3. **Contorno de 2 px**: azul en tus tanques, rojo en los rivales, oscuro en los objetos.
  4. **Filtro de paleta** final que fuerza la imagen a `assets/paleta.png` (en la web se desactiva porque algunos navegadores lo leen mal).
- **Paleta (32 colores máx.):** verde oliva, arena y gris acero (3 tonos cada uno); azul y rojo de equipo **solo en la torreta e insignias**; dorado de Maestra; un color por aleación (nunca dos parecidos); brasa naranja; suelo ajedrezado oscuro/claro; madera; blanco hueso para textos.
- **Cámara:** ortográfica, inclinada 35° y girada 45°, giro en pasos de 90°, siempre en pasos de píxel entero. Única excepción: los planos de cine del abanico del Modo Estrategia (perspectiva, 96 × 80 px, con el mismo filtro).
- **Legibilidad:** humo gris del sobrecalentado visible desde toda la arena; al morir el tanque se deshace en cubitos; las piezas rivales, tapadas y sin brillo.
- **Fuente pixel** propia generada con `tools/fuente/generar_fuente.py`.

---

## 11. Sonido

- Efectos de 8 bits generados con `tools/sonido/generar_sonidos.py` (disparo, impacto, explosión, sobrecalentamiento, revelación de pieza, ¡ACOPLE!, cuenta atrás, botones…).
- Volumen general con el botón SONIDO o la tecla M; se guarda en `user://ajustes.cfg`.

---

## 12. Lo que queda para más adelante

- Multijugador local (varios mandos en una pantalla) y modo 1 contra 1 en el modo normal.
- Online en tiempo real.
- Temporadas (1–2 aleaciones y una arena nuevas cada vez) y reto diario («todas las piezas con Hielo»).
- Progreso **solo estético**: pinturas, camuflajes, insignias y cajas. Nada que dé ventaja.
- Variantes: tanques con nombre para el ganador, partidas al mejor de 3 con reparto nuevo.

---

## 13. Criterios de terminado

- Una partida completa de cada modo se juega de principio a fin contra bots, en Windows y en el navegador (ordenador y móvil en horizontal), sin errores en consola.
- Todos los tests GUT pasan y `gdlint` no da avisos.
- Ningún número de balance fuera de `constantes.gd`.
- Ningún efecto paraliza; ningún tanque pasa de 2 aleaciones distintas; Nivel y Peso de las piezas no cambian nunca.
