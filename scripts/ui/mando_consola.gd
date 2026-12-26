class_name MandoConsola
extends Node
# Juego con mando (Xbox, PlayStation, Steam Deck...). En todas las pantallas
# el mando hace de ratón y teclado, así que vale para los menús, el Taller y
# el Modo Estrategia sin tocarlos:
#   stick izquierdo -> puntero    A -> clic    B -> clic derecho
#   Start -> ESC (pausa)          LB / RB -> Q / E (girar la cámara)
#   Y -> ESPACIO (acelerar)       Select -> M (sonido)
# En la guerra, mientras pilotas (grupo "pilotando"), el stick y A los lee
# ControlJugador para conducir y disparar; aquí solo quedan Start, LB y RB.
# El nodo es el autoload "Pad".

const ZONA_MUERTA: float = 0.2
const VELOCIDAD_PUNTERO: float = 260.0  ## píxeles (de 480x270) por segundo, stick a fondo
const TECLAS: Dictionary = {
	JOY_BUTTON_START: KEY_ESCAPE,
	JOY_BUTTON_LEFT_SHOULDER: KEY_Q,
	JOY_BUTTON_RIGHT_SHOULDER: KEY_E,
	JOY_BUTTON_Y: KEY_SPACE,
	JOY_BUTTON_BACK: KEY_M,
}
const CLICS: Dictionary = {
	JOY_BUTTON_A: MOUSE_BUTTON_LEFT,
	JOY_BUTTON_B: MOUSE_BUTTON_RIGHT,
}

var _resto: Vector2 = Vector2.ZERO  ## fracción de píxel pendiente


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


## Lo que marca un stick (con zona muerta), de -1 a 1 por eje.
static func stick(eje_x: JoyAxis, eje_y: JoyAxis) -> Vector2:
	var valor := Vector2.ZERO
	for dispositivo in Input.get_connected_joypads():
		var este := Vector2(Input.get_joy_axis(dispositivo, eje_x), Input.get_joy_axis(dispositivo, eje_y))
		if este.length() > valor.length():
			valor = este
	if valor.length() < ZONA_MUERTA:
		return Vector2.ZERO
	return valor.limit_length(1.0) * inverse_lerp(ZONA_MUERTA, 1.0, minf(valor.length(), 1.0)) / valor.length()


## ¿Algún mando tiene pulsado este botón?
static func boton(cual: JoyButton) -> bool:
	for dispositivo in Input.get_connected_joypads():
		if Input.is_joy_button_pressed(dispositivo, cual):
			return true
	return false


## ¿Algún mando aprieta este gatillo más de la mitad?
static func gatillo(eje: JoyAxis) -> bool:
	for dispositivo in Input.get_connected_joypads():
		if Input.get_joy_axis(dispositivo, eje) > 0.5:
			return true
	return false


func _pilotando() -> bool:
	return not get_tree().paused and get_tree().get_first_node_in_group("pilotando") != null


func _process(delta: float) -> void:
	if Input.get_connected_joypads().is_empty() or _pilotando():
		return
	var empuje := stick(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if empuje == Vector2.ZERO:
		_resto = Vector2.ZERO
		return
	if Input.mouse_mode == Input.MOUSE_MODE_HIDDEN:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var vista := get_viewport()
	_resto += empuje * VELOCIDAD_PUNTERO * delta
	var paso := _resto.round()
	_resto -= paso
	var destino := (vista.get_mouse_position() + paso).clamp(Vector2.ZERO, vista.get_visible_rect().size - Vector2.ONE)
	vista.warp_mouse(destino)


func _input(event: InputEvent) -> void:
	var boton_mando := event as InputEventJoypadButton
	if boton_mando == null:
		return
	if TECLAS.has(boton_mando.button_index):
		tecla(TECLAS[boton_mando.button_index], boton_mando.pressed)
	elif CLICS.has(boton_mando.button_index) and not _pilotando():
		_clic(CLICS[boton_mando.button_index], boton_mando.pressed)
	else:
		return
	# que no lo use además la GUI como ui_accept / ui_cancel
	get_viewport().set_input_as_handled()


## Hace como si se pulsara (o soltara) una tecla. Lo usan también los
## botones táctiles (ControlesTactiles).
static func tecla(codigo: Key, pulsada: bool) -> void:
	var evento := InputEventKey.new()
	evento.keycode = codigo
	evento.physical_keycode = codigo
	evento.pressed = pulsada
	Input.parse_input_event(evento)


func _clic(cual: MouseButton, pulsado: bool) -> void:
	var clic := InputEventMouseButton.new()
	clic.button_index = cual
	clic.pressed = pulsado
	# los eventos que entran por Input van en píxeles de la ventana, no de la vista
	var vista := get_viewport()
	clic.position = vista.get_final_transform() * vista.get_mouse_position()
	clic.global_position = clic.position
	if pulsado:
		clic.button_mask = MOUSE_BUTTON_MASK_LEFT if cual == MOUSE_BUTTON_LEFT else MOUSE_BUTTON_MASK_RIGHT
	Input.parse_input_event(clic)
