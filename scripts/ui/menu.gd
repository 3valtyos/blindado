class_name Menu
extends Control
# Menú principal: título, un tanque girando sobre su trozo de arena y los
# botones JUGAR (que deja elegir modo), CÓMO SE JUEGA, PANTALLA COMPLETA y
# SALIR. Todo a 480×270.

const ESCENA_PARTIDA: String = "res://scenes/partida.tscn"
const ESCENA_ESTRATEGIA: String = "res://scenes/estrategia/partida_estrategia.tscn"
const ESCENA_TANQUE: PackedScene = preload("res://scenes/guerra/tanque.tscn")
const LETRA_LOGO: int = 48

var _boton_pantalla: Button
var _ayuda: Control
var _elegir_modo: ElegirModo
var _saliendo: bool = false
var _velo: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fondo := ColorRect.new()
	fondo.color = Paleta.CONTORNO
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fondo)

	add_child(_crear_diorama())

	var arriba := Estilo.franja_peligro(4)
	arriba.set_anchors_preset(Control.PRESET_TOP_WIDE)
	add_child(arriba)
	var abajo := Estilo.franja_peligro(4)
	abajo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	abajo.offset_top = -4
	add_child(abajo)

	var logo := Estilo.etiqueta_sombra("BLINDADO", LETRA_LOGO, Paleta.ORO_LUZ)
	logo.add_theme_constant_override("shadow_offset_x", 2)
	logo.add_theme_constant_override("shadow_offset_y", 2)
	logo.position = Vector2(22, 26)
	add_child(logo)
	var lema := Estilo.etiqueta_sombra("TANQUES · DOS CONTRA DOS", Estilo.LETRA, Paleta.ARENA_LUZ)
	lema.position = Vector2(26, 76)
	add_child(lema)

	var botones := VBoxContainer.new()
	botones.add_theme_constant_override("separation", 5)
	botones.position = Vector2(26, 104)
	botones.custom_minimum_size = Vector2(150, 0)
	var jugar := Estilo.boton("JUGAR", Paleta.OLIVA_SOMBRA)
	jugar.add_theme_font_size_override("font_size", Estilo.LETRA_TITULO)
	jugar.pressed.connect(func() -> void: _elegir_modo.visible = true)
	botones.add_child(jugar)
	var ayuda := Estilo.boton("CÓMO SE JUEGA")
	ayuda.pressed.connect(func() -> void: _ayuda.visible = true)
	botones.add_child(ayuda)
	_boton_pantalla = Estilo.boton("")
	_boton_pantalla.pressed.connect(
		func() -> void:
			Ajustes.poner_pantalla_completa(not Ajustes.pantalla_completa)
			_actualizar_boton_pantalla()
	)
	botones.add_child(_boton_pantalla)
	_boton_pantalla.visible = not OS.has_feature("mobile")
	botones.add_child(Ajustes.boton_sonido())
	var salir := Estilo.boton("SALIR", Paleta.ROJO_SOMBRA)
	salir.pressed.connect(func() -> void: get_tree().quit())
	salir.visible = not OS.has_feature("web")  # en el navegador no se puede cerrar
	botones.add_child(salir)
	add_child(botones)
	_actualizar_boton_pantalla()
	var creditos := Creditos.new()
	creditos.visible = false
	var boton_creditos := Button.new()
	boton_creditos.flat = true
	boton_creditos.text = "CRÉDITOS · V" + str(ProjectSettings.get_setting("application/config/version", ""))
	boton_creditos.add_theme_font_size_override("font_size", Estilo.LETRA)
	boton_creditos.add_theme_color_override("font_color", Paleta.ACERO_MEDIO)
	boton_creditos.add_theme_color_override("font_hover_color", Paleta.ORO_LUZ)
	boton_creditos.pressed.connect(func() -> void: creditos.visible = true)
	boton_creditos.size = boton_creditos.get_minimum_size()
	boton_creditos.position = Vector2(476 - boton_creditos.size.x, 270 - 6 - boton_creditos.size.y)
	add_child(boton_creditos)
	add_child(creditos)

	var pie := Estilo.etiqueta("F11 PANTALLA COMPLETA · M SONIDO · ESC PAUSA", Estilo.LETRA, Paleta.ACERO_MEDIO)
	pie.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	pie.offset_top = -20
	pie.offset_bottom = -8
	pie.offset_left = 26
	pie.visible = not ControlesTactiles.activo()
	add_child(pie)

	_ayuda = _crear_ayuda()
	_ayuda.visible = false
	add_child(_ayuda)
	_elegir_modo = ElegirModo.new()
	_elegir_modo.visible = false
	_elegir_modo.modo_elegido.connect(_jugar)
	add_child(_elegir_modo)

	_velo = ColorRect.new()
	_velo.color = Paleta.CONTORNO
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_velo)
	var entrada := create_tween()
	entrada.tween_property(_velo, "modulate:a", 0.0, 0.8)
	# el logo cae con un pequeño rebote
	logo.position.y -= 40
	entrada.parallel().tween_property(logo, "position:y", 26.0, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(
		Tween.EASE_OUT
	)


func _crear_diorama() -> Control:
	var visor := VisorModelo.new()
	visor.tamano_camara = 7.0
	visor.altura_mirada = 0.5
	visor.velocidad_giro = 0.25
	visor.position = Vector2(196, 18)
	visor.size = Vector2(284, 240)
	var raiz := Node3D.new()
	var losa := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(6, 0.3, 6)
	losa.mesh = caja
	losa.position.y = -0.15
	losa.material_override = load("res://scenes/guerra/suelo_material.tres")
	raiz.add_child(losa)
	for datos: Array in [
		["cobertura_sacos", Vector3(-1.6, 0, -2.2), 0.0],
		["cobertura_bidon", Vector3(2.2, 0, -1.6), 0.0],
		["cobertura_bidon", Vector3(2.4, 0, -0.9), 0.5],
		["cobertura_valla", Vector3(-2.3, 0, 1.4), 90.0],
	]:
		var deco := MeshInstance3D.new()
		deco.mesh = load("res://assets/modelos/%s.obj" % datos[0])
		deco.material_override = load("res://shaders/voxel.tres")
		deco.position = datos[1]
		deco.rotation_degrees.y = datos[2]
		raiz.add_child(deco)
	var tanque: Tanque = ESCENA_TANQUE.instantiate()
	tanque.piloto = Tanque.Piloto.NINGUNO
	var piezas: Array[Pieza] = [Pieza.new(8, 10), Pieza.new(8, 10), Pieza.new(5, 7), Pieza.new(1, 1)]
	tanque.configurar("", 0, "oliva", CalculoTanque.calcular(piezas))
	raiz.add_child(tanque)
	tanque.activo = false
	visor.poner_nodo(raiz)
	return visor


func _crear_ayuda() -> Control:
	var capa := Control.new()
	capa.set_anchors_preset(Control.PRESET_FULL_RECT)
	var velo := ColorRect.new()
	velo.color = Color(Paleta.CONTORNO, 0.85)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	capa.add_child(velo)
	var panel := Estilo.contenedor_panel(Paleta.SUELO_OSCURO, Paleta.ACERO_MEDIO)
	panel.position = Vector2(40, 22)
	panel.custom_minimum_size = Vector2(400, 226)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 2)
	columna.add_child(Estilo.etiqueta("CÓMO SE JUEGA", Estilo.LETRA_TITULO, Paleta.ORO_LUZ))
	var lineas: Array[String] = [
		"1. REPARTO: TOCA CADA PIEZA PARA DESCUBRIRLA.",
		"2. TALLER: CAMBIA LAS QUE NO TE GUSTEN (2 RONDAS).",
		"3. DESPLIEGUE: MIRA LAS CUALIDADES DE LOS 4 TANQUES.",
		"4. GUERRA: %d S. GANA LA TRIPULACIÓN QUE QUEDE EN PIE." % int(Constantes.GUERRA_DURACION_SEGUNDOS),
		"",
		"WASD MOVER · RATÓN APUNTAR · CLIC O ESPACIO DISPARAR",
		"SHIFT TURBO (CON DOBLE ACOPLE) · Q/E GIRAR CÁMARA",
		"MANDO: STICKS MOVER Y APUNTAR · RT DISPARAR · LT TURBO",
		"MÓVIL: IZQUIERDA MUEVE · DERECHA APUNTA (A FONDO DISPARA)",
		"PIEZAS ALTAS: MÁS VIDA. PIEZAS BAJAS: MÁS PUNTERÍA.",
		"PESO PERFECTO: 31 T. PIEZAS IGUALES: ESCUDO.",
		"SI DISPARAS SIN PARAR, EL CAÑÓN SE BLOQUEA 3 S.",
	]
	for linea in lineas:
		columna.add_child(Estilo.etiqueta(linea, Estilo.LETRA, Paleta.BLANCO if linea.length() > 0 and linea[0].is_valid_int() else Paleta.ARENA_LUZ))
	var cerrar := Estilo.boton("ENTENDIDO", Paleta.OLIVA_SOMBRA)
	cerrar.size_flags_horizontal = Control.SIZE_SHRINK_END
	cerrar.pressed.connect(func() -> void: capa.visible = false)
	columna.add_child(cerrar)
	panel.add_child(columna)
	capa.add_child(panel)
	return capa


func _process(_delta: float) -> void:
	# F11 también la cambia: mantener el texto del botón al día.
	if _boton_pantalla.text != _texto_pantalla():
		_actualizar_boton_pantalla()


func _texto_pantalla() -> String:
	return "PANTALLA COMPLETA: %s" % ("SÍ" if Ajustes.pantalla_completa else "NO")


func _actualizar_boton_pantalla() -> void:
	_boton_pantalla.text = _texto_pantalla()


func _jugar(modo: String) -> void:
	if _saliendo:
		return
	_saliendo = true
	var salida := create_tween()
	salida.tween_property(_velo, "modulate:a", 1.0, 0.6)
	await salida.finished
	get_tree().change_scene_to_file(ESCENA_PARTIDA if modo == "normal" else ESCENA_ESTRATEGIA)
