---
name: nueva-aleacion
description: Añade una aleación nueva a BLINDADO (por ejemplo, para una temporada) siguiendo siempre los mismos pasos. Úsalo cuando se pida crear, añadir o diseñar una aleación.
---

# Añadir una aleación

Pide antes los datos que falten: el nombre, el tipo (Disparo, Defensa, Movimiento, Equipo o Información), el efecto y el color del brillo.

1. **Comprueba el diseño** antes de escribir código:
   - ¿Cambia el Nivel o el Peso de alguna pieza? Si es así, no se puede hacer.
   - ¿Paraliza o aturde? Si es así, no se puede hacer: solo se puede ralentizar.
   - ¿Su color se confunde con el de otra aleación? Si es así, cambia el color.
   - ¿Qué pasa con la aleación pura (el efecto duplicado)? Comprueba que sigue siendo justo.
2. **Constantes:** añade los valores en `scripts/reglas/constantes.gd`.
3. **Lógica:** añádela en `scripts/reglas/aleaciones.gd` (enum + efecto). Respeta el máximo de 2 aleaciones distintas por tanque.
4. **Combate:** aplica el efecto en `scripts/combate/`.
5. **Arte:** añade el color a `assets/paleta.png` y a `docs/arte.md`, y crea el brillo para el reparto y el efecto en combate.
6. **Bots:** decide si los bots la valoran en el Taller.
7. **Documentación:** añádela a la tabla de aleaciones de `docs/reglamento.md`.
8. **Tests:** pide al agente `tester` que pruebe el efecto normal y el puro.
9. **Revisión:** pasa los agentes `guardian-reglas` y `director-arte`.
10. Haz un commit: `feat(aleacion): <nombre>`.
