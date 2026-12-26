# Informe de equilibrio — Modo Estrategia

Generado por `tools/estrategia/simular_balance.gd` con 400 partidas (cada una jugada desde los dos lados, en un mapa al azar). Los bots colocan «listo» (en frente) y juegan la batalla por turnos con `BotBatallaEstrategia`.

## 1. Partidas normales (los dos colocan «listo»)

- Batallas: 800 · turnos de media: 9.5 · acaban por tiempo: 26.4 % · empates: 0.4 %
- Gana el lado 0: 44.8 % · el lado 1: 54.9 % (debería rondar el 50 %)

| Tanque | Victorias cuando juega | Veces | Aviso |
|---|---|---|---|
| Explorador | 44.1 % | 714 |  |
| Lanzaminas | 50.7 % | 638 |  |
| Francotirador | 47.4 % | 688 |  |
| Ingeniero | 54.4 % | 564 |  |
| Mortero | 46.1 % | 646 |  |
| Cazacarros | 45.9 % | 790 |  |
| Medio | 52.4 % | 776 |  |
| Pesado | 54.4 % | 1584 |  |

| Peso del ejército | Victorias | Veces |
|---|---|---|
| 31 exactas | 49.1 % | 464 |
| 32 a 40 (pesado) | 41.1 % | 310 |
| menos de 31 (ligero) | 53.8 % | 826 |

## 2. ¿Importa cómo colocas?

Colocar «listo» contra colocar al azar, con manos al azar: gana «listo» el **57.8 %**. (Por encima del 50 % quiere decir que colocar bien cuenta.)

## 3. Duelos: 4 de un tipo contra 4 de otro (tablero vacío)

Cada casilla: victorias de la fila contra la columna (100 = gana desde los dos lados).

| | Explo | Lanza | Franc | Ingen | Morte | Cazac | Medio | Pesad |
|---|---|---|---|---|---|---|---|---|
| Explorador | — | 50 | 100 | 0 | 100 | 0 | 0 | 0 |
| Lanzaminas | 50 | — | 50 | 0 | 0 | 100 | 100 | 0 |
| Francotirador | 0 | 50 | — | 50 | 0 | 0 | 0 | 100 |
| Ingeniero | 100 | 100 | 50 | — | 100 | 0 | 50 | 0 |
| Mortero | 0 | 100 | 100 | 0 | — | 0 | 0 | 50 |
| Cazacarros | 100 | 0 | 100 | 100 | 100 | — | 50 | 0 |
| Medio | 100 | 0 | 100 | 50 | 100 | 50 | — | 0 |
| Pesado | 100 | 100 | 0 | 100 | 50 | 100 | 100 | — |


_Tardó 529.7 s._
