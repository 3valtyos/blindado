class_name TrazoRuta
extends Control
# La línea roja que enseña por dónde irá un tanque al moverse: una línea de
# puntos con contorno oscuro cuyos puntos avanzan hacia el destino, un aro
# al principio y una diana que late al final, con una flecha hacia donde
# quedará mirando y lo que cuesta el camino («3/4»). Recibe los puntos ya en
# la pantalla (el centro de cada casilla). Se dibuja en píxeles enteros.

const SEPARACION: float = 6.0
const PUNTO: int = 3
const VELOCIDAD: float = 14.0  ## píxeles por segundo que avanzan los puntos

var _puntos: PackedVector2Array = PackedVector2Array()
var _avance: float = 0.0
var _coste: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_coste = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.BLANCO)
	_coste.visible = false
	add_child(_coste)


## "coste" y "maximo": lo que gasta el camino y todo lo que puede moverse.
func poner(puntos: PackedVector2Array, coste: int = 0, maximo: int = 0) -> void:
	_puntos = puntos
	_coste.visible = maximo > 0 and puntos.size() >= 2
	if _coste.visible:
		_coste.text = "%d/%d" % [coste, maximo]
		_coste.add_theme_color_override("font_color", Paleta.ORO_LUZ if coste == maximo else Paleta.BLANCO)
		_coste.size = _coste.get_minimum_size()
		_coste.position = (puntos[-1] + Vector2(-_coste.size.x / 2.0, 9)).round()
	queue_redraw()


func quitar() -> void:
	_puntos = PackedVector2Array()
	_coste.visible = false
	queue_redraw()


func _process(delta: float) -> void:
	if _puntos.size() >= 2:
		_avance = fmod(_avance + delta * VELOCIDAD, SEPARACION)
		queue_redraw()


func _draw() -> void:
	if _puntos.size() < 2:
		return
	var latido: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 120.0)
	# primero todos los contornos y después el rojo, para que se unan
	for paso in 2:
		var resto: float = SEPARACION - _avance
		for i in _puntos.size() - 1:
			var a := _puntos[i]
			var b := _puntos[i + 1]
			var largo := a.distance_to(b)
			var d := resto
			while d < largo:
				_punto(a.lerp(b, d / largo), PUNTO, paso)
				d += SEPARACION
			resto = d - largo
	_aro(_puntos[0], 4, Paleta.ROJO_LUZ)
	_diana(_puntos[-1], 5 + roundi(latido))
	_flecha(_puntos[-1], (_puntos[-1] - _puntos[-2]).normalized())


func _punto(centro: Vector2, lado: int, paso: int) -> void:
	var esquina := (centro - Vector2(lado, lado) / 2.0).round()
	if paso == 0:
		draw_rect(Rect2(esquina - Vector2.ONE, Vector2(lado + 2, lado + 2)), Paleta.CONTORNO)
	else:
		draw_rect(Rect2(esquina, Vector2(lado, lado)), Paleta.ROJO_MEDIO)
		draw_rect(Rect2(esquina, Vector2(lado - 1, 1)), Paleta.ROJO_LUZ)


## Un aro cuadrado de píxeles con contorno.
func _aro(centro: Vector2, radio: int, color: Color) -> void:
	var c := centro.round()
	var exterior := Rect2(c - Vector2(radio + 1, radio + 1), Vector2(radio * 2 + 3, radio * 2 + 3))
	draw_rect(exterior, Paleta.CONTORNO, false, 3.0)
	draw_rect(Rect2(c - Vector2(radio, radio), Vector2(radio * 2 + 1, radio * 2 + 1)), color, false, 1.0)


## La diana del destino: aro rojo, centro claro y cuatro muescas.
func _diana(centro: Vector2, radio: int) -> void:
	var c := centro.round()
	_aro(c, radio, Paleta.ROJO_MEDIO)
	draw_rect(Rect2(c - Vector2(2, 2), Vector2(5, 5)), Paleta.CONTORNO)
	draw_rect(Rect2(c - Vector2(1, 1), Vector2(3, 3)), Paleta.BLANCO)
	for direccion: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var muesca := c + direccion * (radio + 3)
		draw_rect(Rect2(muesca - Vector2(1, 1), Vector2(3, 3)), Paleta.CONTORNO)
		draw_rect(Rect2(muesca, Vector2(1, 1)), Paleta.ROJO_LUZ)


## Flecha pequeña más allá de la diana: hacia dónde quedará mirando.
func _flecha(centro: Vector2, hacia: Vector2) -> void:
	var punta := (centro + hacia * 13.0).round()
	var lado := Vector2(-hacia.y, hacia.x)
	var forma := PackedVector2Array([punta + hacia * 3.0, punta - hacia * 3.0 + lado * 4.0, punta - hacia * 3.0 - lado * 4.0])
	var sombra := PackedVector2Array([punta + hacia * 5.0, punta - hacia * 4.0 + lado * 6.0, punta - hacia * 4.0 - lado * 6.0])
	draw_colored_polygon(sombra, Paleta.CONTORNO)
	draw_colored_polygon(forma, Paleta.ORO_LUZ)
