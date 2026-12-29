class_name ControlesTactiles
extends CanvasLayer
# Controles en pantalla para móvil (o en PC con --tactil, para probar).
# Los toques sueltos ya funcionan como clics (Godot los convierte), así que
# aquí solo va lo que en PC es teclado:
# - una columna (o fila) de botones: II (pausa, si hay partida) y los que
#   pida la pantalla actual con pedir() (girar la cámara, atrás...), donde
#   ella diga para no tapar nada; envían la tecla, y mantenerlos es
#   mantener la tecla;
# - en la guerra, mientras pilotas: dos joysticks que salen donde pones el
#   dedo (mitad izquierda mueve, mitad derecha apunta y dispara).
# Lee los toques directamente (cada dedo por su índice), porque el ratón
# simulado solo sigue al primero. El nodo es el autoload "Tactil".

const ORIGEN: Vector2 = Vector2(3, 26)  ## dónde va la columna si la pantalla no dice nada
const BOTON: Vector2 = Vector2(28, 22)
const SEPARACION: float = 4.0
const RADIO_JOYSTICK: float = 24.0
const UMBRAL_DISPARO: float = 0.45  ## stick derecho más lejos que esto: dispara
const RATON: int = -1  ## "dedo" del ratón al probar en PC

## Lo que marcan los joysticks (-1 a 1, y hacia abajo en pantalla es +y).
static var mover: Vector2 = Vector2.ZERO
static var apuntar: Vector2 = Vector2.ZERO
static var disparando: bool = false
static var _yo: ControlesTactiles

var _dibujo: Control
var _pedidos: Array[Dictionary] = []  ## {dueno, botones: [{texto, tecla}], origen, en_fila}
var _botones: Array[Dictionary] = []  ## los que se ven: {rect, texto, tecla, dedo}
var _sticks: Dictionary = {}  ## dedo -> {lado: "mover"/"apuntar", centro, punta}


func _ready() -> void:
	_yo = self
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = activo()
	_dibujo = Control.new()
	_dibujo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_dibujar)
	add_child(_dibujo)


## ¿Se juega con los dedos? En móvil siempre; en PC, con --tactil.
static func activo() -> bool:
	# en la web del móvil Godot no marca "mobile", sino web_android o web_ios
	return (
		OS.has_feature("mobile")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
		or "--tactil" in OS.get_cmdline_user_args()
	)


## La pantalla "dueno" quiere estos botones mientras exista, empezando en
## "origen" (en columna, o en fila). Cada uno: {"texto": "<", "tecla": KEY_Q}.
## Sin botones sirve para decir dónde va II. Sin dedos, no hace nada.
static func pedir(dueno: Node, botones: Array[Dictionary], origen: Vector2 = ORIGEN, en_fila: bool = false) -> void:
	if not is_instance_valid(_yo) or not activo():
		return
	_yo._pedidos.append({"dueno": dueno, "botones": botones, "origen": origen, "en_fila": en_fila})


func _process(_delta: float) -> void:
	if not visible:
		return
	_pedidos = _pedidos.filter(func(p: Dictionary) -> bool: return is_instance_valid(p["dueno"]) and (p["dueno"] as Node).is_inside_tree())
	# manda la última pantalla que pidió: sus botones y dónde van
	var pedido: Dictionary = _pedidos[-1] if not _pedidos.is_empty() else {"botones": [], "origen": ORIGEN, "en_fila": false}
	var quiero: Array[Dictionary] = []
	if get_tree().get_first_node_in_group("tecla_pausa") != null:
		quiero.append({"texto": "II", "tecla": KEY_ESCAPE})
	if not get_tree().paused:
		quiero.append_array(pedido["botones"])
	_poner_botones(quiero, pedido["origen"], pedido["en_fila"])
	if not _pilotando() and not _sticks.is_empty():
		_soltar_sticks()
	_dibujo.queue_redraw()


func _pilotando() -> bool:
	return not get_tree().paused and get_tree().get_first_node_in_group("pilotando") != null


## Rehace la columna si ha cambiado (los que siguen pulsados se conservan).
func _poner_botones(quiero: Array[Dictionary], origen: Vector2, en_fila: bool) -> void:
	var paso := Vector2(BOTON.x + SEPARACION, 0) if en_fila else Vector2(0, BOTON.y + SEPARACION)
	var iguales := quiero.size() == _botones.size()
	for i in mini(quiero.size(), _botones.size()):
		iguales = iguales and quiero[i]["tecla"] == _botones[i]["tecla"] and (_botones[i]["rect"] as Rect2).position == origen + paso * i
	if iguales:
		return
	for boton in _botones:
		if boton["dedo"] != null:
			MandoConsola.tecla(boton["tecla"], false)
	_botones.clear()
	for i in quiero.size():
		var rect := Rect2(origen + paso * i, BOTON)
		_botones.append({"rect": rect, "texto": quiero[i]["texto"], "tecla": quiero[i]["tecla"], "dedo": null})


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Los toques reales llegan con su índice en todas partes (también en la
	# web del móvil). El ratón que Godot simula desde el primer dedo se
	# ignora aquí: si no, ese dedo contaría dos veces y los demás no.
	var toque := event as InputEventScreenTouch
	var arrastre := event as InputEventScreenDrag
	var raton := event as InputEventMouseButton
	var raton_mueve := event as InputEventMouseMotion
	var simulado := event.device == InputEvent.DEVICE_ID_EMULATION
	if toque != null:
		_tocar(toque.index, _a_vista(toque.position), toque.pressed)
	elif arrastre != null:
		_arrastrar(arrastre.index, _a_vista(arrastre.position))
	elif not simulado and raton != null and raton.button_index == MOUSE_BUTTON_LEFT:
		if _tocar(RATON, raton.position, raton.pressed):
			get_viewport().set_input_as_handled()
	elif not simulado and raton_mueve != null and _sticks.has(RATON):
		_arrastrar(RATON, raton_mueve.position)


## Del píxel de la ventana al de la vista de 480 × 270.
func _a_vista(punto: Vector2) -> Vector2:
	return get_viewport().get_final_transform().affine_inverse() * punto


## Devuelve true si el toque era nuestro (un botón o un joystick).
func _tocar(dedo: int, punto: Vector2, pulsado: bool) -> bool:
	if not pulsado:
		for boton in _botones:
			if boton["dedo"] == dedo:
				boton["dedo"] = null
				MandoConsola.tecla(boton["tecla"], false)
				return true
		if _sticks.has(dedo):
			_sticks.erase(dedo)
			_leer_sticks()
			return true
		return false
	for boton in _botones:
		if (boton["rect"] as Rect2).grow(2.0).has_point(punto):
			boton["dedo"] = dedo
			MandoConsola.tecla(boton["tecla"], true)
			Sonido.tocar("boton", -12.0)
			return true
	if not _pilotando():
		return false
	var lado := "mover" if punto.x < get_viewport().get_visible_rect().size.x / 2.0 else "apuntar"
	for otro: Dictionary in _sticks.values():
		if otro["lado"] == lado:
			return false
	_sticks[dedo] = {"lado": lado, "centro": punto, "punta": punto}
	_leer_sticks()
	return true


func _arrastrar(dedo: int, punto: Vector2) -> void:
	if not _sticks.has(dedo):
		return
	var stick: Dictionary = _sticks[dedo]
	var desvio: Vector2 = (punto - stick["centro"]).limit_length(RADIO_JOYSTICK)
	stick["punta"] = stick["centro"] + desvio
	_leer_sticks()


func _leer_sticks() -> void:
	mover = Vector2.ZERO
	apuntar = Vector2.ZERO
	for stick: Dictionary in _sticks.values():
		var valor: Vector2 = (stick["punta"] - stick["centro"]) / RADIO_JOYSTICK
		if stick["lado"] == "mover":
			mover = valor if valor.length() > 0.15 else Vector2.ZERO
		else:
			apuntar = valor if valor.length() > 0.15 else Vector2.ZERO
	disparando = apuntar.length() > UMBRAL_DISPARO


func _soltar_sticks() -> void:
	_sticks.clear()
	_leer_sticks()


func _dibujar() -> void:
	var fuente := _dibujo.get_theme_default_font()
	for boton in _botones:
		var rect: Rect2 = boton["rect"]
		var pulsado: bool = boton["dedo"] != null
		_dibujo.draw_rect(rect.grow(1.0), Color(Paleta.CONTORNO, 0.8))
		_dibujo.draw_rect(rect, Color(Paleta.ORO_SOMBRA if pulsado else Paleta.ACERO_SOMBRA, 0.85))
		_dibujo.draw_rect(rect, Color(Paleta.ACERO_LUZ, 0.9), false, 1.0)
		var texto: String = boton["texto"]
		var ancho := fuente.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.LETRA).x
		var base := rect.position + Vector2((rect.size.x - ancho) / 2.0, rect.size.y / 2.0 + 4.0)
		_dibujo.draw_string(fuente, base.round(), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.LETRA, Paleta.BLANCO)
	if not _pilotando():
		return
	for stick: Dictionary in _sticks.values():
		var centro: Vector2 = stick["centro"]
		var color: Color = Paleta.ROJO_LUZ if stick["lado"] == "apuntar" and disparando else Paleta.ACERO_LUZ
		_dibujo.draw_arc(centro, RADIO_JOYSTICK, 0.0, TAU, 24, Color(color, 0.6), 1.0)
		_dibujo.draw_circle(stick["punta"], 7.0, Color(color, 0.5))
	# pistas de dónde tocar, cuando no hay dedos
	if _sticks.is_empty():
		var alto := _dibujo.size.y
		_dibujo.draw_string(fuente, Vector2(60, alto - 34), "MOVER", HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.LETRA, Color(Paleta.ACERO_LUZ, 0.5))
		_dibujo.draw_string(fuente, Vector2(_dibujo.size.x - 150, alto - 34), "APUNTAR Y DISPARAR", HORIZONTAL_ALIGNMENT_LEFT, -1, Estilo.LETRA, Color(Paleta.ACERO_LUZ, 0.5))
