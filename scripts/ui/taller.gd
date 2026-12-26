class_name Taller
extends Control
# El Taller (docs/reglamento.md, ≈15 s): descartar de 0 a 4 piezas y recibir
# otras tantas; 2 rondas como máximo; "¡Escotilla cerrada!" para terminar
# antes. Cuando todos han cerrado (o se acaba el tiempo) las piezas quedan
# fijas. Los bots piensan unos segundos (BotTaller) y en la fila de abajo se
# ve cuándo cambia piezas cada uno y cuándo cierra.

signal terminado

var partida: EstadoPartida
var indice_jugador: int = 0

var cartas: Array[CartaPieza] = []
var _peso: BarraPeso
var _cabecera: PanelContainer
var _tiempo: Label
var _boton_cambiar: Button
var _boton_cerrar: Button
var _tiempo_restante: float = Constantes.TALLER_DURACION_SEGUNDOS
var _ocupado: bool = false
var _terminado: bool = false
var _bots: Dictionary = {}  ## índice de jugador -> BotTaller
var _esperas: Dictionary = {}  ## índice de jugador -> segundos hasta su próxima decisión
var _tapas_rivales: Array[Array] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	ControlesTactiles.pedir(self, [] as Array[Dictionary], Vector2(3, 52))  # II bajo el reloj
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if partida == null:
		partida = EstadoPartida.new()
		partida.repartir()
	_cabecera = Estilo.montar_pantalla(self, "CAMBIA LO QUE QUIERAS", "TALLER")

	var panel_tiempo := Estilo.contenedor_panel(Paleta.SUELO_CLARO, Paleta.ACERO_MEDIO)
	var columna_tiempo := VBoxContainer.new()
	columna_tiempo.add_theme_constant_override("separation", 0)
	columna_tiempo.add_child(Estilo.etiqueta("TIEMPO", Estilo.LETRA, Paleta.ACERO_LUZ))
	_tiempo = Estilo.etiqueta(Estilo.formato_tiempo(_tiempo_restante), Estilo.LETRA_TITULO, Paleta.BLANCO)
	columna_tiempo.add_child(_tiempo)
	panel_tiempo.add_child(columna_tiempo)
	panel_tiempo.position = Vector2(14, 8)
	add_child(panel_tiempo)

	var botones := VBoxContainer.new()
	botones.add_theme_constant_override("separation", 3)
	botones.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	botones.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	botones.position = Vector2(-14, 8)
	_boton_cambiar = Estilo.boton("CAMBIAR", Paleta.ROJO_SOMBRA)
	_boton_cambiar.pressed.connect(_cambiar)
	_boton_cerrar = Estilo.boton("¡ESCOTILLA CERRADA!", Paleta.OLIVA_SOMBRA)
	_boton_cerrar.pressed.connect(_cerrar_escotilla)
	botones.add_child(_boton_cambiar)
	botones.add_child(_boton_cerrar)
	add_child(botones)

	PantallaPiezas.crear_cartas(self, cartas)
	var piezas: Array[Pieza] = partida.jugadores[indice_jugador].piezas
	var roles := CalculoTanque.roles(piezas)
	for i in cartas.size():
		cartas[i].mostrar_pieza(piezas[i], roles[i])
		cartas[i].pulsada.connect(_al_pulsar_carta)
	_peso = PantallaPiezas.crear_peso(self)
	_peso.poner_peso(PantallaPiezas.peso_de(piezas), false)
	_tapas_rivales = PantallaPiezas.crear_rivales(self, partida, indice_jugador)

	_rng.randomize()
	partida.escotilla_cerrada.connect(_al_cerrar_escotilla)
	for i in partida.jugadores.size():
		var jugador: EstadoPartida.Jugador = partida.jugadores[i]
		if i == indice_jugador or jugador.es_humano:
			continue
		_bots[i] = BotTaller.new(PerfilBot.por_nombre(jugador.perfil))
		_esperas[i] = _espera_bot()
	_actualizar_botones()


func _process(delta: float) -> void:
	if _terminado:
		return
	_tiempo_restante = maxf(0.0, _tiempo_restante - delta)
	_tiempo.text = Estilo.formato_tiempo(_tiempo_restante)
	_tiempo.add_theme_color_override(
		"font_color", Paleta.ROJO_LUZ if _tiempo_restante <= 5.0 else Paleta.BLANCO
	)
	_pensar_bots(delta)
	if _tiempo_restante <= 0.0:
		partida.cerrar_todas()
	if partida.todos_cerrados() and not _ocupado:
		_terminar()


func _espera_bot() -> float:
	return _rng.randf_range(Constantes.BOT_TALLER_ESPERA_MINIMA, Constantes.BOT_TALLER_ESPERA_MAXIMA)


func _pensar_bots(delta: float) -> void:
	for i: int in _bots:
		if not partida.puede_cambiar(i):
			continue
		_esperas[i] -= delta
		if _esperas[i] > 0.0:
			continue
		var bot: BotTaller = _bots[i]
		var posiciones := bot.decidir(partida.jugadores[i].piezas)
		if posiciones.is_empty():
			partida.cerrar_escotilla(i)
			continue
		partida.cambiar(i, posiciones)
		_esperas[i] = _espera_bot()
		Sonido.tocar("descarte", -8.0, _rng.randf_range(0.9, 1.1))
		for posicion in posiciones:
			var tapa: ColorRect = _tapas_rivales[i][posicion]
			var destello := create_tween()
			destello.tween_property(tapa, "color", Paleta.ORO_LUZ, 0.1)
			destello.tween_property(tapa, "color", Paleta.ACERO_SOMBRA, 0.5)


func _al_cerrar_escotilla(i: int) -> void:
	if i == indice_jugador:
		_anunciar_mi_cierre()
		return
	Sonido.tocar("escotilla", -6.0)
	for tapa: ColorRect in _tapas_rivales[i]:
		create_tween().tween_property(tapa, "color", Paleta.OLIVA_MEDIO, 0.2)


func _anunciar_mi_cierre() -> void:
	while _ocupado:
		await get_tree().process_frame
	if _terminado:
		return
	for carta in cartas:
		if carta.seleccionada:
			carta.poner_seleccionada(false)
	Sonido.tocar("escotilla")
	Estilo.anuncio(self, "¡ESCOTILLA CERRADA!", Paleta.ORO_LUZ, 120, 0.7)
	# los bots que sigan pensando se dan prisa
	for i: int in _esperas:
		_esperas[i] = minf(_esperas[i], _rng.randf_range(0.3, 1.0))
	_actualizar_botones()


func _al_pulsar_carta(carta: CartaPieza) -> void:
	if _ocupado or _terminado or not partida.puede_cambiar(indice_jugador):
		return
	carta.poner_seleccionada(not carta.seleccionada)
	_actualizar_botones()


func _posiciones_seleccionadas() -> Array[int]:
	var posiciones: Array[int] = []
	for i in cartas.size():
		if cartas[i].seleccionada:
			posiciones.append(i)
	return posiciones


func _actualizar_botones() -> void:
	var jugador: EstadoPartida.Jugador = partida.jugadores[indice_jugador]
	var ronda: int = mini(jugador.rondas_taller + 1, Constantes.RONDAS_TALLER_MAXIMO)
	if jugador.escotilla_cerrada:
		Estilo.cambiar_cabecera(_cabecera, "ESPERANDO A LOS DEMÁS...", "TALLER")
	else:
		Estilo.cambiar_cabecera(
			_cabecera, "CAMBIA PIEZAS · RONDA %d/%d" % [ronda, Constantes.RONDAS_TALLER_MAXIMO], "TALLER"
		)
	_boton_cambiar.disabled = (
		_ocupado or not partida.puede_cambiar(indice_jugador) or _posiciones_seleccionadas().is_empty()
	)
	_boton_cerrar.disabled = _ocupado or _terminado or jugador.escotilla_cerrada


func _cambiar() -> void:
	var posiciones := _posiciones_seleccionadas()
	if posiciones.is_empty() or _ocupado:
		return
	_ocupado = true
	_actualizar_botones()
	Sonido.tocar("descarte")
	# las descartadas se van hacia abajo
	var salida := create_tween().set_parallel()
	for i in posiciones:
		salida.tween_property(cartas[i], "position:y", 300.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_IN
		)
	await salida.finished
	partida.cambiar(indice_jugador, posiciones)
	Sonido.tocar("carta")
	var piezas: Array[Pieza] = partida.jugadores[indice_jugador].piezas
	var roles := CalculoTanque.roles(piezas)
	# las nuevas llegan todas a la vez en abanico (≈1 s)
	var llegada := create_tween().set_parallel()
	for orden in posiciones.size():
		var i: int = posiciones[orden]
		var carta := cartas[i]
		carta.poner_seleccionada(false)
		carta.mostrar_pieza(piezas[i], roles[i])
		carta.position = Vector2(240 - CartaPieza.ANCHO / 2.0, 300)
		carta.rotation_degrees = -20.0 + orden * 12.0
		var destino := Vector2(_x_de_carta(i), PantallaPiezas.Y_CARTAS)
		var duracion: float = Constantes.TALLER_ABANICO_SEGUNDOS * (0.6 + 0.1 * orden)
		llegada.tween_property(carta, "position", destino, duracion).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
		llegada.tween_property(carta, "rotation_degrees", 0.0, duracion)
	await llegada.finished
	PantallaPiezas.actualizar_roles(cartas, piezas)
	_peso.poner_peso(PantallaPiezas.peso_de(piezas))
	_ocupado = false
	_actualizar_botones()


func _x_de_carta(i: int) -> float:
	var total: int = 4 * CartaPieza.ANCHO + 3 * PantallaPiezas.SEPARACION
	return floori((480 - total) / 2.0) + i * (CartaPieza.ANCHO + PantallaPiezas.SEPARACION)


func _cerrar_escotilla() -> void:
	if _ocupado:
		return
	partida.cerrar_escotilla(indice_jugador)


func _terminar() -> void:
	if _terminado:
		return
	_terminado = true
	_actualizar_botones()
	await get_tree().create_timer(1.1, false).timeout
	terminado.emit()
