# BLINDADO — Modo Estrategia

Fuente de verdad del Modo Estrategia (el documento original es
`BLINDADO — Modo Estrategia.docx`, del 9-12-2026). Todos los números están en
`scripts/reglas/constantes.gd`, sección "Modo Estrategia".

Gana quien mejor **coloca y manda** su ejército. Cada jugador recibe una mano
de tanques, despliega 4 en su lado de un tablero de 10 × 10 con una
orientación y, después, la batalla se juega **por turnos y sin azar**, como en
los juegos de tácticas: en tu fase, cada uno de tus tanques puede moverse y
disparar.

> **Cambio de reglas (10-12-2026)**: la batalla deja de resolverse sola. Ya no
> hay órdenes (Avanzar, Mantener, Flanquear, Escoltar): las decides tú turno a
> turno. Ver «La batalla».
>
> **Balance (11-12-2026)**: Pesado 170/18 → 140/14; Explorador 40/8 → 50/12;
> Lanzaminas daño 6 → 10; Ingeniero repara 14 → 20 y también a sí mismo;
> ejército ligero +25 % → +35 % de vida.

| | Modo normal | Modo Estrategia |
|---|---|---|
| Se reparten | Piezas | Tanques |
| Decisión principal | Moverte y disparar bien | Dónde colocas y cómo mandas |
| Combate | En tiempo real | Por turnos, sin azar |
| Jugadores | 2 contra 2 | 1 contra 1 |
| Duración | 2–3 min | 6–8 min (al mejor de 3) |

## Flujo de una ronda
1. **Reparto** (≈10 s): 5 tanques tapados que se revelan uno a uno.
2. **Taller** (≈15 s): cambias hasta 2 tanques por otros de la bolsa, una vez.
3. **Colocación** (60 s): eliges 4 de tus 5 y los colocas en tus 3 filas, con
   su orientación. El rival hace lo mismo a la vez, sin ver lo tuyo.
4. **OK**: puedes cambiar de idea hasta que el rival también pulse OK; si se
   acaba el tiempo, cuenta lo colocado.
5. **Revelación** (≈3 s) y **Batalla** por turnos (máx. 12 turnos).

Al mejor de 3 rondas. El perdedor de una ronda recibe **6** tanques en el
siguiente reparto.

## Los 8 tipos (en lugar de los Niveles del Mus)
| Nivel | Tanque | Peso | Bolsa | Vida | Daño | Alcance | Vel. | Habilidad |
|---|---|---|---|---|---|---|---|---|
| 1 | Explorador (Maestro) | 1 | 8 | 50 | 12 | 2 | 3 | Daño ×1,5 por la espalda |
| 2 | Lanzaminas | 4 | 4 | 80 | 10 | 2 | 1 | Siembra 2 minas delante (40 cada una) |
| 3 | Francotirador | 5 | 4 | 50 | 30 | 6, en línea recta | 1 | Dispara un turno sí y otro no; no a un enemigo pegado |
| 4 | Ingeniero | 6 | 4 | 70 | 10 | 2 | 2 | Al empezar tu fase repara 20 a sí mismo y a los aliados pegados |
| 5 | Mortero | 7 | 4 | 50 | 15 en área | 3 a 5 | 1 | Por encima de obstáculos, sin coberturas; vecinas, la mitad |
| 6 | Cazacarros | 10 | 4 | 100 | 26 | 4, solo delante | 1 | Solo dispara hacia donde mira |
| 7 | Medio | 10 | 4 | 120 | 15 | 3 | 2 | Ninguna |
| 8 | Pesado (Maestro) | 10 | 8 | 140 | 14 | 2 | 1 | Provoca: los enemigos cercanos solo pueden dispararle a él |

En la batalla por turnos, cada tanque se mueve **Vel. + 2** casillas por turno.

## Peso del ejército (los 4 desplegados)
- **31 t exactas**: +10 % de vida a todos tus tanques.
- **32 a 40 t** (pesado): -10 % de vida y su fase va después.
- **Menos de 31 t** (ligero): +35 % de vida y su fase va primero.

El ejército con más iniciativa (ligero > 31 > pesado; Duples suma) **elige**
si juega primero o cede el primer turno al otro. Si empatan, nadie elige: la
ronda 1 empieza el jugador, la 2 el rival, etc.

## La batalla (por turnos)
Tablero de 10 × 10: filas 0–2 de un jugador, 3–6 tierra de nadie, 7–9 del
otro. Una casilla, un tanque.
- Cada **turno** tiene dos **fases**: primero juega un ejército con todos sus
  tanques y después el otro.
- En su fase, cada tanque (en el orden que quieras) puede **MOVER** una vez y
  **DISPARAR** una vez, en cualquier orden, o **TERMINAR** antes. La fase
  acaba cuando todos han terminado (o con FIN DEL TURNO).
- **Deshacer**: mientras un tanque no haya disparado ni terminado, puede
  volver a la casilla (y orientación) de antes de moverse y moverse otra vez.
  No se puede si pisó una mina o si otro tanque ya ocupa su casilla.
- **Mover**: hasta Vel. + 2 casillas (el barro cuesta 2), por caminos libres.
  Se pasa entre aliados pero no entre enemigos, y no se para en una casilla
  ocupada. Después mira hacia donde dio el último paso: eso decide su frente.
- **Disparar**: a un enemigo a tiro (alcance y línea de tiro). Daño × lado del
  impacto (frente ×0,5, lado ×1, espalda ×2). **Se ve el daño exacto antes de
  disparar.** Al disparar solo gira la torreta, no el casco.
- Gana quien deja al rival sin tanques; tras 12 turnos, quien tenga más vida
  (igual = empate).

### Decisiones de diseño
Interpretaciones nuestras; se cambian aquí y en `constantes.gd`.
- **Distancia**: en casillas, sumando filas y columnas (Manhattan). "Pegado" y
  "vecino" = a 1 casilla en horizontal o vertical.
- **Lado del impacto**: se mira desde el tanque herido hacia el que dispara,
  por el eje en que más se separan. En diagonal exacta cuenta el lado más
  favorable para el herido.
- **Daño**: se redondea al entero más cercano.
- **Mortero**: no dispara a menos de 3 casillas; su impacto cuenta siempre de
  lado (cae de arriba) y no le frenan las coberturas; la mitad a los enemigos
  vecinos del objetivo, nunca a los aliados.
- **Pesado (provoca)**: si un Pesado enemigo está a **2 casillas o menos** y
  a tiro, solo se le puede disparar a él (ni a otros tanques ni a muros o
  bidones).
- **Lanzaminas**: al empezar pone una mina en cada una de las 2 casillas de
  delante (si están libres). Un enemigo que la pisa se para ahí, recibe 40 y
  la mina se va; los aliados pasan sin peligro. El rival no las ve.
  Las tuyas se ven como un disco azul con una luz que parpadea.
- **Francotirador**: solo dispara en su fila o columna, a 2–6 casillas; si
  dispara, en su siguiente fase no puede (recarga).
- **Ingeniero**: al empezar su fase repara 20 a sí mismo y a cada aliado
  pegado, sin pasar de su vida máxima.
- **Cazacarros**: solo dispara a lo que tiene delante (el mismo cono que el
  "frente" del blindaje).
- **Escuadrones** (tanques iguales unidos en horizontal o vertical, contados
  al desplegar): pareja +15 % de daño; 3 o 4 unidos +15 % de daño y de vida;
  dos parejas (o 4 unidos) = Duples: su fase va primero. De Maestros
  (Explorador o Pesado), la ventaja se duplica.

### Mapas
Cruce, barrizal, ruinas y fábrica, de 10 × 10 (con rampas y bloques desde el
11-12-2026). Simétricos (la casilla (x, y)
tiene su gemela en (9−x, 9−y)) y con obstáculos solo en la tierra de nadie:
- **Roca**: no se pasa y tapa los disparos (salvo el del Mortero).
- **Muro**: igual que la roca, pero tiene 40 de vida y se rompe a tiros.
- **Cobertura** (sacos): no se pasa y no tapa los disparos, pero quien está
  pegado a ella recibe la **mitad** de los disparos que vienen de ese lado.
- **Bidón**: no se pasa. Si le disparas, explota y hace 30 a todo lo que haya
  en las 8 casillas de alrededor, sea de quien sea; rompe muros y hace
  explotar a otros bidones en cadena.
- **Barro**: cuesta 2 de movimiento. **Ruina**: quien está dentro recibe la
  mitad.
- **Rampa** (cruce, barrizal y fábrica): no se puede parar encima. Quien
  entra en ella la salta y cae en la casilla de detrás, en la misma
  dirección, sin gastar más (avanza 2 por el precio de 1). No tapa los
  disparos.
- **Bloque** (ruinas y fábrica): como una roca (no se pasa y tapa), pero si
  le disparas lo empujas una casilla, alejándolo de ti por el eje en que más
  os separáis. Si detrás hay un tanque, sea de quien sea, le hace 25 y el
  bloque no se mueve; si hay un bidón, lo revienta; si hay otro obstáculo o
  el borde, no se mueve. El Mortero no empuja (cae de arriba).

### El rival (bot)
`BotBatallaEstrategia`: en su fase prueba, para cada tanque, disparar desde
donde está o desde cada casilla a la que puede ir (y luego retirarse), y hace
primero la mejor jugada: más daño (y rematar), menos exposición y, si no
tiene a quién disparar, acercarse. Sin azar.

## Pantallas (fase 4)
Se juega contra un bot desde JUGAR → ESTRATEGIA (`scenes/estrategia/`).
0. **Intro de la ronda** (clic o tecla la salta): en negro, RONDA y mapa; se
   ve la maqueta del mapa y cae en el centro una caja en paracaídas que se
   abre.
1. **Tu mano**: de la caja salen 5 tanques (6 si perdiste la ronda anterior)
   boca abajo y se dan la vuelta. La báscula marca cuánto pesan tus 4 mejores
   (con franja dorada) y qué da ese peso. En el Taller pulsas hasta 2 («AL
   DESGUACE») y CAMBIAR (una vez por ronda). La «!» de cada carta abre la
   ficha del tipo: qué tiene de especial, un consejo, su papel y a quién
   gana o contra quién sufre (textos en `scripts/estrategia/textos_tipo.gd`).
   Cada tipo tiene su propio modelo voxel (`tools/voxel/modelos_estrategia.py`).
2. **Colocación (60 s)**: arrastras (o pulsas y pulsas) tanques de la
   bandeja a tus 3 filas. Arrastra uno puesto para moverlo, clic derecho lo
   quita, R lo gira, Q/E giran la vista. El panel de la derecha dice cuánto
   se mueve y hasta dónde dispara el elegido. Verde = dónde puedes soltar,
   rojo = hasta dónde dispara el elegido, barra dorada = escuadrón.
   La zona rival está tapada por la niebla. Al acabar el tiempo se completa
   solo con tus tanques más fuertes. Bajo la bandeja, el contador de
   escuadrones: los formados (con su +%) y las parejas que podrías juntar.
3. **Revelación y batalla**: se levanta la niebla, cae el ejército rival y se
   anuncian los 31 y los escuadrones. Tu fase empieza con el primer tanque
   que puede hacer algo ya elegido; para cambiar, pulsas otro tanque, su
   retrato abajo (nombre, vida y puntos de acción; dorado el elegido, gris
   los que han acabado) o TAB. Al acabar uno, se elige solo el siguiente
   útil. La cámara se acerca un poco y junto a él se despliega un abanico de tres
   conos sin punta, casi pegados, con el lado estrecho hacia el tanque.
   Dentro de cada uno, un plano de cine con ese mismo tanque y, en la punta,
   su dibujito: MOVER (travelling lateral, el tanque avanza levantando polvo;
   DESHACER, el mismo plano marcha atrás y en dorado, si ya se movió y aún
   no disparó), DISPARAR (contrapicado con retroceso y fogonazo) y TERMINAR
   (plano cenital, el tanque descansa). El que tiene el ratón crece con un
   rebote, anima su plano, acerca la cámara y dice su nombre; los otros
   encogen y se oscurecen. Teclas 1, 2 y 3.
   - Con el ratón sobre MOVER o DISPARAR ya se ve hasta dónde llega.
   - **Mover**: la zona azul aparece en onda desde el tanque, con su
     contorno blanco, y miras pequeñas en las casillas desde las que
     tendrías a alguien a tiro. Al pasar por una casilla: la ruta roja (sus puntos
     avanzan, aro al principio y diana al final, flecha de hacia dónde
     quedará mirando y el coste, «3/4»), el fantasma del tanque en el
     destino, escuditos en los lados que tapan unos sacos y miras sobre los
     enemigos a los que llegarías desde ahí. Las rampas se saltan (el
     tanque va en arco).
   - **Disparar**: rojo hasta donde llega con la línea libre y gris donde
     algo la tapa; miras sobre los objetivos; sobre el que tiene el ratón,
     la trayectoria (en arco si es el Mortero) y el daño exacto con su
     multiplicador («-8 ×0,5», «-24 ×2»), que también parpadea en su barra
     de vida («¡BAJA!» si cae). Los cuatro lados de su casilla se colorean:
     gris el frente, blanco los lados, dorada la espalda. Al apuntar a un bloque se ve a dónde irá (EMPUJA / ¡CHOCA!);
     a un bidón, las 8 casillas de la explosión y la cadena.
   - **Ratón sobre cualquier tanque** (tuyo o del rival): a la izquierda, su
     ficha (vida, daño, alcance, cuánto se mueve, su habilidad y su estado).
     Si es enemigo, con un contorno naranja (sin relleno) solo dónde puede
     dispararte él; el Pesado
     enseña en rojo hasta dónde provoca y el Ingeniero en verde a quién
     repara.
   - Cada tanque tiene una muesca en el suelo hacia donde mira (su frente) e
     solo iconos de estados que cambian: reloj (recargando) y escudo (a
     cubierto). Lo fijo de cada tipo está en su ficha.
   - **ALT**: en naranja, dónde te pueden disparar los enemigos en su fase.
   - Los puntos de acción (azul = aún mueve, rojo = aún dispara) van solo en
     los retratos de abajo; en el tablero, los que han acabado se ven en gris.
   - Z deshace el movimiento; clic derecho vuelve atrás; ENTER o FIN DEL
     TURNO pasa la fase. Si aún te queda algo útil, avisa («TU MEDIO AÚN
     PUEDE DISPARAR») y hay que pulsar otra vez; si ya no queda nada, FIN
     DEL TURNO late. H abre la leyenda del mapa. Arriba, una franja fina con la vida de cada
     ejército, el turno y la fase; abajo, solo la pista que toca.
   - **Fase del rival**: la cámara sigue al tanque que actúa, cada disparo
     deja un momento su rastro y ESPACIO (mantenido) la acelera a ×3.
   - **Primera batalla**: un bocadillo arriba explica cada cosa cuando toca
     (el abanico, la zona azul, los lados, el peligro, H). Sale una vez
     (se guarda en user://ajustes.cfg).
   Las animaciones van a ×2 con X, con retroceso al disparar, temblor según el daño, pausa de
   impacto, «¡DOBLE BAJA!» y cámara lenta en la última baja. Al final, la
   clave de la batalla (`ResumenBatalla`): el MVP, el margen de vida («¡POR
   LOS PELOS!» si fue justo) y VER JUGADA, que repite a cámara lenta el turno
   que la decidió. También puedes REPETIRLA entera.
4. Al mejor de 3; al acabar, REVANCHA o MENÚ. ESC pausa.

El bot rival usa el Taller si no llega a 31, elige sus 4 y los coloca «listo»
(los de corto alcance delante y los de largo detrás).

## Historial
Fase 2 (prototipo)
Como recomienda el documento, primero se prueba pequeño: la bolsa y el reparto
llevan los 8 tipos, pero en la batalla solo tienen habilidad el Explorador, el
Mortero, el Medio y el Pesado. Los otros 4 luchan con sus números básicos
hasta que se añadan sus habilidades. Aún no hay órdenes (todos Avanzar), ni
escuadrones, ni obstáculos.
