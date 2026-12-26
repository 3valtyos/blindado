class_name TableroEstrategia
extends RefCounted
# El tablero de 10 × 10: filas 0-2 del lado 0, 3-6 tierra de nadie y 7-9
# del lado 1. Las distancias se miden en casillas sumando filas y columnas.

const DIRECCIONES: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]


static func dentro(casilla: Vector2i) -> bool:
	var n: int = Constantes.ESTRATEGIA_TABLERO
	return casilla.x >= 0 and casilla.y >= 0 and casilla.x < n and casilla.y < n


## ¿Puede ese lado colocar un tanque en esa casilla? (solo en sus 3 filas)
static func es_zona_propia(casilla: Vector2i, lado: int) -> bool:
	if not dentro(casilla):
		return false
	var filas: int = Constantes.ESTRATEGIA_FILAS_PROPIAS
	if lado == 0:
		return casilla.y < filas
	return casilla.y >= Constantes.ESTRATEGIA_TABLERO - filas


static func distancia(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


## Hacia dónde mira por defecto cada lado: hacia el rival.
static func mira_inicial(lado: int) -> Vector2i:
	return Vector2i(0, 1) if lado == 0 else Vector2i(0, -1)


## Comprueba un despliegue: 4 tanques (o menos, si se acabó el tiempo), todos
## en la zona propia, uno por casilla y mirando en una de las 4 direcciones.
static func colocacion_valida(colocaciones: Array[ColocacionEstrategia], lado: int) -> bool:
	if colocaciones.size() > Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS:
		return false
	var usadas: Dictionary = {}
	for colocacion in colocaciones:
		if not es_zona_propia(colocacion.casilla, lado) or usadas.has(colocacion.casilla):
			return false
		if not DIRECCIONES.has(colocacion.mira):
			return false
		usadas[colocacion.casilla] = true
	return true
