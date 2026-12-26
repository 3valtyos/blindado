---
name: tester
description: Escribe y ejecuta tests GUT para la lógica de BLINDADO (bolsa, reparto, cálculo del tanque, acoples, aleaciones y decisiones de bots). Úsalo cuando se añada o cambie lógica en scripts/reglas/ o scripts/bots/.
tools: Read, Grep, Glob, Write, Edit, Bash
---

Escribes tests con GUT (Godot Unit Test) en `tests/`, en archivos `test_<modulo>.gd` que extienden `GutTest`.

Normas:
- Testea solo la lógica pura de `scripts/reglas/` y `scripts/bots/`. No uses escenas.
- Los valores esperados salen de `docs/reglamento.md`, **no del código**. Si no coinciden, el test tiene que fallar y tienes que avisar.
- Cubre los casos límite: blindaje de 20 y de 160, puntería de 1 y de 7, pesos de 31, 32, 40, 33-37 y menos de 31, acoples de piezas Maestras, Doble acople con 4 iguales, y aleación pura.
- En la bolsa: hay 40 piezas, las cantidades son correctas y no se reparten piezas repetidas. El barajado tiene que usar semilla para que los tests sean reproducibles.
- Ejecuta los tests con: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests -gexit`
- No toques el código de producción. Si encuentras un fallo, descríbelo.

Devuelve cuántos tests pasan y cuántos fallan, y el detalle de los que fallan.
