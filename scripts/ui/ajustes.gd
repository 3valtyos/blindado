class_name Ajustes
extends Node
# Opciones del jugador que se guardan entre partidas
# (user://ajustes.cfg): la pantalla completa (F11 la cambia en cualquier
# momento; el juego arranca en pantalla completa), el volumen (M silencia o
# vuelve a dar sonido en cualquier momento) y si ya se vio la guía de la
# primera batalla del Modo Estrategia.
# El nodo es el autoload "Opciones"; los demás usan las funciones estáticas.

const RUTA: String = "user://ajustes.cfg"
const PASOS_VOLUMEN: Array[int] = [100, 75, 50, 25, 0]  ## lo que recorre el botón SONIDO

static var pantalla_completa: bool = true
static var guia_estrategia_vista: bool = false
static var volumen: int = 100  ## 0..100; 0 = sin sonido
static var _volumen_antes: int = 100  ## para volver al quitar el silencio
static var _botones_sonido: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var archivo := ConfigFile.new()
	if archivo.load(RUTA) == OK:
		pantalla_completa = archivo.get_value("pantalla", "completa", true)
		guia_estrategia_vista = archivo.get_value("guias", "estrategia", false)
		volumen = archivo.get_value("sonido", "volumen", 100)
	_aplicar()
	_aplicar_volumen()


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	if tecla.physical_keycode == KEY_F11:
		Ajustes.poner_pantalla_completa(not pantalla_completa)
		get_viewport().set_input_as_handled()
	elif tecla.physical_keycode == KEY_M:
		Ajustes.poner_volumen(_volumen_antes if volumen == 0 else 0)
		get_viewport().set_input_as_handled()


static func poner_pantalla_completa(valor: bool) -> void:
	pantalla_completa = valor
	_aplicar()
	_guardar("pantalla", "completa", pantalla_completa)


static func poner_volumen(valor: int) -> void:
	if volumen > 0:
		_volumen_antes = volumen
	volumen = clampi(valor, 0, 100)
	_aplicar_volumen()
	_guardar("sonido", "volumen", volumen)
	for boton: Variant in _botones_sonido:
		if is_instance_valid(boton):
			(boton as Button).text = texto_sonido()


static func texto_sonido() -> String:
	return "SONIDO: %s (M)" % ("NO" if volumen == 0 else "%d %%" % volumen)


## Un botón que va pasando por PASOS_VOLUMEN (para el menú y las pausas).
static func boton_sonido() -> Button:
	var boton := Estilo.boton(texto_sonido())
	boton.pressed.connect(func() -> void:
		var i := PASOS_VOLUMEN.find(volumen)
		Ajustes.poner_volumen(PASOS_VOLUMEN[(i + 1) % PASOS_VOLUMEN.size()])
		Sonido.tocar("boton"))
	# fuera los de pantallas que ya no existen (sin tipo: un botón borrado no es un Button)
	var vivos: Array[Button] = [boton]
	for viejo: Variant in _botones_sonido:
		if is_instance_valid(viejo):
			vivos.append(viejo)
	_botones_sonido = vivos
	return boton


static func _aplicar_volumen() -> void:
	AudioServer.set_bus_mute(0, volumen == 0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen, 1) / 100.0))


static func marcar_guia_estrategia_vista() -> void:
	guia_estrategia_vista = true
	_guardar("guias", "estrategia", true)


## Cambia un valor sin perder los demás.
static func _guardar(seccion: String, clave: String, valor: Variant) -> void:
	var archivo := ConfigFile.new()
	archivo.load(RUTA)
	archivo.set_value(seccion, clave, valor)
	archivo.save(RUTA)


static func _aplicar() -> void:
	# "-- --ventana" al lanzar Godot fuerza ventana (para capturas y pruebas).
	if DisplayServer.get_name() == "headless" or OS.get_cmdline_user_args().has("--ventana"):
		return
	if pantalla_completa:
		# exclusiva: la ventana mide justo lo que la pantalla (la normal deja
		# 1-2 px menos en Windows y el juego se veía más pequeño)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		var tamano := Vector2i(1440, 810)
		DisplayServer.window_set_size(tamano)
		var pantalla := DisplayServer.screen_get_usable_rect()
		DisplayServer.window_set_position(pantalla.position + (pantalla.size - tamano) / 2)
