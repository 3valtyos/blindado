class_name PantallaFinalEstrategia
extends Control
# Fin de una partida del Modo Estrategia: quién gana, el marcador de rondas y
# los botones REVANCHA y MENÚ.

signal revancha_pedida
signal menu_pedido

var estado: EstadoEstrategia


func _ready() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	var gano: bool = estado.ganador_partida() == 0
	Estilo.montar_pantalla(self, "MODO ESTRATEGIA", "FIN")
	var titulo := Estilo.etiqueta_sombra("¡VICTORIA!" if gano else "DERROTA", Estilo.LETRA_GIGANTE, Paleta.ORO_LUZ if gano else Paleta.ROJO_LUZ)
	titulo.set_anchors_preset(Control.PRESET_TOP_WIDE)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titulo.position.y = 84
	titulo.pivot_offset = Vector2(240, 20)
	titulo.scale = Vector2(0.3, 0.3)
	titulo.create_tween().tween_property(titulo, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	add_child(titulo)
	var marcador := Estilo.etiqueta_sombra("TÚ %d - %d RIVAL" % [estado.victorias[0], estado.victorias[1]], Estilo.LETRA_TITULO, Paleta.ARENA_LUZ)
	marcador.set_anchors_preset(Control.PRESET_TOP_WIDE)
	marcador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	marcador.position.y = 136
	add_child(marcador)
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	botones.position = Vector2(240 - 108, 186)
	var revancha := Estilo.boton("REVANCHA", Paleta.OLIVA_SOMBRA)
	revancha.custom_minimum_size.x = 104
	revancha.pressed.connect(func() -> void: revancha_pedida.emit())
	var menu := Estilo.boton("MENÚ")
	menu.custom_minimum_size.x = 104
	menu.pressed.connect(func() -> void: menu_pedido.emit())
	botones.add_child(revancha)
	botones.add_child(menu)
	add_child(botones)
	Sonido.tocar("victoria" if gano else "derrota")
