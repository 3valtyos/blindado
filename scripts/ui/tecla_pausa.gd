class_name TeclaPausa
extends Node
# ESC (o Start en el mando) abre y cierra la pausa. Va en su propio nodo
# porque tiene que seguir escuchando con el juego en pausa.

signal pulsada


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("tecla_pausa")  # en móvil, ControlesTactiles pone el botón II


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode == KEY_ESCAPE:
		pulsada.emit()
		get_viewport().set_input_as_handled()
