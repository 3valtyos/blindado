class_name ZonasEstrategia
extends RefCounted
# Zonas del tablero que enseña el mando de la batalla (sin nodos):
# - de_tiro(): hasta dónde llega el disparo de un tanque desde donde está;
# - peligro(): dónde te pueden disparar los enemigos en su próxima fase
#   (moviéndose primero), para pensar la jugada;
# - desde_donde(): las casillas a las que puede ir un tanque desde las que
#   tendría a alguien a tiro.


## casilla -> true si llega con la línea libre, false si está en su alcance
## pero algo la tapa (una roca o un muro).
static func de_tiro(batalla: BatallaEstrategia, id: int) -> Dictionary:
	var unidad := batalla.unidades[id]
	var vacio := MapaEstrategia.new("")
	var zona: Dictionary = {}
	for casilla in _todas():
		if casilla == unidad.casilla or not FuegoEstrategia.a_tiro(vacio, unidad, unidad.casilla, unidad.mira, casilla):
			continue
		zona[casilla] = FuegoEstrategia.a_tiro(batalla.mapa, unidad, unidad.casilla, unidad.mira, casilla)
	return zona


## Las casillas a las que algún enemigo de "lado" podría disparar en su
## próxima fase, desde donde está o desde donde pueda llegar. Con "solo",
## únicamente las de ese enemigo.
static func peligro(batalla: BatallaEstrategia, lado: int, solo: int = -1) -> Dictionary:
	var zona: Dictionary = {}
	for enemigo in batalla.vivas(1 - lado):
		if solo >= 0 and enemigo.id != solo:
			continue
		var origenes: Dictionary = {enemigo.casilla: [enemigo.mira]}
		# la mira solo cuenta para el Cazacarros; al llegar a una casilla puede
		# mirar a cualquier lado (depende del camino): se cuentan las 4
		var miras: Array = TableroEstrategia.DIRECCIONES if enemigo.es("cazacarros") else [enemigo.mira]
		for casilla: Vector2i in batalla.busqueda(enemigo)["coste"]:
			origenes[casilla] = miras
		for desde: Vector2i in origenes:
			for mira: Vector2i in origenes[desde]:
				for casilla in _todas():
					if not zona.has(casilla) and casilla != desde and FuegoEstrategia.a_tiro(batalla.mapa, enemigo, desde, mira, casilla):
						zona[casilla] = true
	return zona


static func _todas() -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	for y in Constantes.ESTRATEGIA_TABLERO:
		for x in Constantes.ESTRATEGIA_TABLERO:
			lista.append(Vector2i(x, y))
	return lista


## De las casillas a las que puede ir "id", desde cuáles tendría a algún
## enemigo a tiro (mirando hacia donde quedaría tras el camino).
static func desde_donde(batalla: BatallaEstrategia, id: int) -> Dictionary:
	var zona: Dictionary = {}
	var unidad := batalla.unidades[id]
	var busqueda := batalla.busqueda(unidad)
	for casilla: Vector2i in batalla.alcance(id):
		if not objetivos_desde(batalla, id, casilla, busqueda["previa"]).is_empty():
			zona[casilla] = true
	return zona


## Los enemigos que tendría a tiro tras moverse a "casilla".
static func objetivos_desde(batalla: BatallaEstrategia, id: int, casilla: Vector2i, previa: Dictionary = {}) -> Array[BatallaEstrategia.Unidad]:
	var unidad := batalla.unidades[id]
	if previa.is_empty():
		previa = batalla.busqueda(unidad)["previa"]
	var camino := CaminosEstrategia.recorrido(previa, unidad.casilla, casilla)
	var antes: Vector2i = camino[-2] if camino.size() >= 2 else unidad.casilla
	var paso := casilla - antes
	var mira := Vector2i(signi(paso.x), signi(paso.y)) if paso != Vector2i.ZERO else unidad.mira
	return FuegoEstrategia.objetivos(batalla, unidad, casilla, mira)
