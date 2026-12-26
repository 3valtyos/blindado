class_name Minimapa
extends Control
# Minimapa de la guerra: la arena en pequeño (obstáculos de Arena) y un punto
# por tanque: tú en blanco, tu tripulación en azul y la otra en rojo.

const LADO: int = 56

var arena: Arena
var jugador: Tanque
var _textura: ImageTexture


func preparar(p_arena: Arena) -> void:
	arena = p_arena
	custom_minimum_size = Vector2(LADO, LADO)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_textura = ImageTexture.create_from_image(arena.imagen_minimapa)
	arena.obstaculo_roto.connect(func(_rect: Rect2) -> void: _textura.update(arena.imagen_minimapa))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if arena == null:
		return
	draw_rect(Rect2(Vector2(-1, -1), size + Vector2(2, 2)), Paleta.ACERO_MEDIO, false)
	draw_texture_rect(_textura, Rect2(Vector2.ZERO, size), false)
	for nodo in get_tree().get_nodes_in_group("tanques"):
		var tanque := nodo as Tanque
		if tanque == null or not tanque.is_inside_tree():
			continue
		var punto := _a_mapa(tanque.global_position)
		var color: Color = Paleta.AZUL_LUZ if tanque.equipo == 0 else Paleta.ROJO_LUZ
		if tanque == jugador:
			color = Paleta.BLANCO
		draw_rect(Rect2(punto - Vector2(1, 1), Vector2(3, 3)), color)


func _a_mapa(posicion: Vector3) -> Vector2:
	var mitad: float = arena.lado / 2.0
	return Vector2(
		floorf((posicion.x + mitad) / arena.lado * LADO), floorf((posicion.z + mitad) / arena.lado * LADO)
	)
