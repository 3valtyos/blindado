class_name ResumenBatalla
extends RefCounted
# «La clave de la batalla» (docs/ideas_diversion.md, idea 2): a partir del
# registro de una batalla ya simulada, quién fue el mejor (MVP), por cuánto se
# ganó y cuál fue la jugada que la decidió. Solo lee: no cambia la batalla.
#
# - Daño y bajas: el daño de una mina cuenta para el Lanzaminas de su lado
#   (el de menor id, si hay varios); una baja, para quien dio el último golpe.
# - MVP: del lado ganador (de los dos si hay empate), quien más daño hizo; en
#   empate, más bajas y después el id más bajo.
# - Margen: vida total que le queda al ganador menos la del perdedor.
# - Jugada clave: la caída del tanque del perdedor con más vida máxima (la
#   primera, si hay varios); si no cayó ninguno, el golpe más grande.


## { mvp, dano: Array[int], bajas: Array[int], margen, clave: {turno, victima, verdugo} }
static func de(batalla: BatallaEstrategia) -> Dictionary:
	var total: int = batalla.unidades.size()
	var dano: Array[int] = []
	var bajas: Array[int] = []
	dano.resize(total)
	bajas.resize(total)
	dano.fill(0)
	bajas.fill(0)
	var ultimo_golpe: Dictionary = {}  ## herido -> quien le dio por última vez
	var mayor_golpe: Dictionary = {}
	var caidas: Array[Dictionary] = []
	for evento in batalla.registro:
		match evento["tipo"]:
			"disparo":
				var autor := _autor(batalla, evento)
				if autor >= 0:
					dano[autor] += int(evento["dano"])
				ultimo_golpe[evento["a"]] = autor
				if mayor_golpe.is_empty() or int(evento["dano"]) > int(mayor_golpe["dano"]):
					mayor_golpe = {"turno": evento["turno"], "victima": evento["a"], "verdugo": autor, "dano": evento["dano"]}
			"destruido":
				var verdugo: int = ultimo_golpe.get(evento["unidad"], -1)
				if verdugo >= 0:
					bajas[verdugo] += 1
				caidas.append({"turno": evento["turno"], "victima": evento["unidad"], "verdugo": verdugo})
	var ganador: int = batalla.ganador
	var perdedor: int = 1 - ganador if ganador != BatallaEstrategia.EMPATE else -1
	var margen: int = 0
	if perdedor >= 0:
		margen = batalla.vida_total(ganador) - batalla.vida_total(perdedor)
	return {
		"mvp": _mvp(batalla, dano, bajas, ganador),
		"dano": dano,
		"bajas": bajas,
		"margen": margen,
		"clave": _clave(batalla, caidas, perdedor, mayor_golpe),
	}


## Quién hizo ese daño: el tirador o, si fue una mina, el Lanzaminas de su lado.
static func _autor(batalla: BatallaEstrategia, evento: Dictionary) -> int:
	if evento["de"] >= 0:
		return evento["de"]
	var lado_mina: int = 1 - batalla.unidades[evento["a"]].lado
	for unidad in batalla.unidades:
		if unidad.lado == lado_mina and unidad.es("lanzaminas"):
			return unidad.id
	return -1


static func _mvp(batalla: BatallaEstrategia, dano: Array[int], bajas: Array[int], ganador: int) -> int:
	var mejor: int = -1
	for unidad in batalla.unidades:
		if ganador != BatallaEstrategia.EMPATE and unidad.lado != ganador:
			continue
		var i: int = unidad.id
		if mejor < 0 or dano[i] > dano[mejor] or (dano[i] == dano[mejor] and bajas[i] > bajas[mejor]):
			mejor = i
	return mejor


static func _clave(batalla: BatallaEstrategia, caidas: Array[Dictionary], perdedor: int, mayor_golpe: Dictionary) -> Dictionary:
	var elegida: Dictionary = {}
	for caida in caidas:
		var victima: BatallaEstrategia.Unidad = batalla.unidades[caida["victima"]]
		if perdedor >= 0 and victima.lado != perdedor:
			continue
		if elegida.is_empty() or victima.vida_maxima > batalla.unidades[elegida["victima"]].vida_maxima:
			elegida = caida
	if elegida.is_empty() and not mayor_golpe.is_empty():
		elegida = {"turno": mayor_golpe["turno"], "victima": mayor_golpe["victima"], "verdugo": mayor_golpe["verdugo"]}
	return elegida
