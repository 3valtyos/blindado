class_name CartelesGuerra
extends RefCounted
# Carteles del final de cada ronda y de la partida (al mejor de 5), y los
# pilotos del marcador de rondas. Los usa HudGuerra.


## Fila de pilotos de una tripulación: uno encendido por ronda ganada.
static func pilotos(equipo: int, ganadas: int) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 2)
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var encendido: Color = Paleta.AZUL_LUZ if equipo == 0 else Paleta.ROJO_LUZ
	for i in Constantes.RONDAS_PARA_GANAR:
		var piloto := ColorRect.new()
		piloto.custom_minimum_size = Vector2(5, 5)
		piloto.color = encendido if i < ganadas else Paleta.ACERO_SOMBRA
		piloto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		piloto.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fila.add_child(piloto)
	return fila


## "AZUL ■■□  2 - 1  □■■ ROJA"
static func marcador(rondas: Array[int]) -> HBoxContainer:
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_child(pilotos(0, rondas[0]))
	fila.add_child(Estilo.etiqueta("%d - %d" % [rondas[0], rondas[1]], Estilo.LETRA_TITULO, Paleta.BLANCO))
	fila.add_child(pilotos(1, rondas[1]))
	return fila


static func _velo(raiz: Node, alfa: float) -> void:
	var velo := ColorRect.new()
	velo.color = Color(Paleta.CONTORNO, alfa)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(velo)


static func _columna() -> VBoxContainer:
	var columna := VBoxContainer.new()
	columna.set_anchors_preset(Control.PRESET_CENTER)
	columna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	columna.grow_vertical = Control.GROW_DIRECTION_BOTH
	columna.alignment = BoxContainer.ALIGNMENT_CENTER
	columna.add_theme_constant_override("separation", 6)
	return columna


static func _chapa_equipo(texto: String, equipo: int) -> PanelContainer:
	var chapa := Estilo.contenedor_panel(
		Paleta.AZUL_MEDIO if equipo == 0 else Paleta.ROJO_MEDIO,
		Paleta.AZUL_LUZ if equipo == 0 else Paleta.ROJO_LUZ
	)
	chapa.add_child(Estilo.etiqueta(texto, Estilo.LETRA, Paleta.BLANCO))
	chapa.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return chapa


static func _entrar(columna: Control) -> void:
	columna.scale = Vector2(0.6, 0.6)
	columna.pivot_offset = columna.size / 2.0
	var tween := columna.create_tween()
	tween.tween_property(columna, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)


static func _nombre_equipo(equipo: int) -> String:
	return "TRIPULACIÓN AZUL" if equipo == 0 else "TRIPULACIÓN ROJA"


## Fin de una ronda que no acaba la partida: quién la gana y el marcador, y
## quién va a la Forja.
static func ronda(raiz: Node, gana_jugador: bool, ganador: int, rondas: Array[int]) -> void:
	_velo(raiz, 0.4)
	var columna := _columna()
	var cartel := Estilo.contenedor_panel(
		Paleta.OLIVA_SOMBRA if gana_jugador else Paleta.ACERO_SOMBRA, Paleta.ORO_LUZ if gana_jugador else Paleta.ACERO_LUZ
	)
	var titulo := Estilo.etiqueta(
		"¡RONDA GANADA!" if gana_jugador else "RONDA PERDIDA", Estilo.LETRA_TITULO, Paleta.ORO_LUZ if gana_jugador else Paleta.BLANCO
	)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.add_child(titulo)
	columna.add_child(cartel)
	columna.add_child(marcador(rondas))
	var perdedor: int = 1 - ganador
	columna.add_child(_chapa_equipo("LA %s VA A LA FORJA" % _nombre_equipo(perdedor), perdedor))
	raiz.add_child(columna)
	_entrar(columna)


## Fin de la partida: victoria o derrota, el marcador final, REVANCHA y MENÚ.
static func final(
	raiz: Node, gana_jugador: bool, ganador: int, rondas: Array[int], al_revancha: Callable, al_menu: Callable
) -> void:
	_velo(raiz, 0.55)
	var columna := _columna()
	var cartel := Estilo.contenedor_panel(
		Paleta.ORO_MEDIO if gana_jugador else Paleta.ACERO_SOMBRA, Paleta.ORO_LUZ if gana_jugador else Paleta.ACERO_LUZ
	)
	var titulo := Estilo.etiqueta(
		"¡VICTORIA!" if gana_jugador else "DERROTA",
		Estilo.LETRA_GIGANTE,
		Paleta.CONTORNO if gana_jugador else Paleta.BLANCO
	)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cartel.add_child(titulo)
	columna.add_child(cartel)
	columna.add_child(marcador(rondas))
	columna.add_child(_chapa_equipo("GANA LA " + _nombre_equipo(ganador), ganador))
	columna.add_child(Control.new())
	var revancha := Estilo.boton("REVANCHA")
	revancha.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	revancha.pressed.connect(al_revancha)
	columna.add_child(revancha)
	var menu := Estilo.boton("MENÚ")
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(al_menu)
	columna.add_child(menu)
	raiz.add_child(columna)
	_entrar(columna)
