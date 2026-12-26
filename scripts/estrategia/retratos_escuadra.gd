class_name RetratosEscuadra
extends Control
# Abajo, en tu fase: un retrato por cada uno de tus tanques, con su nombre,
# su vida y sus puntos de acción (azul = mover, rojo = disparar). El elegido
# va con borde dorado, el que tiene el ratón se levanta y los que ya han
# acabado salen en gris. Al pulsar uno, se elige ese tanque.

signal elegido(id: int)

const ANCHO: int = 66
const ALTO: int = 22
const HUECO: int = 3

var _ids: Array[int] = []
var _datos: Array[Dictionary] = []  ## por retrato: {nombre, vida, maximo, mover, disparar, activa}
var _elegido: int = -1
var _encima: int = -1
var _nombres: Array[Label] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false


## Pone los retratos de los tanques vivos del lado 0.
func poner(batalla: BatallaEstrategia, elegido_ahora: int) -> void:
	_elegido = elegido_ahora
	_ids.clear()
	_datos.clear()
	for unidad in batalla.vivas(0):
		_ids.append(unidad.id)
		_datos.append({
			"nombre": TextosTipo.nombre_corto(unidad.tanque), "vida": unidad.vida, "maximo": unidad.vida_maxima,
			"mover": batalla.puede_mover(unidad.id), "disparar": batalla.puede_disparar(unidad.id) and not unidad.recargando,
			"activa": unidad.activa(),
		})
	var total: int = _ids.size() * ANCHO + maxi(0, _ids.size() - 1) * HUECO
	size = Vector2(total, ALTO + 2)
	position = Vector2(roundi((474 - total) / 2.0), 244)
	while _nombres.size() < _ids.size():
		var etiqueta := Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.BLANCO)
		etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(etiqueta)
		_nombres.append(etiqueta)
	for i in _nombres.size():
		var etiqueta := _nombres[i]
		etiqueta.visible = i < _ids.size()
		if etiqueta.visible:
			etiqueta.text = _datos[i]["nombre"]
			etiqueta.add_theme_color_override("font_color", Paleta.BLANCO if _datos[i]["activa"] else Paleta.ACERO_MEDIO)
	visible = true
	_colocar_nombres()
	queue_redraw()


func ocultar() -> void:
	visible = false


func _gui_input(event: InputEvent) -> void:
	var raton := event as InputEventMouse
	if raton == null:
		return
	var i := _indice_en(raton.position)
	if i != _encima:
		_encima = i
		_colocar_nombres()
		queue_redraw()
	var boton := event as InputEventMouseButton
	if boton != null and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT and i >= 0:
		accept_event()
		elegido.emit(_ids[i])


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _encima >= 0:
		_encima = -1
		_colocar_nombres()
		queue_redraw()


func _indice_en(punto: Vector2) -> int:
	for i in _ids.size():
		if _caja(i).grow(1.0).has_point(punto):
			return i
	return -1


func _caja(i: int) -> Rect2:
	var y: float = 0.0 if i == _encima else 2.0
	return Rect2(Vector2(i * (ANCHO + HUECO), y), Vector2(ANCHO, ALTO))


func _colocar_nombres() -> void:
	for i in _ids.size():
		var caja := _caja(i)
		_nombres[i].position = caja.position + Vector2(4, 1)


func _draw() -> void:
	for i in _ids.size():
		var caja := _caja(i)
		var datos := _datos[i]
		var activa: bool = datos["activa"]
		var borde: Color = Paleta.ORO_LUZ if _ids[i] == _elegido else (Paleta.BLANCO if i == _encima else Paleta.CONTORNO)
		draw_rect(caja.grow(1.0), Paleta.CONTORNO)
		draw_rect(caja, borde)
		draw_rect(caja.grow(-1.0), Paleta.AZUL_SOMBRA if activa else Paleta.SUELO_OSCURO)
		# vida
		var barra := Rect2(caja.position + Vector2(4, 14), Vector2(ANCHO - 21, 3))
		draw_rect(barra.grow(1.0), Paleta.CONTORNO)
		draw_rect(Rect2(barra.position, Vector2(roundi(barra.size.x * float(datos["vida"]) / maxf(1.0, datos["maximo"])), 3)), Paleta.AZUL_LUZ if activa else Paleta.ACERO_MEDIO)
		# puntos de acción
		var x: float = caja.end.x - 13
		for clave: String in ["mover", "disparar"]:
			var color: Color = (Paleta.AZUL_LUZ if clave == "mover" else Paleta.ROJO_LUZ) if datos[clave] and activa else Paleta.ACERO_SOMBRA
			draw_rect(Rect2(Vector2(x, caja.position.y + 12), Vector2(5, 5)), Paleta.CONTORNO)
			draw_rect(Rect2(Vector2(x + 1, caja.position.y + 13), Vector2(3, 3)), color)
			x += 6
