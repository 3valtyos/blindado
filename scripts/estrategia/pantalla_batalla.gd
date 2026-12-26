class_name PantallaBatalla
extends Node
# Revelación y batalla por turnos del Modo Estrategia. Se levanta la niebla y
# se juega por fases (BatallaEstrategia): en la tuya mandas tú a cada tanque
# (MandoBatalla: abanico de conos, zonas, ruta, miras y daño previsto)
# y en la del rival juega BotBatallaEstrategia. Todo lo que pasa queda en el
# registro de la batalla y aquí se anima (ReproductorBatalla). Al final, la
# clave de la batalla (ResumenBatalla), VER JUGADA y REPETIR.

signal terminado(ganador: int)

const PAUSA_RIVAL: float = 0.35  ## lo que se ve elegido el tanque rival antes de actuar
const LENTO_JUGADA: float = 0.35  ## velocidad al ver la jugada clave

var estado: EstadoEstrategia
var colocaciones_0: Array[ColocacionEstrategia] = []
var colocaciones_1: Array[ColocacionEstrategia] = []
var batalla: BatallaEstrategia
var cede: bool = false  ## quien tiene la iniciativa deja empezar al otro

var _tablero: TableroVista
var _hud: HudBatalla
var _rep: ReproductorBatalla
var _mando: MandoBatalla
var _bot := BotBatallaEstrategia.new()
var _inicio: Array[Dictionary] = []  ## por unidad: casilla, mira, vida, lado y tanque al empezar
var _resumen: Dictionary = {}
var _visto: int = 0  ## eventos del registro ya animados
var _generacion: int = 0  ## cambia al repetir: corta las animaciones que iban
var _confirmar_hasta: int = 0  ## ms: hasta cuándo vale el segundo FIN DEL TURNO
var _velocidad_antes: float = -1.0  ## la velocidad antes de acelerar con ESPACIO


func _ready() -> void:
	ControlesTactiles.pedir(self, [
		{"texto": "<", "tecla": KEY_Q}, {"texto": ">", "tecla": KEY_E},
		{"texto": "<-", "tecla": KEY_BACKSPACE}, {"texto": "!", "tecla": KEY_ALT},
		{"texto": "?", "tecla": KEY_H}, {"texto": ">>", "tecla": KEY_SPACE},
	] as Array[Dictionary])
	# cada ronda empieza un lado (si los ejércitos empatan en iniciativa)
	batalla = BatallaEstrategia.new(colocaciones_0, colocaciones_1, estado.mapa, (estado.ronda + 1) % 2, cede)
	for unidad in batalla.unidades:
		_inicio.append({"casilla": unidad.casilla, "mira": unidad.mira, "vida": unidad.vida_maxima, "lado": unidad.lado, "tanque": unidad.tanque})
	_tablero = TableroVista.new()
	add_child(_tablero)
	_tablero.montar(estado.mapa)
	_hud = HudBatalla.new()
	_hud.tablero = _tablero
	_hud.inicio = _inicio
	add_child(_hud)
	_hud.repetir_pedido.connect(_repetir)
	_hud.jugada_pedida.connect(_ver_jugada)
	_hud.seguir_pedido.connect(func() -> void: terminado.emit(batalla.ganador))
	_hud.fin_fase_pedido.connect(func() -> void: _al_pedir({"tipo": "fin_fase"}))
	_rep = ReproductorBatalla.new()
	_rep.tablero = _tablero
	_rep.hud = _hud
	_rep.inicio = _inicio
	add_child(_rep)
	_mando = MandoBatalla.new()
	_mando.batalla = batalla
	_mando.tablero = _tablero
	_mando.marcadores = _hud.marcadores
	_mando.capa = _hud.raiz
	add_child(_mando)
	_mando.pedido.connect(_al_pedir)
	tree_exiting.connect(func() -> void: Engine.time_scale = 1.0)
	_revelar()


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.physical_keycode == KEY_SPACE and not tecla.echo:
		_acelerar(tecla.pressed and batalla.fase == 1 and batalla.ganador == BatallaEstrategia.EN_JUEGO)
		return
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_Q:
			_tablero.girar_camara(-1)
		KEY_E:
			_tablero.girar_camara(1)


func _revelar() -> void:
	_rep.montar(true)
	_tablero.capas.poner_niebla()
	await _espera(0.5)
	Estilo.anuncio(_hud.raiz, "¡REVELACIÓN!", Paleta.ORO_LUZ, 40, 0.7)
	Sonido.tocar("revelar_maestra")
	await _espera(0.9)
	await _tablero.capas.levantar_niebla().finished
	for id in _inicio.size():
		if _inicio[id]["lado"] == 1:
			_rep.poner(id, true)
			Sonido.tocar("revelar", -6.0, 0.9 + 0.08 * id)
			await _espera(0.22)
	await _espera(0.3)
	for lado in 2:
		for texto in _anuncios_ejercito(lado):
			Estilo.anuncio(_hud.raiz, texto, Paleta.AZUL_LUZ if lado == 0 else Paleta.ROJO_LUZ, 40 if lado == 0 else 120, 0.8)
			Sonido.tocar("boton", -4.0, 1.2)
			await _espera(1.0)
	_seguir()


## Peso del ejército y escuadrones, para anunciarlos.
func _anuncios_ejercito(lado: int) -> Array[String]:
	var colocaciones := colocaciones_0 if lado == 0 else colocaciones_1
	var quien := "TÚ" if lado == 0 else "RIVAL"
	var tanques: Array[TanqueEstrategia] = []
	for colocacion in colocaciones:
		tanques.append(colocacion.tanque)
	var lista: Array[String] = []
	if EjercitoEstrategia.categoria(EjercitoEstrategia.peso(tanques)) == EjercitoEstrategia.Categoria.PERFECTO:
		lista.append("%s: ¡31 PERFECTAS!" % quien)
	var bonus := EscuadronesEstrategia.calcular(colocaciones)
	var vistos: Dictionary = {}
	for i in colocaciones.size():
		var grupo: int = bonus[i]["grupo"]
		if grupo > 1 and not vistos.has(colocaciones[i].tanque.tipo):
			vistos[colocaciones[i].tanque.tipo] = true
			lista.append("%s: %s DE %sS" % [quien, "PAREJA" if grupo == 2 else "TRÍO", colocaciones[i].tanque.nombre().to_upper()])
	if bonus[-1]:
		lista.append("%s: ¡DUPLES!" % quien)
	return lista


# --- la batalla ----------------------------------------------------------------

## Anima lo que falte y da paso a quien toque: a ti, al rival o al final.
func _seguir() -> void:
	var generacion := _generacion
	await _animar_pendientes()
	if generacion != _generacion or not is_inside_tree():
		return
	if batalla.ganador != BatallaEstrategia.EN_JUEGO:
		_mando.acabar_fase()
		_resumen = ResumenBatalla.de(batalla)
		_hud.terminar(batalla.ganador, _resumen)
		return
	_hud.poner_fase(batalla.fase)
	_hud.marcadores.poner_estados(PistasMando.estados(batalla))
	if batalla.fase == 0:
		_mando.activar()
		_hud.latir_fin(not _mando.queda_algo())
	else:
		_mando.acabar_fase()
		_jugar_rival()


func _al_pedir(accion: Dictionary) -> void:
	if batalla.fase != 0 or batalla.ganador != BatallaEstrategia.EN_JUEGO:
		return
	if accion["tipo"] == "fin_fase" and not _confirmado_fin():
		return
	_mando.desactivar()
	_hud.latir_fin(false)
	match accion["tipo"]:
		"mover":
			batalla.mover(accion["unidad"], accion["casilla"])
		"deshacer":
			batalla.deshacer(accion["unidad"])
		"disparar":
			batalla.disparar(accion["unidad"], accion["a"])
		"objeto":
			batalla.disparar_objeto(accion["unidad"], accion["casilla"])
		"terminar":
			batalla.terminar(accion["unidad"])
		"fin_fase":
			batalla.terminar_fase()
	_seguir()


## Si aún te queda algo útil, avisa y pide pulsar otra vez para acabar.
func _confirmado_fin() -> bool:
	var aviso := ConsultasMando.pendiente(batalla)
	var ahora := Time.get_ticks_msec()
	if aviso.is_empty() or ahora < _confirmar_hasta:
		_confirmar_hasta = 0
		return true
	_confirmar_hasta = ahora + 3000
	Estilo.anuncio(_hud.raiz, "¿ACABAR YA?", Paleta.ORO_LUZ, 200, 1.0)
	_mando.avisar(aviso + " · PULSA OTRA VEZ PARA ACABAR")
	Sonido.tocar("boton", -6.0, 0.6)
	return false


## La fase del rival: el bot elige, se ve un momento a quién mueve y actúa.
## La cámara le sigue; ESPACIO (mantenido) lo acelera.
func _jugar_rival() -> void:
	var generacion := _generacion
	await _espera(0.2)
	while batalla.ganador == BatallaEstrategia.EN_JUEGO and batalla.fase == 1:
		var jugada := _bot.mejor_jugada(batalla)
		if jugada.is_empty():
			batalla.terminar_fase()
			break
		_tablero.marcar({batalla.unidades[jugada["unidad"]].casilla: Paleta.ROJO_LUZ})
		_tablero.enfocar(batalla.unidades[jugada["unidad"]].casilla, 0.9)
		await _espera(PAUSA_RIVAL)
		_tablero.marcar({})
		_bot.ejecutar(batalla, jugada)
		await _animar_pendientes()
		_hud.marcadores.poner_estados(PistasMando.estados(batalla))
		if generacion != _generacion or not is_inside_tree():
			return
	_tablero.enfocar(Vector2i(-1, -1))
	_acelerar(false)
	_seguir()


func _animar_pendientes() -> void:
	var generacion := _generacion
	while _visto < batalla.registro.size():
		if generacion != _generacion or not is_inside_tree():
			return
		var evento := batalla.registro[_visto]
		var siguiente: Dictionary = batalla.registro[_visto + 1] if _visto + 1 < batalla.registro.size() else {}
		_visto += 1
		if evento["tipo"] == "fase":
			_hud.poner_turno(evento["turno"])
			_hud.poner_fase(evento["lado"])
			Estilo.anuncio(_hud.raiz, "TU TURNO" if evento["lado"] == 0 else "TURNO DEL RIVAL", Paleta.AZUL_LUZ if evento["lado"] == 0 else Paleta.ROJO_LUZ, 96, 0.5)
			Sonido.tocar("boton", -4.0, 0.9 if evento["lado"] == 0 else 0.7)
			await _espera(0.7)
		else:
			await _rep.mostrar(evento, siguiente, _es_ultima_baja(_visto - 1))
		if not is_inside_tree():
			return


## ¿Es la baja que acaba la batalla? (para la cámara lenta)
func _es_ultima_baja(indice: int) -> bool:
	if batalla.ganador == BatallaEstrategia.EN_JUEGO or batalla.registro[indice]["tipo"] != "destruido":
		return false
	if not (batalla.vivas(0).is_empty() or batalla.vivas(1).is_empty()):
		return false  # acabó por tiempo: no hay remate
	for i in range(indice + 1, batalla.registro.size()):
		if batalla.registro[i]["tipo"] == "destruido":
			return false
	return true


# --- al acabar: repetir y ver la jugada clave ----------------------------------

## La batalla entera otra vez, como una película.
func _repetir() -> void:
	_generacion += 1
	var generacion := _generacion
	_volver_al_principio()
	for i in batalla.registro.size():
		if generacion != _generacion or not is_inside_tree():
			return
		var evento := batalla.registro[i]
		if evento["tipo"] == "fase":
			_hud.poner_turno(evento["turno"])
			continue
		var siguiente: Dictionary = batalla.registro[i + 1] if i + 1 < batalla.registro.size() else {}
		await _rep.mostrar(evento, siguiente, _es_ultima_baja(i))
	if generacion == _generacion:
		_hud.terminar(batalla.ganador, _resumen)


## La jugada clave otra vez: se salta hasta su turno y se ve a cámara lenta.
func _ver_jugada() -> void:
	var clave: Dictionary = _resumen["clave"]
	if clave.is_empty():
		return
	_generacion += 1
	var generacion := _generacion
	_volver_al_principio()
	var turno_clave: int = clave["turno"]
	var i: int = 0
	while i < batalla.registro.size() and batalla.registro[i]["turno"] < turno_clave:
		_rep.aplicar(batalla.registro[i])
		i += 1
	_hud.poner_turno(turno_clave)
	_hud.marcar_jugada(clave)
	Estilo.anuncio(_hud.raiz, "LA JUGADA CLAVE", Paleta.ORO_LUZ, 226, 0.9)
	var velocidad: float = Engine.time_scale
	Engine.time_scale = LENTO_JUGADA
	await _espera(0.6)
	while i < batalla.registro.size() and batalla.registro[i]["turno"] == turno_clave:
		if generacion != _generacion or not is_inside_tree():
			Engine.time_scale = velocidad
			return
		var siguiente: Dictionary = batalla.registro[i + 1] if i + 1 < batalla.registro.size() else {}
		if batalla.registro[i]["tipo"] != "fase":
			await _rep.mostrar(batalla.registro[i], siguiente, false)
		i += 1
	await _espera(0.5)
	Engine.time_scale = velocidad
	if generacion == _generacion:
		_hud.terminar(batalla.ganador, _resumen)


func _volver_al_principio() -> void:
	_tablero.reponer_obstaculos(estado.mapa)
	_rep.montar(false)
	_hud.empezar()


## Con ESPACIO mantenido, la fase del rival va a ×3.
func _acelerar(si: bool) -> void:
	if si and _velocidad_antes < 0.0:
		_velocidad_antes = Engine.time_scale
		Engine.time_scale = 3.0
	elif not si and _velocidad_antes >= 0.0:
		Engine.time_scale = _velocidad_antes
		_velocidad_antes = -1.0


func _espera(segundos: float) -> Signal:
	return get_tree().create_timer(segundos).timeout
