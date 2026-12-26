# Cómo hacer BLINDADO divertido — investigación y propuestas

> Documento de trabajo, **no es reglamento**. Nada de esto vale hasta que lo
> apruebes; las propuestas que chocan con `docs/reglamento.md` lo dicen.
> Fecha: diciembre de 2026.

## 1. Diagnóstico: por qué ahora no divierte

1. **Mucha espera para poca pelea.** Reparto (≈25 s) + Taller (≤15 s) +
   despliegue + cuenta atrás ≈ 45-50 s antes de disparar. Las guerras entre
   bots duran 25-35 s. Se mira más de lo que se juega.
2. **Lo que eliges en el Taller no se nota en la guerra.** La diferencia entre
   un tanque ligero y uno pesado son números (velocidad 3.5 frente a 5.6,
   dispersión de la puntería) que apenas se perciben. El gancho del juego (montar tu
   tanque con suerte de Mus) se pierde nada más empezar a disparar.
3. **El combate tiene una sola nota.** Rodear y disparar en línea recta con
   el calor como único freno. Nada que disputar en el mapa, ninguna jugada
   ingeniosa posible (rebotes, trampas, emboscadas).
4. **Una sola ronda = un solo error y se acabó.** Si te matan a los 15 s,
   miras 20 s más y vuelta a empezar con 50 s de espera.
5. **Los bots no se leen.** Sus estilos existen en el código, pero no se ven
   ni se anuncian; disparan sin avisar.

## 2. Lo que hacen otros juegos

| Juego | Qué lo hace divertido | Lección para BLINDADO |
|---|---|---|
| **Wii Play: Tanks!** | Balas lentas que **rebotan una vez**, solo 5 en el aire, minas; cada enemigo tiene un **color = un comportamiento**; niveles construidos alrededor de una amenaza concreta. | Rebotes y límite de balas convierten cada tiro en una decisión. Rivales legibles por su aspecto. |
| **Tank Trouble** | Laberinto + rebotes: los tiros alrededor de una esquina son un puzle rápido; partidas cortas de un toque. | El rebote es *la* mecánica de tanques que funciona en pantalla compartida. |
| **TowerFall / Duck Game** | Muertes de un golpe, **rondas muy cortas**, puntuación a varias rondas; un error no arruina la partida. | Rondas cortas encadenadas en vez de una larga. |
| **ROUNDS (Landfall)** | 1 contra 1 a varias rondas; **el que pierde la ronda elige una carta** de mejora. Perder dan ganas de seguir; remontadas constantes. | Encaja perfecto con el Taller: el Taller *entre rondas*, y quien pierde cambia piezas. |
| **Brawl Stars (Knockout, Gem Grab)** | Al mejor de 3, sin reaparecer; **una nube venenosa** cierra el mapa para forzar el choque; modos con un objetivo central (gemas). | Zona que se cierra y algo que disputar en el centro. |
| **Super Auto Pets / Backpack Battles** | La habilidad está en **preparar** el equipo y ver si funciona; las sinergias se leen fácilmente. | El Taller debe tener sinergias visibles y su efecto tiene que *verse* en la guerra. |
| **Balatro** | Base sencilla (manos de póker) + **multiplicadores** que escalan; montar un "motor" y verlo arrancar. | Los acoples (parejas, tríos) deberían notarse a lo grande, no ser +5 %. |
| **Halo** ("30 segundos de diversión") | Un bucle corto de combate que se repite, pero en situaciones siempre distintas. | Cada encuentro debe durar segundos y variar por mapa, tanques y rebotes. |
| **Vlambeer, *The Art of Screenshake*** | Treinta retoques pequeños convierten un shooter soso en uno jugoso: balas más grandes, más cadencia, retroceso, empuje al enemigo, flash al impactar, parón, restos que se quedan… | Ya tenemos parte; falta empuje, flash blanco, restos permanentes y sonido más gordo. |
| **BioShock, Uncharted, Assassin's Creed** | La IA **falla a propósito el primer disparo** o los primeros segundos y **avisa antes de atacar**. | Bots que avisan (láser, destello) y fallan el primer tiro: se sienten justos. |
| **World of Tanks** | **Ángulo del blindaje**: según cómo te coloques, un tiro rebota ("¡ding!"). | Blindaje frontal y lateral: girar el casco importa. |
| **League of Legends (remontadas)** | La ventaja de quien gana debe importar, pero quien pierde tiene que tener un camino difícil pero real para volver. | Ayuda al que pierde, pero sin regalarle la partida. |

Fuentes al final.

## 3. Propuestas (ordenadas por impacto)

Coste: **S** = horas, **M** = un día, **L** = varios días.
⚠ = cambia el reglamento (necesita tu decisión).

### A. Estructura de la partida (el cambio más grande)

**A1. Al mejor de 3 (o 5) rondas cortas, con el Taller entre rondas ⚠ — L**
- Reparto completo solo al principio. Cada ronda de guerra dura unos 45 s.
- Entre rondas, un **Taller exprés** de unos 8 s: cada uno puede cambiar 1 pieza.
- Inspirado en ROUNDS: **la tripulación que perdió la ronda cambia hasta 2 piezas** en vez de 1. Es una remontada que respeta el camuflaje del Mus: las piezas siguen saliendo de la bolsa, nada cambia su Nivel ni su Peso.
- Resultado: el Taller se usa 3-4 veces por partida y por fin *importa*. Morir pronto ya no arruina la partida.
- En el reglamento cambia: «Cada partida es una sola ronda» (línea 5), la 170 y la 219.

**A2. Saltar o acortar lo que ya has visto — S**
- El reparto largo, solo la primera vez de cada sesión. En las revanchas, una versión de unos 6 s.
- El despliegue se puede saltar con un clic.

**A3. Zona que se cierra ⚠ — M**
- A los 30 s de ronda, el borde de la arena se llena de humo o de campo minado y empieza a cerrarse hacia el centro (como la nube de Brawl Stars). Dentro solo hace daño: frena, no paraliza (regla de oro 4).
- Fuerza el choque final y evita los empates por tiempo.

### B. Que el tanque que montas se note

**B1. Diferencias grandes y visibles entre tanques — M**
- Un pesado (≥ 32 t) es claramente más grande, suena más grave, deja huellas más hondas y su disparo empuja.
- Un ligero (< 31 t) derrapa, va rápido y su bala es fina y veloz.
- Hoy la velocidad va de 3.5 a 5.6. Propuesta: de 3.0 a 7.0.

**B2. Los acoples se notan a lo grande — M**
- Inspirado en Balatro: una pareja no es un +5 %, sino algo que se ve. Por ejemplo:
  - escudo: una burbuja que absorbe el primer golpe y estalla con un destello;
  - turbo: una estela de fuego;
  - trío: el cañón dispara dos balas.
- No toca Nivel ni Peso: solo cambia lo que hace el acople. ⚠ Habría que actualizar la tabla de acoples del reglamento.

**B3. Blindaje con ángulo — M**
- El frontal recibe un 30 % menos de daño; la trasera, un 30 % más.
- Girar el casco hacia el enemigo pasa a ser una decisión. Las balas que rebotan en el frontal hacen «¡ding!» y una chispa.
- ⚠ Añade una regla nueva al combate.

### C. Un combate con más jugadas

**C1. Balas que rebotan una vez en los muros ⚠ — S/M**
- Es la mecánica que hace divertidos a *Wii Play: Tanks!* y a *Tank Trouble*. Permite tiros por la esquina, sorpresas y jugadas ingeniosas.
- Variante para que encaje con las piezas: solo rebotan las balas de los tanques con Puntería alta. Así los ligeros tienen su truco.

**C2. Menos vida, más tensión — S**
- Bajar la vida para que un duelo se decida en unos 4-6 impactos, no en 10-16. Esto sale de multiplicar el daño por 1.5, o de dividir la vida.
- Va unido a A1: con rondas cortas, que cada impacto pese.

**C3. Minas ⚠ — M**
- Una mina por tanque cada 10 s. Sirve para cubrir la retirada o cerrar un pasillo. Es un clásico de *Wii Play: Tanks!*.
- Su daño frena, no aturde (regla de oro 4).

**C4. Algo que disputar en el centro — M**
- A mitad de ronda cae en paracaídas una **caja de reparación** (ya tenemos el modelo de la caja del reparto). Repara 40 de vida a quien la coja.
- Provoca el choque, como las gemas de Brawl Stars. No es una pieza: no toca el Mus.

### D. Sensación de combate (lo jugoso)

Siguiendo la lista de Vlambeer. **Todo S**, sin cambiar reglas:
- **Flash blanco** de un fotograma en el tanque tocado y número de daño grande que salta.
- **Empuje**: el impacto desplaza un poco al tanque (frena, no paraliza).
- **Restos que se quedan**: los tanques destruidos dejan el chasis quemado humeando durante toda la ronda, y los impactos dejan quemaduras en el suelo.
- **Disparo más gordo**: retroceso de cámara hacia atrás, casquillo que sale de la torreta y sonido más grave para los cañones pesados.
- **Cámara**: un pequeño zoom (temblor de «puñetazo») al destruir un tanque, y un breve ralentí en la última muerte de la ronda.
- **Torreta y casco separados**: el casco gira despacio, la torreta rápido. Ya lo tenemos en parte; se puede exagerar.

### E. Bots que se sienten justos y con carácter

**E1. Aviso antes de disparar — S**: una línea de puntería fina o un destello en el cañón 0,3 s antes. Es la regla del *telegraphing*: si tienes que esquivar, primero tienes que verlo venir.

**E2. Fallan el primer disparo — S**: tras verte por primera vez o salir tú de cobertura, su primer tiro va desviado a propósito (como BioShock o Uncharted).

**E3. Carácter visible — S**: cada perfil con su forma de pintar el tanque y una frase al aparecer o al destruirte («¡A por ti!», «Me cubro…», «¡Te cubro, compañero!»). Al estilo de *Wii Play: Tanks!*, que su aspecto diga cómo juegan.

**E4. Dificultad que se adapta — M**: si ganas dos seguidas, los bots apuntan un poco mejor, y si pierdes, un poco peor. Nunca hacen trampa con las piezas.

### F. Cuando te destruyen ⚠

**F1. Dron de apoyo — M**: al morir manejas un pequeño dron que **marca** enemigos en el minimapa de tu compañero o deja caer una bengala que revela. No hace daño ni paraliza, pero sigues jugando.

### G. El alma del Mus (más arriesgado)

**G1. El órdago antes de la guerra ⚠⚠ — L**: tras el Taller, cada tripulación puede **envidar**: si gana la ronda, cuenta doble. Es el farol del Mus, ahora que tus piezas son secretas. Encaja con el origen del juego, pero choca de frente con «No hay puntos, pruebas ni apuestas» (línea 5). Solo tiene sentido con A1.

**G2. Señas con tu compañero — M**: el Mus tiene señas. Botón de «seña» (un icono sobre tu tanque en el Taller: «llevo pares», «llevo juego») que solo ve tu compañero. Es información secreta que da para conversación y faroles. ⚠ Regla nueva.

## 4. Mi recomendación: tres pasos para probar

Cada paso termina en algo jugable que puedes probar tú:

1. **Paso rápido (S, sin cambiar reglas): D + E1 + E2 + C2.** El combate se siente mejor y los duelos son cortos. Si después de esto la guerra sigue sin gustarte, el problema está en la estructura, no en la sensación.
2. **Paso estructural: A1 + A2 + C4.** Rondas cortas al mejor de 3, Taller exprés entre rondas (quien pierde cambia más piezas) y caja de reparación en el centro. Es lo que conecta las piezas con la guerra, y para mí el cambio que más diversión añade.
3. **Paso de identidad: C1 (rebotes) + B1/B2.** Lo que hará que BLINDADO no se parezca a cualquier otro juego de tanques.

Lo que dejaría para después de probar: A3, B3, C3, F1, G1 y G2.

## Fuentes

- Wii Play: Tanks!: [StrategyWiki](https://strategywiki.org/wiki/Wii_Play/Tanks!), [MiiWiki](https://miiwiki.org/wiki/Tanks), [Iwata Asks](https://iwataasks.nintendo.com/interviews/wii/wiiplaymotion/0/3)
- Tank Trouble: [CrazyGames](https://crazygames.com/game/tank-trouble-2)
- TowerFall: [Rolling Stone](https://www.rollingstone.com/culture/rs-gaming/maddy-thorson-towerfall-celeste-trans-stories-1234985446/), [Wikipedia](https://www.wikipedia.org/wiki/TowerFall); Duck Game: [IGF](https://igf.com/duck-game), [Kill Screen](https://www.killscreen.com/duck-game-aims-towerfall-ends-more-mouse-trap)
- ROUNDS: [Gfinity](https://www.gfinityesports.com/article/i-hate-1v1-competitive-games-but-rounds-is-the-unhinged-exception), [Steam](https://steamcommunity.com/app/1557740), [Wiki](https://rounds.fandom.com/wiki/Rounds), [TV Tropes: Comeback Mechanic](https://tvtropes.org/pmwiki/pmwiki.php/Main/ComebackMechanic)
- Brawl Stars: [GDC 2019, Game Developer](https://www.gamedeveloper.com/design/go-inside-the-design-of-supercell-s-new-hit-game-i-brawl-stars-i-at-gdc-2019-), [Modos de juego](https://mobilematters.gg/brawl-stars/game-modes-explained), [Gem Grab](https://brawlstars.fandom.com/wiki/Gem_Grab)
- Auto battlers: [PC Gamer](https://www.pcgamer.com/games/strategy/from-competitive-inventory-rearranging-with-cheese-eating-slimes-to-roguelike-pokemon-combat-the-autobattler-genre-is-more-alive-than-everand-theres-never-been-a-better-time-to-jump-in), [Super Auto Pets](https://en.wikipedia.org/wiki/Super_Auto_Pets)
- Balatro: [GMTK](https://gmtk.substack.com/p/balatros-cursed-design-problem), [Frank Lantz](https://franklantz.substack.com/p/playing-balatro), [A.V. Club](https://www.avclub.com/balatro-hones-the-art-of-making-numbers-go-up)
- Halo: [Engadget, entrevista a Jaime Griesemer](https://www.engadget.com/2011-07-14-half-minute-halo-an-interview-with-jaime-griesemer.html), [Bungie GDC 2002](https://www.halo.bungie.org/misc/gdc.2002.haloai/talk.html?page=19)
- Sensación de juego: [Vlambeer en Game Developer](https://gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games), [Wikipedia: Game feel](https://Www.wikipedia.org/wiki/Game_feel), [Kenney: vídeos imprescindibles](https://kenney.nl/knowledge-base/learning/must-see-videos-for-indie-developers)
- IA justa: [Game Developer: telegraphing](https://gamedeveloper.com/design/enemy-attacks-and-telegraphing), [PC Gamer: secretos de diseño](https://www.pcgamer.com/uk/enemies-in-spec-ops-the-line-never-actually-throw-grenades-and-other-game-design-secrets/), [Game Developer: trucos ocultos](https://gamedeveloper.com/design/behind-the-curtain-uncovering-secret-hidden-game-mechanics)
- Blindaje con ángulo: [World of Tanks, The Chieftain](https://worldoftanks.com/en/news/history/The_Chieftains_Guide_Armor_Angles/)
- Remontadas: [League of Legends](https://www.leagueoflegends.com/en-us/news/dev/quick-gameplay-thoughts-2-25-comeback-mechanics/)
- Faroles: [GDC Europe, Mike Rose](https://www.pocketgamer.biz/gdc-europe-bluffing-in-games-is-difficult-says-mike-rose-of-tinybuild)
