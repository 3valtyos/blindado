class_name CapaMira
extends Control
# Lo que se dibuja encima de la guerra a pantalla completa:
# - la mirilla en el ratón: sus marcas se abren con la dispersión real del
#   cañón (Puntería) a esa distancia, y se ponen rojas si el cañón se bloquea;
# - un aspa blanca un instante cuando aciertas;
# - un punto rojo donde la bala chocaría con un muro si saliera recta (con
#   Rebote, también el tramo rebotado, a trazos);
# - flechas en el borde hacia los tanques que no se ven;
# - un marco rojo un instante cuando te dan.

const PIXELES_ALTO: float = 270.0
const MARGEN_FLECHAS: float = 14.0

var jugador: Tanque
var _acierto: float = 0.0
var _golpe: float = 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func acierto() -> void:
	_acierto = 0.15


func golpe() -> void:
	_golpe = 0.3


func _process(delta: float) -> void:
	_acierto = maxf(0.0, _acierto - delta)
	_golpe = maxf(0.0, _golpe - delta)
	queue_redraw()


func _draw() -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	_dibujar_flechas(camara)
	if _golpe > 0.0 and fmod(_golpe, 0.1) > 0.04:
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Paleta.ROJO_MEDIO, false, 2.0)
	var tactil := ControlesTactiles.activo()
	if is_instance_valid(jugador) and jugador.activo and (Input.mouse_mode == Input.MOUSE_MODE_HIDDEN or tactil):
		if tactil and not jugador.mando.apuntando:
			return
		_dibujar_choque(camara)
		_dibujar_mirilla(camara)


func _dibujar_mirilla(camara: Camera3D) -> void:
	# con los dedos la mirilla va al punto que apunta el joystick, no al ratón
	var raton := get_local_mouse_position().round()
	if ControlesTactiles.activo():
		raton = camara.unproject_position(jugador.mando.apuntar_a).round()
	var color: Color = Paleta.BRASA if jugador.calor.bloqueado else Paleta.ORO_LUZ
	var distancia: float = 0.0
	if jugador.mando.apuntando:
		var hacia := jugador.mando.apuntar_a - jugador.global_position
		distancia = Vector2(hacia.x, hacia.z).length()
	var abertura: float = distancia * tan(deg_to_rad(jugador.dispersion_grados()))
	var hueco: float = clampf(roundf(abertura / (camara.size / PIXELES_ALTO)), 2.0, 30.0)
	for direccion: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var desde := raton + direccion * hueco
		_linea_con_sombra(desde, desde + direccion * 4.0, color)
	draw_rect(Rect2(raton, Vector2.ONE), color)
	if _acierto > 0.0:
		for diagonal: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			_linea_con_sombra(raton + diagonal * 3.0, raton + diagonal * 6.0, Paleta.BLANCO)


func _dibujar_choque(camara: Camera3D) -> void:
	var rebotes: int = jugador.cualidades.aleacion("rebote") * Constantes.REBOTE_POR_PIEZA
	var salida := jugador.canon_punta.global_position
	var camino := Bala.trayectoria(jugador.get_world_3d(), salida, jugador.direccion_disparo(), rebotes)
	var puntos: Array[Vector3] = camino["puntos"]
	var choques: int = camino["choques"]
	for i in puntos.size():
		var punto := camara.unproject_position(puntos[i]).round()
		if i > 0:
			# tramo rebotado, a trazos
			var antes := camara.unproject_position(puntos[i - 1]).round()
			_trazos(antes, punto, Color(Paleta.AZUL_LUZ, 0.8))
		if i < choques:
			_marca_choque(punto)


## Punto rojo con un aspa pequeña, que late un poco.
func _marca_choque(punto: Vector2) -> void:
	var lado: float = 2.0 if fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25 else 3.0
	draw_rect(Rect2(punto - Vector2(2, 2), Vector2(5, 5)), Paleta.CONTORNO)
	draw_rect(Rect2(punto - Vector2(1, 1), Vector2(3, 3)), Paleta.ROJO_LUZ)
	for diagonal: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
		draw_line(punto + diagonal * (lado + 1.0), punto + diagonal * (lado + 3.0), Paleta.ROJO_MEDIO, 1.0)


func _trazos(desde: Vector2, hasta: Vector2, color: Color) -> void:
	var largo := desde.distance_to(hasta)
	var paso: float = 6.0
	var direccion := (hasta - desde).normalized()
	var recorrido: float = 0.0
	while recorrido < largo:
		var fin: float = minf(recorrido + 3.0, largo)
		draw_line(desde + direccion * recorrido, desde + direccion * fin, color, 1.0)
		recorrido += paso


func _linea_con_sombra(desde: Vector2, hasta: Vector2, color: Color) -> void:
	draw_line(desde + Vector2(1, 1), hasta + Vector2(1, 1), Paleta.CONTORNO, 1.0)
	draw_line(desde, hasta, color, 1.0)


func _dibujar_flechas(camara: Camera3D) -> void:
	if size.x < MARGEN_FLECHAS * 4.0 or size.y < MARGEN_FLECHAS * 4.0:
		return
	var zona := Rect2(Vector2.ZERO, size).grow(-MARGEN_FLECHAS)
	var centro := size / 2.0
	for nodo in get_tree().get_nodes_in_group("tanques"):
		var tanque := nodo as Tanque
		if tanque == null or tanque == jugador or not tanque.is_inside_tree():
			continue
		var punto := camara.unproject_position(tanque.global_position + Vector3.UP * 0.5)
		if zona.has_point(punto):
			continue
		var hacia := (punto - centro).normalized()
		# llevar el punto al borde de la zona
		var escala: float = minf(
			absf((zona.size.x / 2.0) / hacia.x) if absf(hacia.x) > 0.001 else INF,
			absf((zona.size.y / 2.0) / hacia.y) if absf(hacia.y) > 0.001 else INF
		)
		var borde := (centro + hacia * escala).round()
		var color: Color = Paleta.AZUL_LUZ if tanque.equipo == 0 else Paleta.ROJO_LUZ
		var lado := Vector2(-hacia.y, hacia.x)
		var punta := borde + hacia * 5.0
		var puntos := PackedVector2Array([punta, borde + lado * 4.0, borde - lado * 4.0])
		draw_colored_polygon(puntos, Paleta.CONTORNO)
		draw_colored_polygon(PackedVector2Array([punta - hacia, borde + lado * 3.0, borde - lado * 3.0]), color)
