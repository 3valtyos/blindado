class_name TarjetaModo
extends Control
# Una tarjeta de la pantalla de elegir modo: maqueta 3D viva arriba, placa con
# el nombre, sello "2 VS 2", etiquetas y lema. Enfocada se ensancha y se
# ilumina; sin foco se apaga. Avisa con señales.

signal enfocada(tarjeta: TarjetaModo)
signal elegida(tarjeta: TarjetaModo)

const ALTO: float = 192.0
const ANCHO_MAXIMO: float = 264.0
const ALTO_MAQUETA: float = 104.0
const APAGADA: Color = Color(0.55, 0.55, 0.6)

var modo: String
var en_obras: bool
var _acento: Color
var _fondo: Color
var _marco: Panel
var _estilo_marco: StyleBoxFlat
var _maqueta: VisorModelo
var _jugar: Label
var _cielo: ColorRect
var _foco: bool = false
var _tiempo: float = 0.0


func _init(p_modo: String, nombre: String, sello: String, fondo: Color, acento: Color,
		etiquetas: Array[String], lema: String, maqueta: Node3D, tamano_maqueta: float, p_en_obras: bool) -> void:
	modo = p_modo
	en_obras = p_en_obras
	_acento = acento
	_fondo = fondo
	clip_contents = true
	custom_minimum_size = Vector2(0, ALTO)
	size = Vector2(ANCHO_MAXIMO, ALTO)
	mouse_filter = Control.MOUSE_FILTER_STOP

	_marco = Panel.new()
	_estilo_marco = Estilo.panel(Paleta.SUELO_OSCURO, acento, 2)
	_marco.add_theme_stylebox_override("panel", _estilo_marco)
	_marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marco)

	# la maqueta 3D, con un fondo de su color
	_cielo = ColorRect.new()
	_cielo.color = Paleta.CONTORNO
	_cielo.position = Vector2(2, 2)
	_cielo.size = Vector2(ANCHO_MAXIMO, ALTO_MAQUETA)
	_cielo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cielo)
	_maqueta = VisorModelo.new()
	_maqueta.tamano_camara = tamano_maqueta
	_maqueta.altura_mirada = 0.3
	_maqueta.velocidad_giro = 0.18
	_maqueta.position = Vector2(2, 2)
	_maqueta.size = Vector2(ANCHO_MAXIMO - 4, ALTO_MAQUETA)
	_maqueta.poner_nodo(maqueta)
	add_child(_maqueta)

	# sello en la esquina: "2 VS 2"
	var placa_sello := Estilo.contenedor_panel(acento, Paleta.BLANCO)
	placa_sello.position = Vector2(6, 6)
	placa_sello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa_sello.add_child(Estilo.etiqueta(sello, Estilo.LETRA, Paleta.CONTORNO))
	add_child(placa_sello)

	# placa con el nombre, con franja de su color
	var placa := ColorRect.new()
	placa.color = fondo
	placa.position = Vector2(2, ALTO_MAQUETA + 2)
	placa.size = Vector2(ANCHO_MAXIMO, 22)
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(placa)
	var filo := ColorRect.new()
	filo.color = acento
	filo.position = Vector2(2, ALTO_MAQUETA + 2)
	filo.size = Vector2(ANCHO_MAXIMO, 1)
	filo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(filo)
	var pre := Estilo.etiqueta("MODO", Estilo.LETRA, acento)
	pre.position = Vector2(8, ALTO_MAQUETA + 6)
	add_child(pre)
	var titulo := Estilo.etiqueta_sombra(nombre, Estilo.LETRA_TITULO, Paleta.BLANCO)
	titulo.position = Vector2(38, ALTO_MAQUETA + 1)
	add_child(titulo)

	# etiquetas en fila (chips)
	var chips := HBoxContainer.new()
	chips.add_theme_constant_override("separation", 3)
	chips.position = Vector2(6, ALTO_MAQUETA + 28)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for texto in etiquetas:
		var chip := Estilo.contenedor_panel(Paleta.SUELO_CLARO, Paleta.ACERO_SOMBRA)
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(Estilo.etiqueta(texto, Estilo.LETRA, Paleta.ARENA_LUZ))
		chips.add_child(chip)
	add_child(chips)

	var frase := Estilo.etiqueta(lema, Estilo.LETRA, acento)
	frase.position = Vector2(8, ALTO_MAQUETA + 46)
	add_child(frase)

	# "JUGAR" abajo: parpadea con el foco; en obras, avisa
	_jugar = Estilo.etiqueta_sombra("EN CONSTRUCCIÓN" if en_obras else "JUGAR", Estilo.LETRA_TITULO, Paleta.ORO_MEDIO if en_obras else Paleta.BLANCO)
	_jugar.position = Vector2(8, ALTO - 28)
	add_child(_jugar)
	if en_obras:
		var obras := Estilo.franja_peligro(4)
		obras.position = Vector2(2, ALTO - 6)
		obras.size = Vector2(ANCHO_MAXIMO, 4)
		add_child(obras)

	mouse_entered.connect(func() -> void: enfocada.emit(self))
	gui_input.connect(_al_tocar)
	poner_foco(false, true)


func poner_foco(valor: bool, de_golpe: bool = false) -> void:
	_foco = valor
	var tono: Color = Color.WHITE if valor else APAGADA
	_estilo_marco.border_color = _acento if valor else Paleta.ACERO_SOMBRA
	_maqueta.girar = valor
	if de_golpe:
		modulate = tono
		return
	create_tween().tween_property(self, "modulate", tono, 0.15)


## Destello blanco y pequeño salto al elegirla.
func destellar() -> void:
	var tween := create_tween()
	tween.tween_property(self, "modulate", Color(2.0, 2.0, 2.0), 0.05)
	tween.tween_property(self, "modulate", Color.WHITE, 0.2)
	var salto := create_tween()
	salto.tween_property(self, "position:y", position.y - 6.0, 0.08).set_ease(Tween.EASE_OUT)
	salto.tween_property(self, "position:y", position.y, 0.2).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_tiempo += delta
	# la maqueta siempre centrada en el ancho que tenga ahora la tarjeta
	_maqueta.size.x = maxf(size.x - 4.0, 8.0)
	_cielo.size.x = _maqueta.size.x
	# el texto de jugar late a saltos (como un cartel de neón)
	_jugar.visible = not _foco or fmod(_tiempo, 0.8) < 0.55 or en_obras
	_jugar.modulate = Color.WHITE if _foco else Color(1, 1, 1, 0.0)


func _al_tocar(evento: InputEvent) -> void:
	var clic := evento as InputEventMouseButton
	if clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT:
		elegida.emit(self)
