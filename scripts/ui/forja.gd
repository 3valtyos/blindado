class_name Forja
extends Control
# La Forja (docs/reglamento.md: "Rondas y Forja"), entre ronda y ronda. Cada
# tanque de la tripulación que ha perdido elige 1 de 3 aleaciones y la pieza
# que la recibe (máximo 2 distintas por tanque). Varias piezas con la misma
# aleación la acumulan: aquí se ve el "×2 → ×3".
# Si tu tripulación ha ganado, ves cómo forjan los rivales.

signal terminado

const Y_OFERTAS: int = 64
const ANCHO_OFERTA: int = 136
const ALTO_OFERTA: int = 34
const Y_CARTAS: int = 104

var partida: EstadoPartida
var indice_jugador: int = 0

var cartas: Array[CartaPieza] = []
var _ofertas: Array[String] = []
var _botones_oferta: Array[Button] = []
var _elegida: String = ""
var _instruccion: Label
var _registro: Label
var _tiempo: Label
var _tiempo_restante: float = Constantes.FORJA_DURACION_SEGUNDOS
var _pendientes: Array[int] = []  ## jugadores que aún no han forjado
var _esperas: Dictionary = {}  ## índice de bot -> segundos hasta que elige
var _bots: Dictionary = {}  ## índice de bot -> BotForja
var _rng := RandomNumberGenerator.new()
var _saliendo: bool = false


func _ready() -> void:
	ControlesTactiles.pedir(self, [] as Array[Dictionary], Vector2(3, 52))  # II bajo el reloj
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if partida == null:
		partida = EstadoPartida.new()
		partida.repartir()
		partida.registrar_ronda(0)
	_rng.randomize()
	var r := partida.rondas_ganadas
	Estilo.montar_pantalla(self, "RONDA %d  ·  AZUL %d - %d ROJA" % [partida.rondas_jugadas(), r[0], r[1]], "LA FORJA")
	_crear_tiempo()
	_instruccion = _etiqueta_centrada(50, Paleta.ACERO_LUZ)
	_registro = _etiqueta_centrada(250, Paleta.BLANCO)

	PantallaPiezas.crear_cartas(self, cartas)
	var piezas: Array[Pieza] = _piezas_jugador()
	var roles := CalculoTanque.roles(piezas)
	for i in cartas.size():
		cartas[i].position.y = Y_CARTAS
		cartas[i].mostrar_pieza(piezas[i], roles[i])
		cartas[i].pulsada.connect(_al_pulsar_carta)

	_pendientes = partida.indices_en_forja()
	for i in _pendientes:
		var jugador: EstadoPartida.Jugador = partida.jugadores[i]
		if i == indice_jugador or jugador.es_humano:
			continue
		_bots[i] = BotForja.new(PerfilBot.por_nombre(jugador.perfil))
		_esperas[i] = _rng.randf_range(Constantes.FORJA_BOT_ESPERA_MINIMA, Constantes.FORJA_BOT_ESPERA_MAXIMA)
	if _pendientes.has(indice_jugador):
		_ofertas = Aleaciones.ofertas(piezas, _rng)
		_crear_ofertas()
		_instruccion.text = "ELIGE UNA ALEACIÓN"
		if _ofertas.is_empty():
			_pendientes.erase(indice_jugador)
	else:
		var equipo: int = partida.ultimo_perdedor
		_instruccion.text = "LA TRIPULACIÓN %s ESTÁ FORJANDO..." % ("AZUL" if equipo == 0 else "ROJA")
		_tiempo.get_parent().get_parent().visible = false


func _process(delta: float) -> void:
	if _saliendo:
		return
	for i: int in _esperas.keys():
		_esperas[i] -= delta
		if _esperas[i] <= 0.0:
			_esperas.erase(i)
			_forjar_bot(i)
	if _pendientes.has(indice_jugador):
		_tiempo_restante = maxf(0.0, _tiempo_restante - delta)
		_tiempo.text = Estilo.formato_tiempo(_tiempo_restante)
		if _tiempo_restante <= 0.0:
			_elegir_por_el_jugador()
	if _pendientes.is_empty():
		_salir()


func _piezas_jugador() -> Array[Pieza]:
	return partida.jugadores[indice_jugador].piezas


# --- montaje -----------------------------------------------------------------

func _crear_tiempo() -> void:
	var panel := Estilo.contenedor_panel(Paleta.SUELO_CLARO, Paleta.ACERO_MEDIO)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	columna.add_child(Estilo.etiqueta("TIEMPO", Estilo.LETRA, Paleta.ACERO_LUZ))
	_tiempo = Estilo.etiqueta(Estilo.formato_tiempo(_tiempo_restante), Estilo.LETRA_TITULO, Paleta.BLANCO)
	columna.add_child(_tiempo)
	panel.add_child(columna)
	panel.position = Vector2(14, 8)
	add_child(panel)


func _etiqueta_centrada(y: float, color: Color) -> Label:
	var label := Estilo.etiqueta_sombra("", Estilo.LETRA, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.position.y = y
	add_child(label)
	return label


func _crear_ofertas() -> void:
	var piezas := _piezas_jugador()
	var tiene := Aleaciones.contar(piezas)
	var separacion: int = 8
	var total: int = _ofertas.size() * ANCHO_OFERTA + (_ofertas.size() - 1) * separacion
	var x0: int = floori((480 - total) / 2.0)
	for i in _ofertas.size():
		var nombre: String = _ofertas[i]
		var datos: Dictionary = Constantes.ALEACIONES[nombre]
		var boton := Button.new()
		boton.focus_mode = Control.FOCUS_NONE
		boton.position = Vector2(x0 + i * (ANCHO_OFERTA + separacion), Y_OFERTAS)
		boton.size = Vector2(ANCHO_OFERTA, ALTO_OFERTA)
		_estilo_oferta(boton, nombre, false)
		var columna := VBoxContainer.new()
		columna.add_theme_constant_override("separation", 0)
		columna.position = Vector2(5, 3)
		columna.size = Vector2(ANCHO_OFERTA - 10, ALTO_OFERTA - 6)
		columna.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fila := HBoxContainer.new()
		fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var titulo := Estilo.etiqueta(datos["nombre"], Estilo.LETRA, ColorAleacion.de(nombre))
		titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var antes: int = tiene.get(nombre, 0)
		var por := Estilo.etiqueta(
			"×%d → ×%d" % [antes, antes + 1] if antes > 0 else "NUEVA", Estilo.LETRA, Paleta.ORO_LUZ
		)
		fila.add_child(titulo)
		fila.add_child(por)
		columna.add_child(fila)
		columna.add_child(Estilo.etiqueta(datos["texto"], Estilo.LETRA, Paleta.ACERO_LUZ))
		boton.add_child(columna)
		boton.pressed.connect(_elegir_oferta.bind(nombre))
		add_child(boton)
		_botones_oferta.append(boton)
		# entran de una en una, con rebote
		boton.pivot_offset = boton.size / 2.0
		boton.scale = Vector2(0.2, 0.2)
		var tween := create_tween()
		tween.tween_interval(0.08 * i)
		tween.tween_property(boton, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _estilo_oferta(boton: Button, nombre: String, marcada: bool) -> void:
	var borde: Color = ColorAleacion.de(nombre)
	var normal := Estilo.panel(Paleta.SUELO_OSCURO if marcada else Paleta.SUELO_CLARO, borde if marcada else Paleta.ACERO_MEDIO, 2 if marcada else 1)
	var encima := Estilo.panel(Paleta.SUELO_OSCURO, borde, 2)
	boton.add_theme_stylebox_override("normal", normal)
	boton.add_theme_stylebox_override("hover", encima)
	boton.add_theme_stylebox_override("pressed", encima)


# --- el jugador --------------------------------------------------------------

func _elegir_oferta(nombre: String) -> void:
	if not _pendientes.has(indice_jugador):
		return
	Sonido.tocar("boton")
	_elegida = nombre
	for i in _botones_oferta.size():
		_estilo_oferta(_botones_oferta[i], _ofertas[i], _ofertas[i] == nombre)
		_botones_oferta[i].position.y = Y_OFERTAS - (3 if _ofertas[i] == nombre else 0)
	var validas := Aleaciones.posiciones_validas(_piezas_jugador(), nombre)
	for i in cartas.size():
		cartas[i].poner_destino(validas.has(i), true)
	_instruccion.text = "ELIGE LA PIEZA PARA %s" % Constantes.ALEACIONES[nombre]["nombre"]


func _al_pulsar_carta(carta: CartaPieza) -> void:
	if _elegida == "" or not carta.seleccionable or not _pendientes.has(indice_jugador):
		return
	_forjar_jugador(cartas.find(carta), _elegida)


func _elegir_por_el_jugador() -> void:
	var eleccion := BotForja.new(PerfilBot.por_nombre("prudente")).elegir(_piezas_jugador(), _ofertas)
	if eleccion.is_empty():
		_pendientes.erase(indice_jugador)
		return
	_forjar_jugador(eleccion["posicion"], eleccion["aleacion"])


func _forjar_jugador(posicion: int, nombre: String) -> void:
	if not partida.forjar(indice_jugador, posicion, nombre):
		return
	_pendientes.erase(indice_jugador)
	for boton in _botones_oferta:
		boton.disabled = true
		boton.modulate = Color(0.6, 0.6, 0.65)
	for carta in cartas:
		carta.poner_destino(false, false)
	_instruccion.text = "¡FORJADO!"
	_instruccion.add_theme_color_override("font_color", Paleta.ORO_LUZ)
	var carta := cartas[posicion]
	carta.poner_aleacion(nombre)
	_animar_acumulado(carta, nombre)


## "×2 → ×3" encima de la carta: el número viejo y luego el nuevo, de golpe.
func _animar_acumulado(carta: CartaPieza, nombre: String) -> void:
	var despues: int = Aleaciones.contar(_piezas_jugador()).get(nombre, 1)
	var label := Estilo.etiqueta_sombra("×%d" % (despues - 1), Estilo.LETRA_GIGANTE, ColorAleacion.de(nombre))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.size = Vector2(CartaPieza.ANCHO, 40)
	label.position = carta.position + Vector2(0, 40)
	label.pivot_offset = label.size / 2.0
	add_child(label)
	Sonido.tocar("acople")
	var tween := create_tween()
	if despues > 1:
		tween.tween_property(label, "scale", Vector2(1.3, 1.3), 0.12)
		tween.tween_property(label, "scale", Vector2.ONE, 0.18)
		tween.tween_interval(0.25)
	tween.tween_callback(func() -> void: label.text = "×%d" % despues)
	tween.tween_property(label, "scale", Vector2(2.0, 2.0), 0.08)
	tween.tween_property(label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(carta, "scale", Vector2(1.1, 1.1), 0.1)
	tween.tween_property(carta, "scale", Vector2.ONE, 0.2)
	tween.tween_interval(0.6)
	tween.tween_property(label, "modulate:a", 0.0, 0.3)
	tween.tween_callback(label.queue_free)


# --- bots --------------------------------------------------------------------

func _forjar_bot(indice: int) -> void:
	var piezas: Array[Pieza] = partida.jugadores[indice].piezas
	var bot: BotForja = _bots[indice]
	var eleccion := bot.elegir(piezas, Aleaciones.ofertas(piezas, _rng))
	_pendientes.erase(indice)
	if eleccion.is_empty() or not partida.forjar(indice, eleccion["posicion"], eleccion["aleacion"]):
		return
	var nombre: String = eleccion["aleacion"]
	var cuenta: int = Aleaciones.contar(piezas).get(nombre, 1)
	_registro.text = "%s FORJA %s ×%d" % [partida.jugadores[indice].nombre, Constantes.ALEACIONES[nombre]["nombre"], cuenta]
	_registro.add_theme_color_override("font_color", ColorAleacion.de(nombre))
	_registro.pivot_offset = Vector2(240, 6)
	_registro.scale = Vector2(1.4, 1.4)
	create_tween().tween_property(_registro, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
	Sonido.tocar("carta")


func _salir() -> void:
	_saliendo = true
	await get_tree().create_timer(Constantes.FORJA_SALIDA_SEGUNDOS).timeout
	terminado.emit()
