class_name MapaEstrategia
extends RefCounted
# Los obstáculos del tablero (los datos, en Constantes.ESTRATEGIA_MAPAS):
# - roca: no se pasa y tapa los disparos (salvo el del Mortero);
# - muro: igual, pero tiene vida y se rompe a tiros;
# - cobertura: no se pasa; quien está pegado recibe menos desde ese lado;
# - bidón: no se pasa y explota al dispararle;
# - barro: cuesta el doble moverse;
# - ruina: quien está dentro recibe la mitad;
# - rampa: no se para en ella: quien entra salta a la casilla de detrás
#   (sin gastar más) y no tapa los disparos;
# - bloque: como una roca, pero al dispararle se empuja una casilla (y si
#   choca con un tanque, le hace daño).
# Durante la batalla cambia (muros rotos, bidones que explotan): la batalla
# trabaja sobre una copia().

const NO_SE_PISA: Array[String] = ["roca", "muro", "cobertura", "bidon", "rampa", "bloque"]
const TAPAN: Array[String] = ["roca", "muro", "bloque"]
const SE_DISPARAN: Array[String] = ["muro", "bidon", "bloque"]

var nombre: String
var _casillas: Dictionary = {}  ## Vector2i -> clase
var _vida_muro: Dictionary = {}  ## Vector2i -> vida que le queda


## Sin nombre (o con uno que no existe), el tablero vacío.
func _init(p_nombre: String = "") -> void:
	nombre = p_nombre
	var datos: Dictionary = Constantes.ESTRATEGIA_MAPAS.get(p_nombre, {})
	var ultima: int = Constantes.ESTRATEGIA_TABLERO - 1
	for clase: String in datos:
		for casilla: Vector2i in datos[clase]:
			poner(casilla, clase)
			poner(Vector2i(ultima - casilla.x, ultima - casilla.y), clase)


static func nombres() -> Array:
	return Constantes.ESTRATEGIA_MAPAS.keys()


## El nombre para enseñarlo, en mayúsculas y con su tilde.
func titulo() -> String:
	return {"fabrica": "FÁBRICA"}.get(nombre, nombre.to_upper())


func copia() -> MapaEstrategia:
	var otra := MapaEstrategia.new()
	otra.nombre = nombre
	otra._casillas = _casillas.duplicate()
	otra._vida_muro = _vida_muro.duplicate()
	return otra


func poner(casilla: Vector2i, clase: String) -> void:
	_casillas[casilla] = clase
	if clase == "muro":
		_vida_muro[casilla] = Constantes.ESTRATEGIA_MURO_VIDA


func quitar(casilla: Vector2i) -> void:
	_casillas.erase(casilla)
	_vida_muro.erase(casilla)


func tipo(casilla: Vector2i) -> String:
	return _casillas.get(casilla, "")


func casillas() -> Dictionary:
	return _casillas


func vida_muro(casilla: Vector2i) -> int:
	return _vida_muro.get(casilla, 0)


## Le quita vida a un muro. Devuelve true si se ha roto (y ya no está).
func danar_muro(casilla: Vector2i, dano: int) -> bool:
	if tipo(casilla) != "muro":
		return false
	_vida_muro[casilla] = maxi(0, _vida_muro[casilla] - dano)
	if _vida_muro[casilla] == 0:
		quitar(casilla)
		return true
	return false


func se_puede_pisar(casilla: Vector2i) -> bool:
	return TableroEstrategia.dentro(casilla) and not NO_SE_PISA.has(tipo(casilla))


func se_puede_disparar(casilla: Vector2i) -> bool:
	return SE_DISPARAN.has(tipo(casilla))


func coste(casilla: Vector2i) -> int:
	return Constantes.ESTRATEGIA_BARRO_COSTE if tipo(casilla) == "barro" else 1


## Mueve lo que haya en "desde" a "hasta" (un bloque empujado).
func trasladar(desde: Vector2i, hasta: Vector2i) -> void:
	var clase := tipo(desde)
	quitar(desde)
	poner(hasta, clase)


## ¿Hay alguna roca, muro o bloque entre las dos casillas (sin contar ellas)?
func linea_libre(desde: Vector2i, hasta: Vector2i) -> bool:
	var pasos: int = maxi(absi(hasta.x - desde.x), absi(hasta.y - desde.y)) * 4
	var a := Vector2(desde) + Vector2(0.5, 0.5)
	var b := Vector2(hasta) + Vector2(0.5, 0.5)
	for i in range(1, pasos):
		var punto := a.lerp(b, float(i) / pasos)
		var casilla := Vector2i(floori(punto.x), floori(punto.y))
		if casilla != desde and casilla != hasta and TAPAN.has(tipo(casilla)):
			return false
	return true
