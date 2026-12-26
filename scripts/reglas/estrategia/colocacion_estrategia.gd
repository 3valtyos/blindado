class_name ColocacionEstrategia
extends RefCounted
# Dónde pone el jugador cada tanque desplegado y hacia dónde mira. En la
# batalla ya no hay órdenes: cada turno mandas tú a cada tanque.

var tanque: TanqueEstrategia
var casilla: Vector2i
var mira: Vector2i


func _init(p_tanque: TanqueEstrategia, p_casilla: Vector2i, p_mira: Vector2i) -> void:
	tanque = p_tanque
	casilla = p_casilla
	mira = p_mira
