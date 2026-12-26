class_name Aleaciones
extends RefCounted
# Reglas de las aleaciones (docs/reglamento.md: "Aleaciones" y "Forja"), sin
# nodos. Una aleación va pegada a una pieza y nunca cambia su Nivel ni su
# Peso. Varias piezas con la misma aleación la acumulan (×1, ×2, ×3, ×4).
# Un tanque tiene como máximo 2 aleaciones distintas activas.


static func nombres() -> Array[String]:
	var lista: Array[String] = []
	lista.assign(Constantes.ALEACIONES.keys())
	return lista


## nombre -> cuántas piezas la llevan (todas, activas o no).
static func contar(piezas: Array[Pieza]) -> Dictionary:
	var cuenta: Dictionary = {}
	for pieza in piezas:
		if pieza.aleacion != "":
			cuenta[pieza.aleacion] = cuenta.get(pieza.aleacion, 0) + 1
	return cuenta


## nombre -> piezas, solo de las que actúan en la guerra. Si hay más de 2
## distintas (puede pasar con piezas de la caja), actúan las 2 con más
## piezas; a igualdad, la que aparece antes.
static func activas(piezas: Array[Pieza]) -> Dictionary:
	var cuenta := contar(piezas)
	if cuenta.size() <= Constantes.ALEACIONES_MAXIMO_DISTINTAS:
		return cuenta
	var orden: Array[String] = []
	for pieza in piezas:
		if pieza.aleacion != "" and not orden.has(pieza.aleacion):
			orden.append(pieza.aleacion)
	var indices: Array[int] = []
	for i in orden.size():
		indices.append(i)
	indices.sort_custom(func(a: int, b: int) -> bool:
		var ca: int = cuenta[orden[a]]
		var cb: int = cuenta[orden[b]]
		return ca > cb or (ca == cb and a < b))
	var resultado: Dictionary = {}
	for i in indices.slice(0, Constantes.ALEACIONES_MAXIMO_DISTINTAS):
		resultado[orden[i]] = cuenta[orden[i]]
	return resultado


## ¿Puede la pieza de esa posición recibir esa aleación?
## - Si el tanque ya tiene 2 distintas, solo puede ser una de esas dos.
## - Solo se sustituye la aleación de una pieza cuando no queda ninguna libre.
static func puede_recibir(piezas: Array[Pieza], posicion: int, nombre: String) -> bool:
	if not Constantes.ALEACIONES.has(nombre) or posicion < 0 or posicion >= piezas.size():
		return false
	if piezas[posicion].aleacion == nombre:
		return false
	var tiene := contar(piezas)
	if tiene.size() >= Constantes.ALEACIONES_MAXIMO_DISTINTAS and not tiene.has(nombre):
		return false
	if piezas[posicion].aleacion != "":
		for pieza in piezas:
			if pieza.aleacion == "":
				return false
	return true


static func posiciones_validas(piezas: Array[Pieza], nombre: String) -> Array[int]:
	var posiciones: Array[int] = []
	for i in piezas.size():
		if puede_recibir(piezas, i, nombre):
			posiciones.append(i)
	return posiciones


## Las aleaciones que se le ofrecen a un tanque en la Forja: solo las que
## puede recibir alguna de sus piezas, sin repetir.
static func ofertas(piezas: Array[Pieza], rng: RandomNumberGenerator, cantidad: int = Constantes.FORJA_OFERTAS) -> Array[String]:
	var tiene := contar(piezas)
	var candidatas: Array[String] = []
	for nombre in nombres():
		if Constantes.ALEACIONES_SIN_ACUMULAR.has(nombre) and tiene.has(nombre):
			continue
		if not posiciones_validas(piezas, nombre).is_empty():
			candidatas.append(nombre)
	# barajado propio (con el rng recibido) para que sea reproducible
	for i in range(candidatas.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var temporal: String = candidatas[i]
		candidatas[i] = candidatas[j]
		candidatas[j] = temporal
	return candidatas.slice(0, cantidad)


## Para la bolsa: aleación con la que sale una pieza de la caja (o vacío).
static func sortear_para_caja(rng: RandomNumberGenerator) -> String:
	if rng.randf() >= Constantes.ALEACION_PROBABILIDAD_CAJA:
		return ""
	var lista := nombres()
	return lista[rng.randi_range(0, lista.size() - 1)]
