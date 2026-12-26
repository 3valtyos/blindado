class_name CaminosEstrategia
extends RefCounted
# Caminos por el tablero (Dijkstra: obstáculos que no se pasan, barro que
# cuesta el doble, rampas que se saltan gratis y casillas ocupadas). Siempre igual para la misma entrada.


## Hasta dónde llega un tanque con "presupuesto" puntos de movimiento:
## {"coste": casilla -> lo que cuesta llegar, "previa": casilla -> de dónde se
## viene}. Puede pasar por "pasables" (sus aliados) pero no parar en ellas, y
## nunca por "bloqueadas" (los enemigos). "desde" no está en "coste".
static func alcance(mapa: MapaEstrategia, desde: Vector2i, presupuesto: int, bloqueadas: Dictionary, pasables: Dictionary) -> Dictionary:
	var coste: Dictionary = {desde: 0}
	var previa: Dictionary = {}
	var abiertas: Array[Vector2i] = [desde]
	while not abiertas.is_empty():
		var i_min: int = 0
		for i in abiertas.size():
			if coste[abiertas[i]] < coste[abiertas[i_min]]:
				i_min = i
		var actual: Vector2i = abiertas.pop_at(i_min)
		for direccion in TableroEstrategia.DIRECCIONES:
			var siguiente := actual + direccion
			if mapa.tipo(siguiente) == "rampa":
				siguiente += direccion  # salta la rampa y cae detrás
			if not mapa.se_puede_pisar(siguiente) or bloqueadas.has(siguiente):
				continue
			var nuevo: int = coste[actual] + mapa.coste(siguiente)
			if nuevo > presupuesto:
				continue
			if not coste.has(siguiente) or nuevo < coste[siguiente]:
				coste[siguiente] = nuevo
				previa[siguiente] = actual
				if not abiertas.has(siguiente):
					abiertas.append(siguiente)
	coste.erase(desde)
	for casilla: Vector2i in pasables:
		coste.erase(casilla)
	return {"coste": coste, "previa": previa}


## Las casillas a recorrer (sin "desde") hasta "hasta", con la "previa" de
## alcance().
static func recorrido(previa: Dictionary, desde: Vector2i, hasta: Vector2i) -> Array[Vector2i]:
	var camino_hecho: Array[Vector2i] = []
	var paso := hasta
	while paso != desde and previa.has(paso):
		camino_hecho.push_front(paso)
		paso = previa[paso]
	return camino_hecho
