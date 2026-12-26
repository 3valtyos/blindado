class_name BotCombate
extends Node
# Pilota un tanque en la guerra (docs/reglamento.md: bots que "luchen con
# estilos distintos (prudente, agresivo, de apoyo)"). Rellena el MandoTanque
# igual que lo haría una persona, así que juega con las mismas reglas: la
# misma dispersión, el mismo calor y la misma velocidad.
#   BUSCAR: va por la rejilla de la arena hacia el rival (o hacia su compañero).
#   COMBATIR: con línea de tiro, lo rodea a su distancia favorita y dispara.
#   RETIRADA: con poca vida, busca un sitio donde el rival no le vea.
# Apuntar y disparar lo hace TiradorBot.

enum Estado { BUSCAR, COMBATIR, RETIRADA }

const LLEGADA_PUNTO: float = 0.7
const REVISAR_CAMINO_SEGUNDOS: float = 1.2
const ATASCO_SEGUNDOS: float = 0.9
const DISTANCIA_SEPARACION: float = 2.6  ## se aparta de otros tanques más cerca que esto.
const BONUS_MISMO_OBJETIVO: float = 3.0  ## no cambiar de rival por poca cosa.
const ANCHO_LINEA_TIRO: float = 0.3
const SIN_TIRO_SEGUNDOS: float = 1.2  ## sin línea de tiro limpia este rato, flanquea.
const FLANQUEO_SEGUNDOS: float = 2.5
const DISTANCIA_FLANQUEO: float = 6.0

var tanque: Tanque
var perfil: PerfilBot
var estado: Estado = Estado.BUSCAR
var objetivo: Tanque

var _arena: Arena
var _camino: PackedVector3Array = PackedVector3Array()
var _destino: Vector3 = Vector3.INF
var _revisar_camino: float = 0.0
var _pensar: float = 0.0
var _rng := RandomNumberGenerator.new()
var _lado_rodeo: float = 1.0
var _cambio_rodeo: float = 0.0
var _vision: bool = false
var _tiempo_viendo: float = 0.0
var _atasco: float = 0.0
var _posicion_atasco: Vector3 = Vector3.ZERO
var _sin_tiro: float = 0.0
var _flanqueando: float = 0.0
var _tirador: TiradorBot


func _init(p_tanque: Tanque, p_perfil: PerfilBot) -> void:
	tanque = p_tanque
	perfil = p_perfil
	name = "BotCombate"
	# antes que el _physics_process del tanque
	process_physics_priority = -10
	_rng.randomize()
	_lado_rodeo = 1.0 if _rng.randf() < 0.5 else -1.0
	_tirador = TiradorBot.new(tanque, perfil, _rng)


func _physics_process(delta: float) -> void:
	var mando := tanque.mando
	if not tanque.activo:
		mando.soltar()
		return
	if _arena == null:
		_arena = get_tree().get_first_node_in_group("arena") as Arena
		if _arena == null:
			return
	_pensar -= delta
	if _pensar <= 0.0:
		_pensar = Constantes.BOT_PENSAR_SEGUNDOS + _rng.randf_range(0.0, 0.1)
		_decidir()
	_moverse(delta)
	if not is_instance_valid(objetivo):
		objetivo = null  # ha explotado entre dos decisiones
	_tirador.actualizar(delta, objetivo, _vision, _tiempo_viendo, _companero())


# --- decidir -------------------------------------------------------------------

func _decidir() -> void:
	objetivo = _elegir_objetivo()
	if objetivo == null:
		_vision = false
		estado = Estado.BUSCAR
		_ir_a(Vector3.ZERO)
		return
	var distancia := _distancia_a(objetivo)
	_vision = (
		distancia < TiradorBot.alcance() * 1.3
		and _arena.hay_vision(tanque.global_position, objetivo.global_position, ANCHO_LINEA_TIRO)
	)
	_tiempo_viendo = _tiempo_viendo + Constantes.BOT_PENSAR_SEGUNDOS if _vision else 0.0
	_flanqueando -= Constantes.BOT_PENSAR_SEGUNDOS

	var vida := tanque.integridad.fraccion()
	if vida < perfil.vida_retirada and distancia < perfil.distancia_max + 6.0:
		if estado != Estado.RETIRADA or _camino.is_empty():
			_ir_a(_buscar_cobijo(objetivo))
		estado = Estado.RETIRADA
		return
	var companero := _companero()
	if perfil.distancia_companero > 0.0 and companero != null and not _vision:
		# apoyo: si su compañero está lejos, va con él
		if _distancia_a(companero) > perfil.distancia_companero:
			estado = Estado.BUSCAR
			_ir_a(companero.global_position)
			return
	if _flanqueando > 0.0 and not _camino.is_empty():
		estado = Estado.BUSCAR
		return
	if not _vision or distancia > perfil.distancia_max + 2.0:
		_sin_tiro += Constantes.BOT_PENSAR_SEGUNDOS if distancia < perfil.distancia_max + 2.0 else 0.0
		if _sin_tiro >= SIN_TIRO_SEGUNDOS:
			_flanquear()
			return
		estado = Estado.BUSCAR
		_ir_a(objetivo.global_position)
		return
	_sin_tiro = 0.0
	estado = Estado.COMBATIR


## Rodea el obstáculo que le tapa: va a un punto a un lado del rival.
func _flanquear() -> void:
	_sin_tiro = 0.0
	_flanqueando = FLANQUEO_SEGUNDOS
	_lado_rodeo = -_lado_rodeo
	var hacia := objetivo.global_position - tanque.global_position
	hacia.y = 0.0
	var lateral := hacia.normalized().cross(Vector3.UP) * _lado_rodeo * DISTANCIA_FLANQUEO
	var punto := _arena.punto_libre_cercano(objetivo.global_position - hacia.normalized() * perfil.distancia_min + lateral)
	estado = Estado.BUSCAR
	_destino = Vector3.INF
	_ir_a(punto)


func _elegir_objetivo() -> Tanque:
	var mejor: Tanque = null
	var mejor_puntos: float = INF
	var companero := _companero()
	for nodo in get_tree().get_nodes_in_group("tanques"):
		var otro := nodo as Tanque
		if otro == null or otro.equipo == tanque.equipo or otro.integridad == null:
			continue
		if otro.integridad.esta_destruido() or not otro.is_inside_tree():
			continue
		var puntos := _distancia_a(otro)
		match perfil.nombre:
			"agresivo":
				puntos += otro.integridad.fraccion() * 10.0  # va a por el más tocado
			"apoyo":
				if companero != null:
					# defiende a su compañero: el rival más cercano a él
					puntos = puntos * 0.4 + otro.global_position.distance_to(companero.global_position) * 0.6
		if otro == objetivo:
			puntos -= BONUS_MISMO_OBJETIVO
		if puntos < mejor_puntos:
			mejor_puntos = puntos
			mejor = otro
	return mejor


func _companero() -> Tanque:
	for nodo in get_tree().get_nodes_in_group("tanques"):
		var otro := nodo as Tanque
		if otro != null and otro != tanque and otro.equipo == tanque.equipo and otro.is_inside_tree():
			return otro
	return null


## Un punto cercano y libre donde el rival no le vea; si no hay, se aleja.
func _buscar_cobijo(amenaza: Tanque) -> Vector3:
	var aqui := tanque.global_position
	var mejor := Vector3.INF
	var mejor_distancia: float = INF
	for i in 16:
		var angulo: float = TAU * i / 16.0
		var radio: float = _rng.randf_range(4.0, 9.0)
		var punto := _arena.punto_libre_cercano(aqui + Vector3(cos(angulo), 0.0, sin(angulo)) * radio)
		if not _arena.es_libre(punto):
			continue
		if _arena.hay_vision(punto, amenaza.global_position):
			continue
		if punto.distance_to(amenaza.global_position) < aqui.distance_to(amenaza.global_position) - 1.0:
			continue
		var d := punto.distance_to(aqui)
		if d < mejor_distancia:
			mejor_distancia = d
			mejor = punto
	if mejor == Vector3.INF:
		var lejos := (aqui - amenaza.global_position)
		lejos.y = 0.0
		mejor = _arena.punto_libre_cercano(aqui + lejos.normalized() * 8.0)
	return mejor


func _ir_a(punto: Vector3) -> void:
	if _destino != Vector3.INF and punto.distance_to(_destino) < 2.0 and not _camino.is_empty():
		return
	_destino = punto
	_camino = _arena.camino(tanque.global_position, punto)
	_revisar_camino = REVISAR_CAMINO_SEGUNDOS


# --- moverse -------------------------------------------------------------------

func _moverse(delta: float) -> void:
	var mando := tanque.mando
	var direccion := Vector3.ZERO
	var aqui := tanque.global_position
	_revisar_camino -= delta
	if estado == Estado.COMBATIR and is_instance_valid(objetivo):
		direccion = _rodear(delta)
	else:
		if _revisar_camino <= 0.0 and _destino != Vector3.INF:
			_camino = _arena.camino(aqui, _destino)
			_revisar_camino = REVISAR_CAMINO_SEGUNDOS
		while not _camino.is_empty() and Vector2(_camino[0].x - aqui.x, _camino[0].z - aqui.z).length() < LLEGADA_PUNTO:
			_camino.remove_at(0)
		if not _camino.is_empty():
			direccion = _camino[0] - aqui
			direccion.y = 0.0
			direccion = direccion.normalized()
	direccion += _separacion()
	direccion.y = 0.0
	mando.direccion = direccion.limit_length(1.0)
	_comprobar_atasco(delta, direccion)
	# turbo para huir o para acercarse cuando está lejos
	mando.turbo = false
	if tanque.turbo_listo():
		var lejos: bool = is_instance_valid(objetivo) and _distancia_a(objetivo) > perfil.distancia_max + 6.0
		mando.turbo = estado == Estado.RETIRADA or (estado == Estado.BUSCAR and lejos)


## Rodea al rival de lado, acercándose o alejándose hasta su distancia favorita.
func _rodear(delta: float) -> Vector3:
	var aqui := tanque.global_position
	var hacia := objetivo.global_position - aqui
	hacia.y = 0.0
	var distancia := hacia.length()
	hacia = hacia.normalized()
	_cambio_rodeo -= delta
	if _cambio_rodeo <= 0.0:
		_cambio_rodeo = _rng.randf_range(1.5, 3.5)
		if _rng.randf() < 0.5:
			_lado_rodeo = -_lado_rodeo
	var lateral := hacia.cross(Vector3.UP) * _lado_rodeo
	var radial := Vector3.ZERO
	var distancia_max := perfil.distancia_max
	if tanque.calor.bloqueado or tanque.calor.fraccion() >= perfil.calor_maximo:
		# mientras se enfría el cañón, se aleja un poco
		distancia_max += 3.0
		radial = -hacia * 0.6
	if distancia < perfil.distancia_min:
		radial = -hacia
	elif distancia > distancia_max:
		radial = hacia
	var direccion := (lateral * 0.85 + radial).normalized()
	if not _arena.es_libre(aqui + direccion * 1.3):
		_lado_rodeo = -_lado_rodeo
		direccion = (hacia.cross(Vector3.UP) * _lado_rodeo * 0.85 + radial).normalized()
	return direccion


func _separacion() -> Vector3:
	var empuje := Vector3.ZERO
	for nodo in get_tree().get_nodes_in_group("tanques"):
		var otro := nodo as Node3D
		if otro == tanque or not otro.is_inside_tree():
			continue
		var lejos := tanque.global_position - otro.global_position
		lejos.y = 0.0
		var d := lejos.length()
		if d > 0.01 and d < DISTANCIA_SEPARACION:
			empuje += lejos / d * (1.0 - d / DISTANCIA_SEPARACION)
	return empuje


func _comprobar_atasco(delta: float, direccion: Vector3) -> void:
	if direccion.length() < 0.2:
		_atasco = 0.0
		_posicion_atasco = tanque.global_position
		return
	_atasco += delta
	if _atasco < ATASCO_SEGUNDOS:
		return
	if tanque.global_position.distance_to(_posicion_atasco) < 0.4:
		# no avanza: cambia de lado y vuelve a buscar camino
		_lado_rodeo = -_lado_rodeo
		if _destino != Vector3.INF:
			_camino = _arena.camino(tanque.global_position, _destino)
	_atasco = 0.0
	_posicion_atasco = tanque.global_position


func _distancia_a(otro: Node3D) -> float:
	var d := otro.global_position - tanque.global_position
	return Vector2(d.x, d.z).length()
