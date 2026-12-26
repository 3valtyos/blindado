class_name FuegoEstrategia
extends RefCounted
# A quién puede disparar un tanque y cuánto daño hace (sin azar: se puede
# prever exacto antes de disparar). Todo se pregunta "desde" una casilla y
# "mirando" a un lado, para que el bot pueda probar sitios a los que aún no
# ha ido. Lo usa BatallaEstrategia; las reglas, en docs/modo_estrategia.md.

## Las 8 casillas de alrededor (la explosión de un bidón también llega en diagonal).
const ALREDEDOR: Array[Vector2i] = [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1), Vector2i(-1, 0),
	Vector2i(1, 0), Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]


## Por qué lado recibe el impacto un tanque en "casilla" mirando a "mira"
## si le disparan desde "desde". En diagonal exacta, el lado más favorable.
static func lado_del_impacto(casilla: Vector2i, mira: Vector2i, desde: Vector2i) -> String:
	var d := desde - casilla
	var posibles: Array[Vector2i] = []
	if absi(d.x) >= absi(d.y) and d.x != 0:
		posibles.append(Vector2i(signi(d.x), 0))
	if absi(d.y) >= absi(d.x) and d.y != 0:
		posibles.append(Vector2i(0, signi(d.y)))
	var resultado := "espalda"
	for direccion in posibles:
		if direccion == mira:
			return "frente"
		if direccion != -mira:
			resultado = "lado"
	return resultado


## ¿Llega el disparo de "unidad" (en "desde", mirando a "mira") a "a"?
static func a_tiro(mapa: MapaEstrategia, unidad: BatallaEstrategia.Unidad, desde: Vector2i, mira: Vector2i, a: Vector2i) -> bool:
	var d := TableroEstrategia.distancia(desde, a)
	if d < unidad.dato("alcance_min") or d > unidad.dato("alcance"):
		return false
	if unidad.es("francotirador") and desde.x != a.x and desde.y != a.y:
		return false
	if unidad.es("cazacarros") and lado_del_impacto(desde, mira, a) != "frente":
		return false
	return unidad.es("mortero") or mapa.linea_libre(desde, a)


## Los enemigos a los que puede disparar. Si hay un Pesado a tiro y a 2
## casillas o menos, provoca: solo se le puede disparar a él (o a ellos).
static func objetivos(batalla: BatallaEstrategia, unidad: BatallaEstrategia.Unidad, desde: Vector2i, mira: Vector2i) -> Array[BatallaEstrategia.Unidad]:
	var lista: Array[BatallaEstrategia.Unidad] = []
	for enemigo in batalla.vivas(1 - unidad.lado):
		if a_tiro(batalla.mapa, unidad, desde, mira, enemigo.casilla):
			lista.append(enemigo)
	var provocan := lista.filter(
		func(e: BatallaEstrategia.Unidad) -> bool:
			return e.es("pesado") and TableroEstrategia.distancia(desde, e.casilla) <= Constantes.ESTRATEGIA_PESADO_PROVOCA
	)
	if not provocan.is_empty():
		lista.assign(provocan)
	return lista


## Muros y bidones a tiro (ninguno si un Pesado le está provocando).
static func objetos(batalla: BatallaEstrategia, unidad: BatallaEstrategia.Unidad, desde: Vector2i, mira: Vector2i) -> Array[Vector2i]:
	var lista: Array[Vector2i] = []
	for enemigo in objetivos(batalla, unidad, desde, mira):
		if enemigo.es("pesado") and TableroEstrategia.distancia(desde, enemigo.casilla) <= Constantes.ESTRATEGIA_PESADO_PROVOCA:
			return lista
	for casilla: Vector2i in batalla.mapa.casillas():
		if not batalla.mapa.se_puede_disparar(casilla) or not a_tiro(batalla.mapa, unidad, desde, mira, casilla):
			continue
		if unidad.es("mortero") and batalla.mapa.tipo(casilla) == "bloque":
			continue  # cae de arriba: no empuja
		lista.append(casilla)
	return lista


## Hacia dónde sale un bloque al dispararle desde "desde": por el eje en que
## más se separan (en diagonal exacta, por las filas).
static func empuje(desde: Vector2i, bloque: Vector2i) -> Vector2i:
	var d := bloque - desde
	if absi(d.x) > absi(d.y):
		return Vector2i(signi(d.x), 0)
	return Vector2i(0, signi(d.y))


## Lo que pasa al empujar el bloque: {"hasta": casilla a la que va (o la
## suya si no se mueve), "choque": id del tanque contra el que choca o -1,
## "bidon": casilla del bidón contra el que choca o (-1, -1)}.
static func efecto_bloque(batalla: BatallaEstrategia, desde: Vector2i, bloque: Vector2i) -> Dictionary:
	var destino := bloque + empuje(desde, bloque)
	var efecto: Dictionary = {"hasta": bloque, "choque": -1, "bidon": Vector2i(-1, -1)}
	for unidad in batalla.vivas(-1):
		if unidad.casilla == destino:
			efecto["choque"] = unidad.id
			return efecto
	if batalla.mapa.tipo(destino) == "bidon":
		efecto["bidon"] = destino
	elif batalla.mapa.se_puede_pisar(destino):
		efecto["hasta"] = destino
	return efecto


## Daño que haría empujar el bloque: id -> daño.
static func impactos_bloque(batalla: BatallaEstrategia, desde: Vector2i, bloque: Vector2i) -> Dictionary:
	var efecto := efecto_bloque(batalla, desde, bloque)
	if efecto["choque"] >= 0:
		return {efecto["choque"]: Constantes.ESTRATEGIA_BLOQUE_CHOQUE}
	if efecto["bidon"] != Vector2i(-1, -1):
		return impactos_bidon(batalla, efecto["bidon"])
	return {}


## Lo que haría el disparo a un tanque: [{a, dano, lado}]. El Mortero cae de
## arriba (siempre de lado, sin cobertura) y salpica a los aliados pegados al
## objetivo con la mitad.
static func impactos(batalla: BatallaEstrategia, unidad: BatallaEstrategia.Unidad, desde: Vector2i, objetivo: BatallaEstrategia.Unidad) -> Array[Dictionary]:
	var base: float = unidad.dato("dano") * (1.0 + unidad.bonus_dano)
	var lista: Array[Dictionary] = []
	if unidad.es("mortero"):
		lista.append({"a": objetivo.id, "dano": _final(batalla, base * Constantes.ESTRATEGIA_DANO_LADO, objetivo), "lado": "lado"})
		for vecino in batalla.vecinos(objetivo):
			lista.append({"a": vecino.id, "dano": _final(batalla, base * Constantes.ESTRATEGIA_MORTERO_VECINAS, vecino), "lado": "area"})
		return lista
	var lado := lado_del_impacto(objetivo.casilla, objetivo.mira, desde)
	var multiplicador: float = {
		"frente": Constantes.ESTRATEGIA_DANO_FRENTE,
		"lado": Constantes.ESTRATEGIA_DANO_LADO,
		"espalda": Constantes.ESTRATEGIA_DANO_ESPALDA,
	}[lado]
	if lado == "espalda" and unidad.es("explorador"):
		multiplicador *= Constantes.ESTRATEGIA_EXPLORADOR_ESPALDA
	if tras_cobertura(batalla.mapa, objetivo.casilla, desde):
		multiplicador *= Constantes.ESTRATEGIA_COBERTURA_DANO
		lado = "cobertura"
	lista.append({"a": objetivo.id, "dano": _final(batalla, base * multiplicador, objetivo), "lado": lado})
	return lista


## ¿Tiene "casilla" una cobertura pegada por el lado del que viene el disparo?
static func tras_cobertura(mapa: MapaEstrategia, casilla: Vector2i, desde: Vector2i) -> bool:
	var d := desde - casilla
	for direccion in TableroEstrategia.DIRECCIONES:
		if mapa.tipo(casilla + direccion) != "cobertura":
			continue
		if direccion.x != 0 and signi(d.x) == direccion.x and absi(d.x) >= absi(d.y):
			return true
		if direccion.y != 0 and signi(d.y) == direccion.y and absi(d.y) >= absi(d.x):
			return true
	return false


## Daño a un muro: el del tanque, sin más.
static func dano_a_muro(unidad: BatallaEstrategia.Unidad) -> int:
	return roundi(unidad.dato("dano") * (1.0 + unidad.bonus_dano))


## Los bidones que explotan si estalla el de "casilla" (en cadena, por orden).
static func cadena_bidones(mapa: MapaEstrategia, casilla: Vector2i) -> Array[Vector2i]:
	var cadena: Array[Vector2i] = [casilla]
	var i: int = 0
	while i < cadena.size():
		for d in ALREDEDOR:
			var otra := cadena[i] + d
			if mapa.tipo(otra) == "bidon" and not cadena.has(otra):
				cadena.append(otra)
		i += 1
	return cadena


## Lo que recibe cada tanque si estalla el bidón de "casilla": id -> daño.
static func impactos_bidon(batalla: BatallaEstrategia, casilla: Vector2i) -> Dictionary:
	var danos: Dictionary = {}
	for bidon in cadena_bidones(batalla.mapa, casilla):
		for unidad in batalla.vivas(-1):
			if absi(unidad.casilla.x - bidon.x) <= 1 and absi(unidad.casilla.y - bidon.y) <= 1:
				danos[unidad.id] = danos.get(unidad.id, 0) + Constantes.ESTRATEGIA_BIDON_DANO
	return danos


## Lo que de verdad recibe el herido: la mitad dentro de una ruina.
static func _final(batalla: BatallaEstrategia, dano: float, herido: BatallaEstrategia.Unidad) -> int:
	if batalla.mapa.tipo(herido.casilla) == "ruina":
		dano *= Constantes.ESTRATEGIA_RUINA_DANO
	return roundi(dano)
