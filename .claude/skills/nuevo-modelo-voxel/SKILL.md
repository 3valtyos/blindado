---
name: nuevo-modelo-voxel
description: Integra en Godot un modelo voxel nuevo de BLINDADO (módulo de tanque, muro, roca o caja de suministros) exportado desde MagicaVoxel. Úsalo cuando se añada o sustituya un modelo.
---

# Integrar un modelo voxel

1. Comprueba que existen el `.vox` en `assets/voxel/` y el `.obj` en `assets/modelos/`, y que se llaman `<modulo>_<variante>`.
2. Importa el `.obj` en Godot y comprueba que la escala es 1 voxel = 1/8 de unidad y que el pivote está en el centro de la base.
3. Asigna el material común de voxels (toon + contorno). No crees un material nuevo por modelo.
4. Si es un módulo del tanque, regístralo en la tabla de variantes que usa `scripts/combate/tanque.gd` (casco S/M/L, cañón por grosor, orugas por velocidad).
5. Si sustituye un asset de Kenney, borra la referencia antigua.
6. Pasa el agente `director-arte` y revisa su checklist.
7. Haz un commit: `art: <modulo>_<variante>`.
