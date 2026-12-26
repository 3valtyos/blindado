class_name Capas
extends RefCounted
# Capas de física de la guerra (máscaras de bits).
#   SUELO: la losa de la arena.
#   MUROS: lo que para tanques y balas y tapa la vista (muros, rocas, sacos...).
#   TANQUES: los tanques.
#   BAJOS: lo que para a los tanques pero deja pasar las balas (vallas, erizos).

const SUELO: int = 1
const MUROS: int = 2
const TANQUES: int = 4
const BAJOS: int = 8
