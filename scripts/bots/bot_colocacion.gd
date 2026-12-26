class_name BotColocacion
extends RefCounted
# Cómo coloca un bot su ejército en el Modo Estrategia (docs/modo_estrategia.md).
# Lógica pura: la usan el bot del modo y el simulador de equilibrio
# (tools/estrategia/simular_balance.gd).
# - elegir(): qué 4 de su mano despliega (busca las 31 t; si no, el más fuerte);
# - colocar(): dónde y mirando a dónde, con un estilo:
#   "frente" o "listo": los de corto alcance delante, los de largo detrás,
#     centrados y mirando al rival;
#   "azar": casillas al azar, mirando al rival.

const COLUMNAS_DEL_CENTRO: Array[int] = [4, 5, 3, 6, 2, 7, 1, 8, 0, 9]

var _rng := RandomNumberGenerator.new()


func _init(semilla: int = -1) -> void:
	if semilla >= 0:
		_rng.seed = semilla
	else:
		_rng.randomize()


## Los 4 que despliega: si alguna combinación pesa 31 exactas, la mejor de
## esas; si no, la de más fuerza (vida × daño).
static func elegir(mano: Array[TanqueEstrategia]) -> Array[TanqueEstrategia]:
	var cuantos: int = mini(Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS, mano.size())
	var mejor: Array[TanqueEstrategia] = []
	var mejor_valor: float = -1.0
	for grupo in _combinaciones(mano, cuantos):
		var valor := _fuerza(grupo)
		if EjercitoEstrategia.peso(grupo) == Constantes.PESO_PERFECTO:
			valor += 1000000.0
		if valor > mejor_valor:
			mejor = grupo
			mejor_valor = valor
	return mejor


## Qué cambia en el Taller: nada si ya puede formar las 31 t; si no, los 2
## más flojos (vida × daño).
static func descartes_taller(mano: Array[TanqueEstrategia]) -> Array[TanqueEstrategia]:
	for grupo in _combinaciones(mano, mini(Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS, mano.size())):
		if EjercitoEstrategia.peso(grupo) == Constantes.PESO_PERFECTO:
			return []
	var ordenada := mano.duplicate()
	ordenada.sort_custom(func(a: TanqueEstrategia, b: TanqueEstrategia) -> bool: return _fuerza([a]) < _fuerza([b]))
	var descartes: Array[TanqueEstrategia] = []
	descartes.assign(ordenada.slice(0, Constantes.ESTRATEGIA_TALLER_MAXIMO))
	return descartes


## Se acabó el tiempo de colocar: completa hasta 4 con los más fuertes que no
## estén puestos, en las casillas libres del centro, de la fila de delante
## hacia atrás. Devuelve las colocaciones nuevas (sin órdenes: Avanzar).
static func completar(mano: Array[TanqueEstrategia], puestas: Array[ColocacionEstrategia], lado: int) -> Array[ColocacionEstrategia]:
	var ocupadas: Array[Vector2i] = []
	var usados: Array[TanqueEstrategia] = []
	for colocacion in puestas:
		ocupadas.append(colocacion.casilla)
		usados.append(colocacion.tanque)
	var libres := mano.filter(func(t: TanqueEstrategia) -> bool: return not t in usados)
	libres.sort_custom(func(a: TanqueEstrategia, b: TanqueEstrategia) -> bool: return _fuerza([a]) > _fuerza([b]))
	var nuevas: Array[ColocacionEstrategia] = []
	for tanque: TanqueEstrategia in libres:
		if puestas.size() + nuevas.size() >= Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS:
			break
		var sitio := _primera_libre(ocupadas, lado)
		ocupadas.append(sitio)
		nuevas.append(ColocacionEstrategia.new(tanque, sitio, TableroEstrategia.mira_inicial(lado)))
	return nuevas


static func _primera_libre(ocupadas: Array[Vector2i], lado: int) -> Vector2i:
	for profundidad in Constantes.ESTRATEGIA_FILAS_PROPIAS:
		for x in COLUMNAS_DEL_CENTRO:
			var casilla := Vector2i(x, fila(lado, profundidad))
			if not casilla in ocupadas:
				return casilla
	return Vector2i(-1, -1)


func colocar(tanques: Array[TanqueEstrategia], lado: int, estilo: String = "frente") -> Array[ColocacionEstrategia]:
	if estilo == "azar":
		return _al_azar(tanques, lado)
	return _en_frente(tanques, lado)


## Fila de su zona: 0 = la más cercana al rival, 2 = la del fondo.
static func fila(lado: int, profundidad: int) -> int:
	var primera: int = Constantes.ESTRATEGIA_FILAS_PROPIAS - 1
	if lado == 0:
		return primera - profundidad
	return Constantes.ESTRATEGIA_TABLERO - Constantes.ESTRATEGIA_FILAS_PROPIAS + profundidad


func _en_frente(tanques: Array[TanqueEstrategia], lado: int) -> Array[ColocacionEstrategia]:
	var colocaciones: Array[ColocacionEstrategia] = []
	var usadas_por_fila: Dictionary = {}
	var ordenados := tanques.duplicate()
	ordenados.sort_custom(func(a: TanqueEstrategia, b: TanqueEstrategia) -> bool: return a.datos()["vida"] > b.datos()["vida"])
	for tanque: TanqueEstrategia in ordenados:
		var alcance: int = tanque.datos()["alcance"]
		var profundidad: int = 0 if alcance <= 2 else (1 if alcance <= 4 else 2)
		var y := fila(lado, profundidad)
		var usadas: int = usadas_por_fila.get(y, 0)
		usadas_por_fila[y] = usadas + 1
		var casilla := Vector2i(COLUMNAS_DEL_CENTRO[usadas], y)
		colocaciones.append(ColocacionEstrategia.new(tanque, casilla, TableroEstrategia.mira_inicial(lado)))
	return colocaciones


func _al_azar(tanques: Array[TanqueEstrategia], lado: int) -> Array[ColocacionEstrategia]:
	var libres: Array[Vector2i] = []
	for y in Constantes.ESTRATEGIA_TABLERO:
		for x in Constantes.ESTRATEGIA_TABLERO:
			if TableroEstrategia.es_zona_propia(Vector2i(x, y), lado):
				libres.append(Vector2i(x, y))
	var colocaciones: Array[ColocacionEstrategia] = []
	for tanque in tanques:
		var casilla: Vector2i = libres.pop_at(_rng.randi_range(0, libres.size() - 1))
		colocaciones.append(ColocacionEstrategia.new(tanque, casilla, TableroEstrategia.mira_inicial(lado)))
	return colocaciones


static func _fuerza(grupo: Array[TanqueEstrategia]) -> float:
	var total: float = 0.0
	for tanque in grupo:
		total += float(tanque.datos()["vida"]) * float(tanque.datos()["dano"])
	return total


static func _combinaciones(mano: Array[TanqueEstrategia], cuantos: int) -> Array[Array]:
	var resultado: Array[Array] = []
	_combinar(mano, cuantos, 0, [], resultado)
	return resultado


static func _combinar(mano: Array[TanqueEstrategia], cuantos: int, desde: int, actual: Array[TanqueEstrategia], resultado: Array[Array]) -> void:
	if actual.size() == cuantos:
		resultado.append(actual.duplicate())
		return
	for i in range(desde, mano.size()):
		actual.append(mano[i])
		_combinar(mano, cuantos, i + 1, actual, resultado)
		actual.pop_back()
