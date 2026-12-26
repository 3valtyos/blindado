class_name BotBatallaEstrategia
extends RefCounted
# El rival en la batalla por turnos del Modo Estrategia. Sin azar: en su fase
# prueba, para cada tanque, disparar desde donde está o desde cada casilla a
# la que puede ir (y después moverse a un sitio más seguro), y hace primero
# la mejor jugada de todas. Puntúa el daño (más si remata), resta el que le
# podrían hacer en esa casilla y, si no tiene a quién disparar, se acerca.
# Lógica pura: también la usan los tests y el simulador de equilibrio.

const PREMIO_BAJA: float = 40.0  ## puntos extra por rematar a un tanque
const PESO_ACERCARSE: float = 3.0  ## puntos por casilla más cerca del enemigo

## Cuánto le importa quedar expuesto (0: nada, 1: mucho).
var prudencia: float = 0.25


func _init(p_prudencia: float = 0.25) -> void:
	prudencia = p_prudencia


## Juega la fase entera del lado que toca.
## Si tiene la iniciativa, ¿cede el primer turno? Sí: en las simulaciones
## empezar es una desventaja (docs/informe_equilibrio_estrategia.md).
func ceder_iniciativa() -> bool:
	return true


func jugar_fase(batalla: BatallaEstrategia) -> void:
	var lado := batalla.fase
	var seguridad: int = 0
	while batalla.ganador == BatallaEstrategia.EN_JUEGO and batalla.fase == lado and seguridad < 32:
		seguridad += 1
		var jugada := mejor_jugada(batalla)
		if jugada.is_empty():
			batalla.terminar_fase()
			return
		ejecutar(batalla, jugada)


## Juega la batalla entera (los dos lados con este bot). Devuelve el ganador.
func simular(batalla: BatallaEstrategia) -> int:
	while batalla.ganador == BatallaEstrategia.EN_JUEGO:
		jugar_fase(batalla)
	return batalla.ganador


## La mejor jugada del lado que toca: {unidad, mover (casilla o null),
## disparo: {a} o {objeto}, despues: casilla a la que ir tras disparar} o {}.
func mejor_jugada(batalla: BatallaEstrategia) -> Dictionary:
	var mejor: Dictionary = {}
	var mejor_puntos: float = -INF
	for unidad in batalla.activas():
		var jugada := _mejor_de(batalla, unidad)
		if not jugada.is_empty() and jugada["puntos"] > mejor_puntos:
			mejor = jugada
			mejor_puntos = jugada["puntos"]
	return mejor


func ejecutar(batalla: BatallaEstrategia, jugada: Dictionary) -> void:
	var id: int = jugada["unidad"]
	if jugada.get("mover") != null:
		batalla.mover(id, jugada["mover"])
	if batalla.unidades[id].viva() and jugada.has("disparo") and batalla.puede_disparar(id):
		_disparar(batalla, id, jugada["disparo"])
	if batalla.unidades[id].viva() and jugada.get("despues") != null and batalla.puede_mover(id):
		batalla.mover(id, jugada["despues"])
	batalla.terminar(id)


func _disparar(batalla: BatallaEstrategia, id: int, disparo: Dictionary) -> void:
	if disparo.has("a"):
		batalla.disparar(id, disparo["a"])
	else:
		batalla.disparar_objeto(id, disparo["objeto"])


func _mejor_de(batalla: BatallaEstrategia, unidad: BatallaEstrategia.Unidad) -> Dictionary:
	var puede_disparar := batalla.puede_disparar(unidad.id)
	var busqueda := batalla.busqueda(unidad) if batalla.puede_mover(unidad.id) else {"coste": {}, "previa": {}}
	var sitios: Array = busqueda["coste"].keys()
	var mejor: Dictionary = {}
	# quedarse (y quizá disparar y después ir a un sitio más seguro)
	var aqui := _mejor_disparo(batalla, unidad, unidad.casilla, unidad.mira) if puede_disparar else {}
	if not aqui.is_empty():
		var despues: Variant = null
		var puntos_despues: float = _puntos_sitio(batalla, unidad, unidad.casilla)
		for sitio: Vector2i in sitios:
			var p := _puntos_sitio(batalla, unidad, sitio)
			if p > puntos_despues:
				puntos_despues = p
				despues = sitio
		mejor = {"unidad": unidad.id, "mover": null, "disparo": aqui["disparo"], "despues": despues, "puntos": aqui["puntos"] + puntos_despues}
	# ir a otra casilla y disparar desde allí (o solo acercarse)
	for sitio: Vector2i in sitios:
		var mira := _mira_al_llegar(busqueda["previa"], unidad.casilla, sitio)
		var puntos := _puntos_sitio(batalla, unidad, sitio)
		var jugada := {"unidad": unidad.id, "mover": sitio, "puntos": puntos}
		if puede_disparar:
			var desde_alli := _mejor_disparo(batalla, unidad, sitio, mira)
			if not desde_alli.is_empty():
				jugada["disparo"] = desde_alli["disparo"]
				jugada["puntos"] = puntos + desde_alli["puntos"]
		if mejor.is_empty() or jugada["puntos"] > mejor["puntos"]:
			mejor = jugada
	# quedarse quieto sin disparar solo si nada mejora el sitio
	if mejor.is_empty() or (not mejor.has("disparo") and mejor["puntos"] <= _puntos_sitio(batalla, unidad, unidad.casilla)):
		return {}
	return mejor


## El mejor disparo desde "desde": {disparo, puntos} o {}.
func _mejor_disparo(batalla: BatallaEstrategia, unidad: BatallaEstrategia.Unidad, desde: Vector2i, mira: Vector2i) -> Dictionary:
	var mejor: Dictionary = {}
	for enemigo in FuegoEstrategia.objetivos(batalla, unidad, desde, mira):
		var danos: Dictionary = {}
		for impacto in FuegoEstrategia.impactos(batalla, unidad, desde, enemigo):
			danos[impacto["a"]] = impacto["dano"]
		var puntos := _valorar(batalla, unidad.lado, danos)
		if mejor.is_empty() or puntos > mejor["puntos"]:
			mejor = {"disparo": {"a": enemigo.id}, "puntos": puntos}
	for casilla in FuegoEstrategia.objetos(batalla, unidad, desde, mira):
		var danos: Dictionary = {}
		match batalla.mapa.tipo(casilla):
			"bidon":
				danos = FuegoEstrategia.impactos_bidon(batalla, casilla)
			"bloque":
				danos = FuegoEstrategia.impactos_bloque(batalla, desde, casilla)
			_:
				continue  # los muros solo estorban: se rodean
		var puntos := _valorar(batalla, unidad.lado, danos)
		if puntos > 0.0 and (mejor.is_empty() or puntos > mejor["puntos"]):
			mejor = {"disparo": {"objeto": casilla}, "puntos": puntos}
	return mejor


## Daño a enemigos (con premio si los remata) menos daño a los propios.
func _valorar(batalla: BatallaEstrategia, lado: int, danos: Dictionary) -> float:
	var puntos: float = 0.0
	for id: int in danos:
		var herido := batalla.unidades[id]
		var signo: float = 1.0 if herido.lado != lado else -1.5
		var real: int = mini(danos[id], herido.vida)
		puntos += signo * real
		if danos[id] >= herido.vida:
			puntos += signo * PREMIO_BAJA
	return puntos


## Lo bueno que es estar en "sitio": cerca del enemigo, pero sin que muchos
## puedan llegar a dispararle allí (y mejor tras una cobertura).
func _puntos_sitio(batalla: BatallaEstrategia, unidad: BatallaEstrategia.Unidad, sitio: Vector2i) -> float:
	var cercano: int = 999
	var peligro: float = 0.0
	for enemigo in batalla.vivas(1 - unidad.lado):
		var distancia := TableroEstrategia.distancia(sitio, enemigo.casilla)
		cercano = mini(cercano, distancia)
		if distancia <= enemigo.movimiento() + enemigo.dato("alcance"):
			var dano: float = enemigo.dato("dano")
			if FuegoEstrategia.tras_cobertura(batalla.mapa, sitio, enemigo.casilla):
				dano *= Constantes.ESTRATEGIA_COBERTURA_DANO
			if batalla.mapa.tipo(sitio) == "ruina":
				dano *= Constantes.ESTRATEGIA_RUINA_DANO
			peligro += dano
	var alcance_propio: int = unidad.dato("alcance")
	# lo ideal es quedar a su alcance, no más cerca de lo necesario
	var acercarse: float = -PESO_ACERCARSE * maxi(0, cercano - alcance_propio)
	return acercarse - prudencia * peligro


static func _mira_al_llegar(previa: Dictionary, desde: Vector2i, sitio: Vector2i) -> Vector2i:
	var anterior: Vector2i = previa.get(sitio, desde)
	return sitio - anterior
