class_name PantallaMano
extends Control
# Reparto y Taller del Modo Estrategia. Primero la intro de la ronda
# (IntroRonda: cae la caja sobre la maqueta del mapa). De la caja salen tus 5
# tanques (6 si perdiste la ronda anterior) boca abajo, se colocan en abanico
# y se dan la vuelta. La báscula dice cuánto pesan tus 4 mejores (con franja
# dorada) y qué te da ese peso. Taller: marca hasta 2 y CAMBIAR los manda al
# desguace y trae otros de la caja, una vez por ronda. Cada carta tiene su
# «!» con lo que tiene de especial.

signal terminado

const Y_CARTAS: float = 108.0
const SEPARACION: float = 76.0
const CAIDA_ABANICO: float = 1.5  ## píxeles que bajan las cartas de los lados

var estado: EstadoEstrategia
var _tarjetas: Array[TarjetaTanque] = []
var _tablero: TableroVista
var _sombra: ColorRect
var _ui: Control
var _cabecera: PanelContainer
var _fila: Control
var _bascula: BasculaPeso
var _cambiar: Button
var _seguir: Button
var _ayuda: Label
var _salida: Vector2 = Vector2(240, 135)
var _repartiendo: bool = true


func _ready() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	_tablero = TableroVista.new()
	add_child(_tablero)
	_tablero.montar(estado.mapa)
	_sombra = ColorRect.new()
	_sombra.color = Color(Paleta.CONTORNO, 0.62)
	_sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	_sombra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sombra.modulate.a = 0.0
	add_child(_sombra)
	_montar_interfaz()
	var capa_intro := Control.new()
	capa_intro.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa_intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(capa_intro)
	var intro := IntroRonda.new(_tablero, capa_intro, estado.ronda, estado.mapa.titulo())
	add_child(intro)
	await intro.reproducir()
	_salida = intro.punto_salida()
	_mostrar_interfaz()
	_repartir()


func _montar_interfaz() -> void:
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.modulate.a = 0.0
	add_child(_ui)
	var arriba := Estilo.franja_peligro(4)
	arriba.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_ui.add_child(arriba)
	var abajo := Estilo.franja_peligro(4)
	abajo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	abajo.offset_top = -4
	_ui.add_child(abajo)
	_cabecera = Estilo.cabecera("RONDA %d · MAPA %s" % [estado.ronda, estado.mapa.titulo()], "TU MANO")
	_cabecera.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_cabecera.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cabecera.position.y = 8
	_ui.add_child(_cabecera)
	var marcador := Estilo.etiqueta_sombra("TÚ %d - %d RIVAL" % [estado.victorias[0], estado.victorias[1]], Estilo.LETRA, Paleta.ARENA_LUZ)
	marcador.position = Vector2(10, 12)
	_ui.add_child(marcador)
	_bascula = BasculaPeso.new()
	_bascula.position = Vector2((size.x - BasculaPeso.ANCHO) / 2.0, 64)
	_ui.add_child(_bascula)
	_fila = Control.new()
	_fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_fila)
	_ayuda = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ACERO_LUZ)
	_ayuda.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.position.y = 229
	_ui.add_child(_ayuda)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	botones.custom_minimum_size = Vector2(216, 0)
	botones.position = Vector2(size.x / 2.0 - 108, 243)
	_cambiar = Estilo.boton("CAMBIAR", Paleta.ROJO_SOMBRA)
	_cambiar.custom_minimum_size.x = 104
	_cambiar.pressed.connect(_al_cambiar)
	_seguir = Estilo.boton("A COLOCAR ->", Paleta.OLIVA_SOMBRA)
	_seguir.custom_minimum_size.x = 104
	_seguir.pressed.connect(_terminar)
	botones.add_child(_cambiar)
	botones.add_child(_seguir)
	_ui.add_child(botones)
	_cambiar.disabled = true
	_seguir.disabled = true


func _mostrar_interfaz() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_sombra, "modulate:a", 1.0, 0.4)
	tween.tween_property(_ui, "modulate:a", 1.0, 0.3)
	tween.tween_property(_cabecera, "position:y", 8.0, 0.35).from(-50.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _repartir() -> void:
	var mano := estado.mano(0)
	for i in mano.size():
		var tarjeta := _nueva_tarjeta(mano[i])
		_tarjetas.append(tarjeta)
		_lanzar(tarjeta, i, mano.size(), 0.35)
		Sonido.tocar("carta", -6.0, 0.9 + 0.05 * i)
		await get_tree().create_timer(0.13).timeout
	await get_tree().create_timer(0.5).timeout
	_repartiendo = false
	_seguir.disabled = false
	if mano.size() > Constantes.ESTRATEGIA_TANQUES_POR_REPARTO:
		Estilo.anuncio(_ui, "¡+1 TANQUE POR PERDER!", Paleta.ORO_LUZ, 186, 1.2)
	_actualizar()


func _nueva_tarjeta(tanque: TanqueEstrategia) -> TarjetaTanque:
	var tarjeta := TarjetaTanque.new(tanque)
	tarjeta.pulsada.connect(_al_pulsar)
	tarjeta.mouse_entered.connect(_encima.bind(tarjeta, true))
	tarjeta.mouse_exited.connect(_encima.bind(tarjeta, false))
	_fila.add_child(tarjeta)
	return tarjeta


## La carta sale de la caja, vuela girando a su sitio del abanico y se voltea.
func _lanzar(tarjeta: TarjetaTanque, i: int, total: int, segundos: float) -> void:
	tarjeta.position = _salida - tarjeta.size / 2.0
	tarjeta.scale = Vector2(0.3, 0.3)
	var tween := tarjeta.create_tween().set_parallel()
	tween.tween_property(tarjeta, "position", _sitio(i, total), segundos).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(tarjeta, "scale", Vector2.ONE, segundos)
	tarjeta.voltear(segundos)


func _sitio(i: int, total: int) -> Vector2:
	var desde_centro: float = i - (total - 1) / 2.0
	var x: float = size.x / 2.0 + desde_centro * SEPARACION - TarjetaTanque.ANCHO / 2.0
	return Vector2(roundf(x), roundf(Y_CARTAS + desde_centro * desde_centro * CAIDA_ABANICO))


## Al pasar el ratón la carta se endereza, crece y se pone delante.
func _encima(tarjeta: TarjetaTanque, dentro: bool) -> void:
	if _repartiendo or not is_instance_valid(tarjeta):
		return
	var i := _tarjetas.find(tarjeta)
	if i < 0:
		return
	# sube 4 px (en píxeles enteros: escalarla emborronaba el pixel art)
	tarjeta.z_index = 10 if dentro else 0
	var sitio := _sitio(i, _tarjetas.size())
	if tarjeta.marcada:
		sitio.y -= 8.0
	tarjeta.create_tween().tween_property(tarjeta, "position:y", sitio.y - (4.0 if dentro else 0.0), 0.08)
	if dentro:
		Sonido.tocar("boton", -16.0, 1.6)


func _al_pulsar(tarjeta: TarjetaTanque) -> void:
	if _repartiendo or not estado.puede_taller(0):
		return
	if not tarjeta.marcada and _marcadas().size() >= Constantes.ESTRATEGIA_TALLER_MAXIMO:
		Sonido.tocar("descarte", -8.0, 0.7)
		tarjeta.destellar()
		return
	tarjeta.poner_marcada(not tarjeta.marcada, "DESGUACE")
	Sonido.tocar("boton", -6.0)
	_actualizar()


func _marcadas() -> Array[TanqueEstrategia]:
	var lista: Array[TanqueEstrategia] = []
	for tarjeta in _tarjetas:
		if tarjeta.marcada:
			lista.append(tarjeta.tanque)
	return lista


## Taller: las marcadas se van al desguace (abajo a la izquierda, dando
## vueltas) y de la caja llegan otras boca abajo que se dan la vuelta.
func _al_cambiar() -> void:
	var descartes := _marcadas()
	if descartes.is_empty():
		return
	_cambiar.disabled = true
	_repartiendo = true
	var nuevos := estado.taller(0, descartes)
	for k in descartes.size():
		var i: int = -1
		for j in _tarjetas.size():
			if _tarjetas[j].tanque == descartes[k]:
				i = j
		var vieja := _tarjetas[i]
		vieja.z_index = 20
		var sale := vieja.create_tween().set_parallel()
		sale.tween_property(vieja, "position", Vector2(-30, size.y + 10), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		sale.tween_property(vieja, "scale", Vector2(0.4, 0.4), 0.45)
		sale.chain().tween_callback(vieja.queue_free)
		Sonido.tocar("descarte", -6.0)
		await get_tree().create_timer(0.2).timeout
		var nueva := _nueva_tarjeta(nuevos[k])
		_tarjetas[i] = nueva
		_lanzar(nueva, i, _tarjetas.size(), 0.4)
		Sonido.tocar("carta", -6.0, 1.1)
		await get_tree().create_timer(0.35).timeout
	await get_tree().create_timer(0.3).timeout
	Estilo.anuncio(_ui, "¡TALLER!", Paleta.ORO_LUZ, 186, 0.6)
	for tarjeta in _tarjetas:
		tarjeta.seleccionable = false
	_repartiendo = false
	_actualizar()


func _actualizar() -> void:
	var marcadas := _marcadas().size()
	_cambiar.disabled = _repartiendo or marcadas == 0 or not estado.puede_taller(0)
	_cambiar.text = "CAMBIAR %d" % marcadas if marcadas > 0 else "CAMBIAR"
	if estado.puede_taller(0):
		_ayuda.text = "TALLER: PULSA HASTA %d TANQUES PARA CAMBIARLOS · ! = QUÉ HACE" % Constantes.ESTRATEGIA_TALLER_MAXIMO
	else:
		_ayuda.text = "TALLER USADO · ELIGES TUS 4 AL COLOCAR"
	var mejor := BotColocacion.elegir(estado.mano(0))
	for tarjeta in _tarjetas:
		tarjeta.poner_destacada(tarjeta.tanque in mejor)
	_bascula.poner(EjercitoEstrategia.peso(mejor))


func _terminar() -> void:
	if _repartiendo:
		return
	_seguir.disabled = true
	_cambiar.disabled = true
	if estado.puede_taller(0):
		estado.taller(0, [] as Array[TanqueEstrategia])
	Sonido.tocar("boton")
	terminado.emit()
