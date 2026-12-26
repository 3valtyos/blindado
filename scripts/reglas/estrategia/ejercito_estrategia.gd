class_name EjercitoEstrategia
extends RefCounted
# El peso del ejército desplegado, como el "Juego" del Mus: 31 exactas es el
# despliegue perfecto; por encima, ejército pesado; por debajo, ligero.

enum Categoria { LIGERO, PERFECTO, PESADO }


static func peso(tanques: Array[TanqueEstrategia]) -> int:
	var total: int = 0
	for tanque in tanques:
		total += tanque.peso
	return total


static func categoria(peso_total: int) -> Categoria:
	if peso_total == Constantes.PESO_PERFECTO:
		return Categoria.PERFECTO
	return Categoria.PESADO if peso_total > Constantes.PESO_PERFECTO else Categoria.LIGERO


## Multiplicador de vida de todos sus tanques: +10 % con 31 exactas, +25 %
## si es ligero (compensa sus tanques flojos) y -10 % si es pesado.
static func multiplicador_vida(peso_total: int) -> float:
	match categoria(peso_total):
		Categoria.PERFECTO:
			return Constantes.ESTRATEGIA_BONUS_VIDA_31
		Categoria.LIGERO:
			return Constantes.ESTRATEGIA_VIDA_LIGERO
	return Constantes.ESTRATEGIA_VIDA_PESADO


## Qué ejército juega su fase primero: más alto, antes (ligero > 31 > pesado).
static func iniciativa(peso_total: int) -> int:
	match categoria(peso_total):
		Categoria.LIGERO:
			return 2
		Categoria.PERFECTO:
			return 1
	return 0
