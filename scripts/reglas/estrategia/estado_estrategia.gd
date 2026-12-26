class_name EstadoEstrategia
extends RefCounted
# Una partida del Modo Estrategia: rondas al mejor de 3, la mano de cada
# jugador (5 tanques; 6 para quien perdió la ronda anterior), el Taller (una
# vez por ronda, hasta 2 tanques) y el mapa de cada ronda. Lado 0 = tú.

const EMPATE: int = BatallaEstrategia.EMPATE

var manos: Array = [[], []]  ## Array[TanqueEstrategia] por lado
var victorias: Array[int] = [0, 0]
var ronda: int = 0
var mapa: MapaEstrategia
var perdedor_ultima: int = -1
var _taller_usado: Array[bool] = [false, false]
var _bolsa: BolsaEstrategia
var _rng := RandomNumberGenerator.new()
var _semilla: int


func _init(semilla: int = -1) -> void:
	if semilla >= 0:
		_rng.seed = semilla
	else:
		_rng.randomize()
	_semilla = _rng.randi() % 100000


func nueva_ronda() -> void:
	ronda += 1
	_bolsa = BolsaEstrategia.new(_semilla + ronda)
	for lado in 2:
		var cuantos: int = Constantes.ESTRATEGIA_TANQUES_SI_PIERDES if lado == perdedor_ultima else Constantes.ESTRATEGIA_TANQUES_POR_REPARTO
		var repartidos: Array[TanqueEstrategia] = _bolsa.repartir(cuantos)
		manos[lado] = repartidos
	_taller_usado = [false, false]
	var nombres := MapaEstrategia.nombres()
	mapa = MapaEstrategia.new(nombres[_rng.randi_range(0, nombres.size() - 1)])


func mano(lado: int) -> Array[TanqueEstrategia]:
	var lista: Array[TanqueEstrategia] = []
	lista.assign(manos[lado])
	return lista


func puede_taller(lado: int) -> bool:
	return not _taller_usado[lado]


## Cambia hasta 2 tanques de la mano por otros de la bolsa (una vez por
## ronda). Los nuevos ocupan el sitio de los descartados. Los devuelve.
func taller(lado: int, descartes: Array[TanqueEstrategia]) -> Array[TanqueEstrategia]:
	assert(puede_taller(lado), "El Taller se usa una vez por ronda")
	assert(descartes.size() <= Constantes.ESTRATEGIA_TALLER_MAXIMO, "Como mucho 2 tanques")
	_taller_usado[lado] = true
	if descartes.is_empty():
		return []
	var nuevos := _bolsa.descartar_y_robar(descartes)
	var lista: Array = manos[lado]
	for i in descartes.size():
		lista[lista.find(descartes[i])] = nuevos[i]
	return nuevos


func registrar(ganador: int) -> void:
	if ganador == 0 or ganador == 1:
		victorias[ganador] += 1
		perdedor_ultima = 1 - ganador
	else:
		perdedor_ultima = -1


func terminada() -> bool:
	return ganador_partida() >= 0


## 0 o 1 si alguien ya ha ganado 2 rondas; si no, -1.
func ganador_partida() -> int:
	for lado in 2:
		if victorias[lado] >= Constantes.ESTRATEGIA_RONDAS_PARA_GANAR:
			return lado
	return -1
