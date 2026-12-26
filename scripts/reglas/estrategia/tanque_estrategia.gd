class_name TanqueEstrategia
extends RefCounted
# Un tanque de la mano en el Modo Estrategia. Ocupa el lugar de un Nivel del
# Mus: su Nivel y su Peso son los de esa carta y no cambian nunca.

var nivel: int
var peso: int
var tipo: String


func _init(p_nivel: int) -> void:
	assert(p_nivel >= 1 and p_nivel <= Constantes.ESTRATEGIA_TIPOS.size(), "Nivel fuera de rango")
	nivel = p_nivel
	peso = Constantes.NIVELES_PESOS[p_nivel - 1]
	tipo = Constantes.ESTRATEGIA_TIPOS[p_nivel - 1]["id"]


## Vida, daño, alcance... de su tipo (constantes, sin copiar).
func datos() -> Dictionary:
	return Constantes.ESTRATEGIA_TIPOS[nivel - 1]


func nombre() -> String:
	return datos()["nombre"]


## Explorador y Pesado son los "Maestros" (8 de cada en la bolsa).
func es_maestro() -> bool:
	return Constantes.NIVELES_CANTIDADES[nivel - 1] == 8
