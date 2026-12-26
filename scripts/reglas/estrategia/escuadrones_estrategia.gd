class_name EscuadronesEstrategia
extends RefCounted
# Escuadrones: tanques iguales en casillas vecinas (horizontal o vertical),
# como las parejas del Mus. Se cuentan al empezar la batalla.
# - Pareja (2 iguales vecinos, el Par): +15 % de daño;
# - Trío o más (3 o 4 iguales unidos, las Medias): +15 % de daño y de vida;
# - Duples (dos parejas, o 4 iguales unidos): además actúan primero en los
#   empates;
# - de Maestros (Exploradores o Pesados): su ventaja es doble.


## Por cada colocación (mismo orden), su bonus: {"dano": +x, "vida": +x,
## "grupo": tamaño}. Y "duples" en la clave especial -1.
static func calcular(colocaciones: Array[ColocacionEstrategia]) -> Dictionary:
	var resultado: Dictionary = {}
	var visto: Dictionary = {}
	var parejas: int = 0
	for i in colocaciones.size():
		resultado[i] = {"dano": 0.0, "vida": 0.0, "grupo": 1}
	for i in colocaciones.size():
		if visto.has(i):
			continue
		var grupo := _grupo(colocaciones, i)
		for j in grupo:
			visto[j] = true
		if grupo.size() < 2:
			continue
		var multiplica: float = Constantes.ESTRATEGIA_MAESTROS_MULTIPLICA if colocaciones[i].tanque.es_maestro() else 1.0
		var dano: float = Constantes.ESTRATEGIA_PAREJA_DANO if grupo.size() == 2 else Constantes.ESTRATEGIA_TRIO_DANO
		var vida: float = 0.0 if grupo.size() == 2 else Constantes.ESTRATEGIA_TRIO_VIDA
		for j in grupo:
			resultado[j] = {"dano": dano * multiplica, "vida": vida * multiplica, "grupo": grupo.size()}
		parejas += 2 if grupo.size() >= 4 else (1 if grupo.size() == 2 else 0)
	resultado[-1] = parejas >= 2
	return resultado


static func _grupo(colocaciones: Array[ColocacionEstrategia], inicio: int) -> Array[int]:
	var grupo: Array[int] = [inicio]
	var pendientes: Array[int] = [inicio]
	while not pendientes.is_empty():
		var actual: int = pendientes.pop_back()
		for j in colocaciones.size():
			if grupo.has(j) or colocaciones[j].tanque.tipo != colocaciones[inicio].tanque.tipo:
				continue
			if TableroEstrategia.distancia(colocaciones[j].casilla, colocaciones[actual].casilla) == 1:
				grupo.append(j)
				pendientes.append(j)
	return grupo
