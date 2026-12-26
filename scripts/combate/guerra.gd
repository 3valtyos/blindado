class_name Guerra
extends Node3D
# Fase 3 — Guerra de tanques (docs/reglamento.md): una ronda de 45 s; acaba
# antes si una tripulación pierde sus dos tanques; si se acaba el tiempo gana
# la que tenga más vida total; empate exacto = muerte súbita (el primer
# impacto gana). La partida es al mejor de 5: la ronda se apunta en
# EstadoPartida y, si nadie ha ganado aún, avisa con ronda_terminada para ir
# a la Forja.
# Arena grande: la cámara (CamaraGuerra) sigue a tu tanque; si te destruyen,
# sigue a tu compañero.

signal terminada(equipo_ganador: int)
## La ronda ha acabado sin decidir la partida: toca la Forja.
signal ronda_terminada
signal revancha_pedida
signal menu_pedido

const ESCENA_TANQUE: PackedScene = preload("res://scenes/guerra/tanque.tscn")

var tiempo_restante: float = Constantes.GUERRA_DURACION_SEGUNDOS
var tanques: Array[Tanque] = []
var en_marcha: bool = false
## Marcador y piezas de la partida; si es null (escena suelta) se crea una.
var partida: EstadoPartida

var _muerte_subita: bool = false
var _terminada: bool = false
var _equipo_jugador: int = 0
var _jugador: Tanque
var _vida_maxima_equipo: Array[int] = []

@onready var arena: Arena = $Arena
@onready var nodo_tanques: Node3D = $Tanques
@onready var camara_pivote: CamaraGuerra = %CamaraPivote
@onready var camara: Camera3D = %Camara
@onready var hud: HudGuerra = $Hud


func _ready() -> void:
	ControlesTactiles.pedir(self, [{"texto": "<", "tecla": KEY_Q}, {"texto": ">", "tecla": KEY_E}, {"texto": "T", "tecla": KEY_SHIFT}] as Array[Dictionary])
	hud.revancha_pedida.connect(func() -> void: revancha_pedida.emit())
	hud.menu_pedido.connect(func() -> void: menu_pedido.emit())
	hud.preparar_minimapa(arena)
	if get_tree().current_scene == self:
		# Escena suelta (F6 en el editor): partida rápida con piezas al azar.
		partida = EstadoPartida.new()
		partida.repartir()
		iniciar(Guerra.participantes_de(partida))


## Convierte el estado de la partida en la lista de participantes de la guerra.
static func participantes_de(estado: EstadoPartida) -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for i in estado.jugadores.size():
		var jugador: EstadoPartida.Jugador = estado.jugadores[i]
		lista.append(
			{
				"nombre": jugador.nombre,
				"equipo": jugador.equipo,
				"pintura": jugador.pintura,
				"cualidades": estado.cualidades(i),
				"piloto": Tanque.Piloto.JUGADOR_1 if jugador.es_humano else Tanque.Piloto.BOT,
				"perfil": jugador.perfil,
			}
		)
	return lista


func iniciar(participantes: Array[Dictionary]) -> void:
	if partida == null:
		partida = EstadoPartida.new()
	hud.poner_marcador(partida.rondas_ganadas)
	var salidas := arena.salidas()
	var por_equipo: Array[int] = [0, 0]
	for participante in participantes:
		var tanque: Tanque = ESCENA_TANQUE.instantiate()
		var equipo: int = participante["equipo"]
		tanque.piloto = participante["piloto"]
		tanque.configurar(
			participante["nombre"], equipo, participante["pintura"], participante["cualidades"]
		)
		var salida: Vector3 = salidas[equipo * 2 + por_equipo[equipo]]
		por_equipo[equipo] += 1
		nodo_tanques.add_child(tanque)
		tanque.global_position = salida
		# cada tripulación mira hacia el centro
		tanque.modelo.rotation.y = atan2(salida.x, salida.z)
		tanque.torreta.rotation.y = 0.0
		tanque.activo = false
		_poner_piloto(tanque, participante.get("perfil", ""))
		tanque.impactado.connect(_al_impactar)
		tanque.destruido.connect(_al_destruir)
		tanque.disparo_hecho.connect(_al_disparar)
		tanque.afectado.connect(_al_afectar)
		tanques.append(tanque)
		hud.anadir_tanque(tanque)
		if tanque.piloto == Tanque.Piloto.JUGADOR_1:
			_jugador = tanque
			_equipo_jugador = equipo
			tanque.acierto.connect(_al_acertar)
	camara_pivote.jugador = _jugador
	camara_pivote.colocar_en(_jugador if _jugador != null else tanques[0])
	hud.seguir_jugador(_jugador)
	hud.actualizar(tiempo_restante, _vida_por_equipo())
	recuperar_raton()
	_cuenta_atras()


func _poner_piloto(tanque: Tanque, perfil: String) -> void:
	match tanque.piloto:
		Tanque.Piloto.JUGADOR_1, Tanque.Piloto.JUGADOR_2:
			tanque.add_child(ControlJugador.new(tanque, tanque.piloto))
		Tanque.Piloto.BOT:
			tanque.add_child(BotCombate.new(tanque, PerfilBot.por_nombre(perfil)))


func _cuenta_atras() -> void:
	var paso: float = Constantes.GUERRA_CUENTA_ATRAS_SEGUNDOS / 3.0
	var ronda: int = partida.rondas_jugadas() + 1
	hud.mostrar_aviso("RONDA %d" % ronda, paso * 0.9, Estilo.LETRA_GIGANTE)
	await get_tree().create_timer(paso, false).timeout
	if not is_inside_tree():
		return
	for numero: int in [3, 2, 1]:
		hud.mostrar_aviso(str(numero), paso * 0.8, Estilo.LETRA_GIGANTE)
		Sonido.tocar("cuenta", 0.0, 1.0)
		await get_tree().create_timer(paso, false).timeout
		if not is_inside_tree():
			return
	hud.mostrar_aviso("¡A LA GUERRA!", 1.0)
	Sonido.tocar("a_la_guerra")
	en_marcha = true
	for tanque in tanques:
		if is_instance_valid(tanque):
			tanque.activo = true


func _process(delta: float) -> void:
	if not is_instance_valid(camara_pivote.seguido):
		camara_pivote.seguido = _buscar_a_quien_seguir()
	arena.actualizar_tapados(tanques, camara)
	if not en_marcha or _terminada:
		return
	if not _muerte_subita:
		tiempo_restante = maxf(0.0, tiempo_restante - delta)
	hud.actualizar(tiempo_restante, _vida_por_equipo())
	if _muerte_subita:
		return
	var ganador := ArbitroGuerra.decidir(_vivos_por_equipo(), _vidas_absolutas(), tiempo_restante <= 0.0)
	if ganador == ArbitroGuerra.MUERTE_SUBITA:
		_muerte_subita = true
		hud.mostrar_aviso("¡MUERTE SÚBITA!", 0.0)
	elif ganador != ArbitroGuerra.SIN_GANADOR:
		_terminar(ganador)


# --- cámara ------------------------------------------------------------------

func _buscar_a_quien_seguir() -> Tanque:
	var candidato: Tanque = null
	for tanque in tanques:
		if not is_instance_valid(tanque):
			continue
		if tanque.equipo == _equipo_jugador:
			return tanque
		candidato = tanque
	return candidato


## Sacude la cámara (0 a 1; se suma al temblor que ya hubiera).
func temblar(fuerza: float) -> void:
	camara_pivote.temblar(fuerza)


func recuperar_raton() -> void:
	# con tu tanque en juego, el ratón es la mirilla del HUD
	var con_mirilla := is_instance_valid(_jugador) and not _terminada
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if con_mirilla else Input.MOUSE_MODE_VISIBLE


# --- sucesos -------------------------------------------------------------------

func _al_disparar(tanque: Tanque) -> void:
	if tanque == _jugador:
		temblar(0.18)
		camara_pivote.empujar(-tanque.direccion_canon() * Constantes.CAMARA_EMPUJON_DISPARO)


func _al_afectar(tanque: Tanque, aleacion: String) -> void:
	if tanque == _jugador and aleacion == "excavadora":
		temblar(Constantes.AVISO_EMBESTIDA_TEMBLOR)


func _al_acertar(_objetivo: Tanque) -> void:
	_paron(Constantes.PARON_ACIERTO_SEGUNDOS)


func _al_impactar(tanque: Tanque, perdida: int, absorbido: int) -> void:
	if tanque == _jugador:
		temblar(0.35 if perdida > 0 else 0.2)
		if perdida > 0:
			hud.golpe_recibido()
	if _muerte_subita and not _terminada and perdida + absorbido > 0:
		# El primer impacto gana: gana la tripulación contraria a la del tocado.
		_terminar(1 - tanque.equipo)


func _al_destruir(tanque: Tanque, tirador: Node) -> void:
	tanques.erase(tanque)
	var distancia: float = tanque.global_position.distance_to(camara_pivote.foco)
	temblar(clampf(1.0 - distancia / 25.0, 0.2, 0.9))
	if _vivos_por_equipo()[tanque.equipo] == 0:
		# cae el último de una tripulación: ralentí para verlo
		_camara_lenta()
	else:
		_paron(Constantes.PARON_DESTRUCCION_SEGUNDOS)
	if tanque == _jugador:
		_jugador = null
		hud.mostrar_aviso("¡TE HAN DADO!", 1.6)
		recuperar_raton()
	elif tirador == _jugador and _jugador != null:
		hud.mostrar_aviso("¡DERRIBADO!", 1.0)


func _paron(segundos: float) -> void:
	# un instante casi congelado: el golpe se siente
	if Engine.time_scale < 1.0:
		return
	Engine.time_scale = 0.05
	await get_tree().create_timer(segundos, true, false, true).timeout
	if Engine.time_scale == 0.05:
		Engine.time_scale = 1.0


func _camara_lenta() -> void:
	Engine.time_scale = Constantes.CAMARA_LENTA_ESCALA
	await get_tree().create_timer(Constantes.CAMARA_LENTA_SEGUNDOS, true, false, true).timeout
	Engine.time_scale = 1.0


func _terminar(equipo_ganador: int) -> void:
	_terminada = true
	en_marcha = false
	for tanque in tanques:
		if is_instance_valid(tanque):
			tanque.activo = false
	recuperar_raton()
	var gana := equipo_ganador == _equipo_jugador
	Sonido.tocar("victoria" if gana else "derrota")
	partida.registrar_ronda(equipo_ganador)
	hud.poner_marcador(partida.rondas_ganadas)
	terminada.emit(equipo_ganador)
	if partida.ganador_partida() >= 0:
		hud.mostrar_final(gana, equipo_ganador, partida.rondas_ganadas)
		return
	hud.mostrar_ronda(gana, equipo_ganador, partida.rondas_ganadas)
	await get_tree().create_timer(Constantes.RONDA_CARTEL_SEGUNDOS, true, false, true).timeout
	if is_inside_tree():
		ronda_terminada.emit()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


# --- recuentos -------------------------------------------------------------------

func _vivos_por_equipo() -> Array[int]:
	var vivos: Array[int] = [0, 0]
	for tanque in tanques:
		if is_instance_valid(tanque) and not tanque.integridad.esta_destruido():
			vivos[tanque.equipo] += 1
	return vivos


func _vidas_absolutas() -> Array[int]:
	var vidas: Array[int] = [0, 0]
	for tanque in tanques:
		if is_instance_valid(tanque):
			vidas[tanque.equipo] += tanque.integridad.vida
	return vidas


func _vida_por_equipo() -> Array[float]:
	if _vida_maxima_equipo.is_empty():
		_vida_maxima_equipo = [0, 0]
		for tanque in tanques:
			_vida_maxima_equipo[tanque.equipo] += tanque.integridad.vida_maxima
	var vidas := _vidas_absolutas()
	var fracciones: Array[float] = [0.0, 0.0]
	for e in 2:
		if _vida_maxima_equipo[e] > 0:
			fracciones[e] = float(vidas[e]) / float(_vida_maxima_equipo[e])
	return fracciones
