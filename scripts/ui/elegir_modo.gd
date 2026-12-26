class_name ElegirModo
extends Control
# Lo que sale al pulsar JUGAR: los dos modos en tarjetas grandes con su
# maqueta 3D viva. La enfocada se ensancha y la otra se encoge y se apaga.
# Con ratón o con teclado (← → para elegir, ENTER para jugar, ESC para
# volver). Avisa con señales; no cambia escenas.

signal modo_elegido(modo: String)  ## "normal" o "estrategia"

const FONDO: Shader = preload("res://shaders/fondo_plano.gdshader")
const MARGEN: float = 16.0
const SEPARACION: float = 8.0
const ANCHO_SIN_FOCO: float = 176.0
const ARRIBA_TARJETAS: float = 42.0

var _tarjetas: Array[TarjetaModo] = []
var _foco: int = 0
var _aviso: Label
var _ayuda: Label
var _eligiendo: bool = false


func _ready() -> void:
	# el menú no siempre tiene tamaño de Control: ocupa la pantalla a mano
	position = Vector2.ZERO
	size = get_viewport_rect().size
	var fondo := ColorRect.new()
	var sombreado := ShaderMaterial.new()
	sombreado.shader = FONDO
	sombreado.set_shader_parameter("fondo", Paleta.CONTORNO)
	sombreado.set_shader_parameter("linea", Paleta.SUELO_OSCURO)
	sombreado.set_shader_parameter("punto", Paleta.SUELO_CLARO)
	fondo.material = sombreado
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)
	var arriba := Estilo.franja_peligro(4)
	arriba.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(arriba)
	var abajo := Estilo.franja_peligro(4)
	abajo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	abajo.offset_top = -4
	add_child(abajo)

	var titulo := Estilo.etiqueta_sombra("ELIGE MODO", Estilo.LETRA_TITULO, Paleta.ORO_LUZ)
	titulo.position = Vector2(MARGEN, 10)
	add_child(titulo)
	var subtitulo := Estilo.etiqueta("¿DISPARAS TÚ O MANDAS TÚ?", Estilo.LETRA, Paleta.ACERO_LUZ)
	subtitulo.position = Vector2(MARGEN + 2, 30)
	add_child(subtitulo)

	_tarjetas.append(TarjetaModo.new(
		"normal", "NORMAL", "2 VS 2", Paleta.OLIVA_SOMBRA, Paleta.OLIVA_LUZ,
		["2-3 MIN", "PIEZAS", "AL MEJOR DE 5"] as Array[String],
		"TÚ CONDUCES Y DISPARAS", DioramasModo.normal(), 6.5, false
	))
	_tarjetas.append(TarjetaModo.new(
		"estrategia", "ESTRATEGIA", "1 VS 1", Paleta.AZUL_SOMBRA, Paleta.AZUL_LUZ,
		["6-8 MIN", "TANQUES", "AL MEJOR DE 3"] as Array[String],
		"TÚ COLOCAS Y ELLOS LUCHAN", DioramasModo.estrategia(), 4.6, false
	))
	for tarjeta in _tarjetas:
		tarjeta.enfocada.connect(func(t: TarjetaModo) -> void: _enfocar(_tarjetas.find(t)))
		tarjeta.elegida.connect(func(t: TarjetaModo) -> void: _elegir(_tarjetas.find(t)))
		add_child(tarjeta)

	_aviso = Estilo.etiqueta("", Estilo.LETRA, Paleta.ORO_LUZ)
	_aviso.position = Vector2(MARGEN, 244)
	add_child(_aviso)
	# la ayuda y el aviso comparten sitio: el aviso la tapa un rato
	_ayuda = Estilo.etiqueta("FLECHAS ELEGIR · ENTER JUGAR · ESC VOLVER", Estilo.LETRA, Paleta.ACERO_MEDIO)
	_ayuda.position = Vector2(MARGEN, 244)
	add_child(_ayuda)
	var volver := Estilo.boton("VOLVER")
	volver.position = Vector2(404, 244)
	volver.pressed.connect(cerrar)
	add_child(volver)
	visibility_changed.connect(func() -> void: if visible: _entrar())


func _entrar() -> void:
	_eligiendo = false
	_avisar("")
	_enfocar(_foco, true)
	# las tarjetas suben desde abajo con rebote, una tras otra
	for i in _tarjetas.size():
		var tarjeta := _tarjetas[i]
		tarjeta.position.y = size.y + 10.0
		tarjeta.modulate.a = 1.0
		var tween := create_tween()
		tween.tween_interval(0.07 * i)
		tween.tween_property(tarjeta, "position:y", ARRIBA_TARJETAS, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func cerrar() -> void:
	visible = false


func _enfocar(indice: int, de_golpe: bool = false) -> void:
	if _eligiendo:
		return
	if indice != _foco and not de_golpe:
		Sonido.tocar("carta", -10.0, 1.2)
	_foco = indice
	var x: float = MARGEN
	for i in _tarjetas.size():
		var tarjeta := _tarjetas[i]
		var ancho: float = TarjetaModo.ANCHO_MAXIMO if i == _foco else ANCHO_SIN_FOCO
		tarjeta.poner_foco(i == _foco, de_golpe)
		if de_golpe:
			tarjeta.position.x = x
			tarjeta.size.x = ancho
		else:
			var tween := create_tween().set_parallel()
			tween.tween_property(tarjeta, "position:x", x, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tween.tween_property(tarjeta, "size:x", ancho, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		x += ancho + SEPARACION


func _elegir(indice: int) -> void:
	if _eligiendo:
		return
	if indice != _foco:
		_enfocar(indice)
		return
	var tarjeta := _tarjetas[indice]
	if tarjeta.en_obras:
		Sonido.tocar("descarte", -6.0)
		_avisar("EL MODO ESTRATEGIA AÚN NO SE PUEDE JUGAR: ¡PRONTO!")
		return
	_eligiendo = true
	Sonido.tocar("boton")
	tarjeta.destellar()
	# las demás se van por abajo
	for otra in _tarjetas:
		if otra != tarjeta:
			create_tween().tween_property(otra, "position:y", size.y + 10.0, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await get_tree().create_timer(0.35).timeout
	modo_elegido.emit(tarjeta.modo)


func _avisar(texto: String) -> void:
	_aviso.text = texto
	_ayuda.visible = texto.is_empty()


func _unhandled_key_input(evento: InputEvent) -> void:
	if not visible or not evento.is_pressed():
		return
	if evento.is_action_pressed("ui_left"):
		_enfocar(maxi(0, _foco - 1))
	elif evento.is_action_pressed("ui_right"):
		_enfocar(mini(_tarjetas.size() - 1, _foco + 1))
	elif evento.is_action_pressed("ui_accept"):
		_elegir(_foco)
	elif evento.is_action_pressed("ui_cancel"):
		cerrar()
	else:
		return
	get_viewport().set_input_as_handled()
