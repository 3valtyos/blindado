# Ideas para que BLINDADO enganche más

Lluvia de ideas a partir de cómo lo hacen otros juegos. **Nada de esto es
reglamento todavía**: cada idea que se apruebe pasa a `docs/reglamento.md` o
`docs/modo_estrategia.md`, y sus números a `constantes.gd`.

## Qué engancha, según lo investigado

1. **Competencia, autonomía y relación** (la teoría de la autodeterminación:
   Ryan, Rigby y Przybylski, 2006). Engancha lo que te hace sentir que mejoras,
   que eliges tú y que juegas con o contra alguien. La competencia es el motor
   principal.
2. **Que cada derrota sea culpa tuya** (Into the Breach). Si se ve lo que va a
   pasar y no hay azar escondido, perder enseña y apetece repetir. Nuestra
   batalla sin azar ya va por aquí; falta que se *entienda* por qué ganó quien
   ganó.
3. **Subir la apuesta y farolear** (Marvel Snap). Un solo botón de doblar la
   apuesta convierte una partida corta en un duelo psicológico. Retirarse a
   tiempo pierde poco y no duele («ESCAPADO», no «DERROTA»).
4. **Partidas cortas que se pueden dejar en cualquier momento** (Super Auto
   Pets). Sin temporizadores largos, con vidas («corazones») y una meta de
   victorias.
5. **Azar al que se puede responder** (Balatro). Lo divertido no es el azar,
   sino tener con qué responder: condiciones que cambian cada ronda (las
   «ciegas jefe») y combinaciones que lo aprovechan.
6. **Sinergias visibles** (Teamfight Tactics). Ver «PAREJA 1/2» mientras
   colocas te invita a buscar la combinación. Riot aprendió que las contras
   duras frustran: siempre tiene que quedar una salida.
7. **Riesgo frente a recompensa en cada decisión** (Slay the Spire). Los
   niveles de dificultad añaden variedad, no poder.
8. **Sensación (el «juice»)** (Vlambeer, *The Art of Screenshake*). Temblores,
   retrocesos, pausas de impacto y números grandes hacen que lo mismo se sienta
   el doble de bien.
9. **El «casi»**. Quedarse cerca engancha más que perder lejos, pero solo es
   honesto si sale del propio juego (un margen real, no fingido). **No
   usaremos casi-victorias falsas ni recompensas al azar de pago**: además, el
   progreso es solo estético.

## Ideas para el Modo Estrategia (de más a menos impacto)

### 1. Envite y órdago (del Mus, como el «snap»)
Con los dos ejércitos ya colocados y aún bajo la niebla, cualquiera puede
**ENVIDAR**: la ronda vale 2. El otro **QUIERE** (se juega a 2) o **NO QUIERE**
(pierde 1, la ronda acaba y nadie ve el ejército del otro). Una vez por
partida, **ÓRDAGO**: quien gane la ronda gana la partida.
- *Por qué engancha*: farol y lectura del rival con un solo botón, y encaja con
  el Mus de nuestro juego.
- *El bot*: envida si su simulación contra ejércitos típicos le da ventaja, y a
  veces farolea (según su perfil: prudente, agresivo o apoyo).
- *Coste*: medio. Hay que cambiar el reglamento (la partida pasa a puntos: «a
  3 puntos» en vez de «al mejor de 3»).

### 2. «La clave de la batalla» y el margen
Al acabar la batalla, antes del botón de seguir:
- **MVP**, con su corona: el tanque que más daño hizo.
- **La jugada clave**: el momento que decidió la ronda, en una repetición de 3
  segundos («¡Tu Lanzaminas se llevó al Pesado con la mina!»).
- **El margen**: «Ganaste por 12 de vida» o «Te faltaron 8».
- *Por qué engancha*: entiendes por qué ganaste o perdiste (competencia) y el
  «casi» es real. Pide la revancha.
- *Coste*: bajo. El registro de la batalla ya tiene toda la información.

### 3. Condición de la ronda (como las «ciegas jefe» de Balatro)
Cada ronda sale una condición, que se anuncia en la intro con la caja:
- **NIEBLA**: alcance -1.
- **VIENTO**: el Mortero cae 1 casilla desviado.
- **TERRENO HELADO**: todos +1 de velocidad.
- **MUNICIÓN DOBLE**: el Francotirador no recarga.
- *Por qué engancha*: cada ronda es un puzle nuevo y el Taller gana sentido.
- *Límite*: nunca un bloqueo total (regla de oro 4), y nunca cambiar el nivel
  ni el peso.
- *Coste*: medio. Hay que probar cada condición con el simulador de
  equilibrio.

### 4. Contador de escuadrones mientras colocas (como los rasgos de TFT)
Un panel pequeño con «PAREJA DE PESADOS 2/2 · +15 % DAÑO ✓» y «TRÍO 2/3»,
que se enciende al juntar tanques iguales.
- *Coste*: bajo. `EscuadronesEstrategia` ya lo calcula.

### 5. Campaña: «10 victorias, 3 corazones» (como Super Auto Pets o Slay the Spire)
Una serie de batallas contra bots cada vez más duros, con un mapa de caminos:
- **Batalla normal.**
- **Élite**: un bot que farolea y coloca «listo».
- **Taller gratis.**
- **Evento.**

Entre batalla y batalla eliges 1 de 3 **medallas** de mando, por ejemplo:
- *Veteranos*: +10 de vida al tanque de delante.
- *Radio*: ves 1 tanque rival antes de colocar.
- *Minas extra.*

Las medallas no cambian nunca el nivel ni el peso. Los niveles de dificultad
(«Ascenso») añaden reglas en contra, no poder.
- *Por qué engancha*: es una meta clara, con «una más» al perder un corazón.
- *Coste*: alto. Es casi un modo nuevo.

### 6. Ver intenciones durante la batalla (como Into the Breach)
Antes de cada turno, flechas finas de quién va a disparar a quién. Con ×2
desaparecen.
- *Por qué engancha*: aprendes el motor de la batalla mirando, y la tensión
  sube («¡va a por mi Mortero!»).
- *Coste*: bajo-medio.

### 7. Juice de batalla
- **Pausa de impacto**: 60 ms al destruir un tanque.
- **Cámara lenta** en el último disparo de la ronda.
- **Combos**: un número que sube si el escuadrón remata al mismo objetivo.
- **«¡DOBLE BAJA!»** cuando caen dos en un turno.
- **Retroceso** del tanque que dispara.
- **Temblor** proporcional al daño.
- *Coste*: bajo. `Efectos` y el HUD ya tienen casi todo.

### 8. Rivales con nombre y cara
Tres comandantes bot, uno por perfil:
- «La Prudente».
- «El Bravo».
- «El Mecánico».

Cada uno tiene su retrato voxel, sus frases al envidar o al perder y su
ejército favorito.
- *Por qué engancha*: relación (SDT). Hay alguien a quien ganar.
- *Coste*: medio. Hay que hacer el arte.

### 9. Reto diario (ya está en la hoja de ruta)
La misma semilla de mano y mapa para todos, cada día. Al acabar, un resultado
para compartir: «Ronda 1 ✓ · Ronda 2 ✗ · Ronda 3 ✓ · 31 exactas ×2».
- *Coste*: bajo en local. La semilla ya existe en `EstadoEstrategia`.

### 10. Fantasmas de tus ejércitos (como The Bazaar o Backpack Battles)
Se guardan tus despliegues ganadores y a veces el bot juega con «tu yo de
ayer». Es la base para el modo online asíncrono, sin esperar a nadie.
- *Coste*: medio.

### 11. Progreso estético
Medallas por hazañas, por ejemplo:
- «Gana con 4 Exploradores».
- «Órdago ganado».
- «31 exactas ×10».

Desbloquean pinturas y banderines para los modelos voxel y títulos. Nunca
cambian nada del juego.

## Ideas para el modo normal (más cortas)
- **Cámara de la última baja**: cámara lenta y zoom en el disparo que decide
  la ronda.
- **«¡AL LÍMITE!»** cuando ganas con menos del 10 % de vida (casi real).
- **Pista dorada en el reparto**, más dramática para las piezas Maestras
  (anticipación).
- **Revancha instantánea** con el mismo rival, un solo botón y sin menús.

## Recomendación
Empezar por lo que da más diversión por menos trabajo:
1. **2. La clave de la batalla** + **7. Juice**: barato, se nota enseguida.
2. **4. Contador de escuadrones**: barato, enseña a jugar.
3. **1. Envite y órdago**: es la idea más «nuestra». Cambia el reglamento, así
   que primero hay que decidirla.

Después, la **3. Condición de la ronda** y, como gran meta, la **5. Campaña**.

## Fuentes
- [Into the Breach (GDC 2019, Game Developer)](https://gamedeveloper.com/design/video-how-subset-games-designed-i-into-the-breach-i-)
  · [reseña de Kotaku](https://kotaku.com/into-the-breach-the-kotaku-review-1823365331)
- [Marvel Snap: Behind the Design (Apple)](https://developer.apple.com/news/?id=sosm2p7q)
  · [Kotaku, Ben Brode sobre el snap](https://kotaku.com/marvel-snap-ben-brode-round-one-1-stats-cubes-best-tips-1849978932)
- [Super Auto Pets (Engadget)](https://www.engadget.com/super-auto-pets-auto-battler-game-143026957.html)
- [Balatro (GamesRadar)](https://gamesradar.com/games/roguelike/after-an-unbeatable-year-for-balatro-we-asked-a-professional-poker-player-to-break-down-what-makes-the-indie-roguelike-so-good)
  · [Unpacking Balatro](https://errorandexp.substack.com/p/unpacking-balatros-addicting-game)
- [Pilares de diseño de TFT (Riot)](https://teamfighttactics.leagueoflegends.com/en-gb/news/dev/dev-design-pillars-of-tft)
  · [Lo aprendido en el Set 1](https://nexus.leagueoflegends.com/en-us/2019/10/dev-tft-set-1-learnings/)
- [Slay the Spire (Road to the IGF)](https://www.gamedeveloper.com/disciplines/road-to-the-igf-mega-crit-games-i-slay-the-spire-i-)
- [Consejos de Vlambeer para juegos de acción](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)
  · [Game feel (Wikipedia)](https://Www.wikipedia.org/wiki/Game_feel)
- [Ryan, Rigby y Przybylski (2006)](https://link.springer.com/content/pdf/10.1007%2Fs11031-006-9051-8.pdf)
- [Casi-victorias: estudio con Candy Crush](https://link.springer.com/article/10.1007/s10899-016-9633-7)
- [Rivales fantasma en The Bazaar](https://loadlastsave.substack.com/p/the-bazaar-review)
  · [Backpack Battles (PC Gamer)](https://pcgamer.com/games/arrange-your-items-to-optimize-your-fights-in-asynchronous-autobattler-backpack-battles)
