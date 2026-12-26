class_name TarjetaTanque
extends Control
# Carta de un tanque del Modo Estrategia: Nivel y Peso arriba (como las
# piezas del modo normal), el tanque girando, el tipo y sus números (VIDA,
# DAÑO, ALCANCE y VELOCIDAD). Los Maestros llevan marco dorado. Se puede
# marcar (para el Taller) y se puede apagar (ya colocado en el tablero).

signal pulsada(tarjeta: TarjetaTanque)

const ANCHO: int = 72
const ALTO: int = 112
const ESCENA_TANQUE: PackedScene = preload("res://scenes/guerra/tanque.tscn")

var tanque: TanqueEstrategia
var marcada: bool = false
var apagada: bool = false
var seleccionable: bool = true

var _marco: Panel
var _sello: Label
var _destacada: ColorRect


func _init(p_tanque: TanqueEstrategia) -> void:
	tanque = p_tanque
	custom_minimum_size = Vector2(ANCHO, ALTO)
	size = custom_minimum_size
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var maestro := tanque.es_maestro()
	_marco = Panel.new()
	_marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marco)
	_pintar()

	var visor := VisorModelo.new()
	visor.tamano_camara = 2.6
	visor.altura_mirada = 0.5
	visor.position = Vector2(4, 14)
	visor.size = Vector2(ANCHO - 8, 46)
	visor.poner_nodo(modelo(tanque, 0))
	add_child(visor)

	_texto(str(tanque.nivel), Vector2(4, 2), Estilo.LETRA, Paleta.ORO_LUZ if maestro else Paleta.BLANCO)
	var peso := _texto("%d t" % tanque.peso, Vector2(0, 2), Estilo.LETRA, Paleta.ACERO_LUZ)
	peso.size.x = ANCHO - 4
	peso.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var nombre := _texto(TextosTipo.nombre_corto(tanque), Vector2(0, 60), Estilo.LETRA, Paleta.ORO_LUZ if maestro else Paleta.ARENA_LUZ)
	nombre.size.x = ANCHO
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var datos := tanque.datos()
	var alcance: String = "%d" % datos["alcance"] if datos["alcance_min"] <= 1 else "%d-%d" % [datos["alcance_min"], datos["alcance"]]
	_dato("VIDA", str(datos["vida"]), 74, Paleta.OLIVA_LUZ)
	_dato("DAÑO", str(datos["dano"]), 83, Paleta.ROJO_LUZ)
	_dato("ALC", alcance, 92, Paleta.AZUL_LUZ)
	_dato("MOV", str(datos["velocidad"] + Constantes.ESTRATEGIA_MOVIMIENTO_EXTRA), 101, Paleta.ACERO_LUZ)
	_sello = _texto("", Vector2(4, 30), Estilo.LETRA, Paleta.ROJO_LUZ)
	_sello.size.x = ANCHO - 8
	_sello.add_theme_stylebox_override("normal", Estilo.panel(Paleta.CONTORNO, Paleta.ROJO_MEDIO))
	_sello.visible = false
	_sello.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_poner_info()


## La «!» de arriba: abre la ficha con lo que tiene de especial este tipo.
func _poner_info() -> void:
	var info := Button.new()
	info.text = "!"
	info.focus_mode = Control.FOCUS_NONE
	info.tooltip_text = "¿Qué tiene de especial?"
	info.add_theme_font_size_override("font_size", Estilo.LETRA)
	for estado: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		info.add_theme_color_override(estado, Paleta.CONTORNO)
	# el oro es solo de los Maestros: la «!» va en acero
	for pareja: Array in [["normal", Paleta.ACERO_LUZ], ["hover", Paleta.BLANCO], ["pressed", Paleta.BLANCO]]:
		var estilo := Estilo.panel(pareja[1], Paleta.CONTORNO)
		estilo.set_content_margin_all(0)
		info.add_theme_stylebox_override(pareja[0], estilo)
	info.size = Vector2(12, 12)
	info.position = Vector2((ANCHO - 12) / 2.0, -10)
	info.pivot_offset = info.size / 2.0
	info.pressed.connect(func() -> void: FichaTipo.abrir(self, tanque))
	add_child(info)


## El modelo 3D de un tanque de este tipo (4 piezas de su Nivel).
static func modelo(p_tanque: TanqueEstrategia, equipo: int) -> Tanque:
	var nodo: Tanque = ESCENA_TANQUE.instantiate()
	nodo.piloto = Tanque.Piloto.NINGUNO
	var piezas: Array[Pieza] = []
	for _i in 4:
		piezas.append(Pieza.new(p_tanque.nivel, p_tanque.peso))
	var pintura: String = "oliva" if equipo == 0 else "arena"
	nodo.configurar("", equipo, pintura, CalculoTanque.calcular(piezas))
	nodo.ready.connect(func() -> void:
		nodo.activo = false
		ModelosEstrategia.aplicar(nodo, p_tanque.tipo, equipo, pintura))
	return nodo


func poner_marcada(valor: bool, sello: String = "CAMBIAR") -> void:
	marcada = valor
	_sello.text = sello if valor else ""
	_sello.visible = valor
	var tween := create_tween()
	tween.tween_property(self, "position:y", position.y + (-8.0 if valor else 8.0), 0.12)
	_pintar()


## Franja dorada bajo la carta: está entre tus 4 mejores.
func poner_destacada(valor: bool) -> void:
	if _destacada == null:
		_destacada = ColorRect.new()
		_destacada.color = Paleta.BLANCO
		_destacada.position = Vector2(8, ALTO + 3)
		_destacada.size = Vector2(ANCHO - 16, 2)
		_destacada.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_destacada)
	_destacada.create_tween().tween_property(_destacada, "modulate:a", 1.0 if valor else 0.0, 0.2)


## Llega boca abajo y se da la vuelta (al repartir o al salir del Taller).
func voltear(espera: float = 0.0) -> void:
	var dorso := Panel.new()
	dorso.add_theme_stylebox_override("panel", Estilo.panel(Paleta.ACERO_SOMBRA, Paleta.ORO_MEDIO if tanque.es_maestro() else Paleta.ACERO_LUZ, 2))
	dorso.set_anchors_preset(Control.PRESET_FULL_RECT)
	dorso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dorso)
	var franja := Estilo.franja_peligro(6)
	franja.position = Vector2(4, ALTO / 2.0 - 3)
	franja.size = Vector2(ANCHO - 8, 6)
	dorso.add_child(franja)
	var marca := Estilo.etiqueta_sombra("?", Estilo.LETRA_TITULO, Paleta.ORO_LUZ)
	marca.size = Vector2(ANCHO, 30)
	marca.position = Vector2(0, 20)
	marca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dorso.add_child(marca)
	var giro := create_tween()
	giro.tween_interval(espera)
	giro.tween_property(self, "scale:x", 0.0, 0.1).set_ease(Tween.EASE_IN)
	giro.tween_callback(dorso.queue_free)
	giro.tween_callback(Sonido.tocar.bind("carta", -8.0, 1.3))
	giro.tween_property(self, "scale:x", 1.0, 0.12).set_ease(Tween.EASE_OUT)


func poner_apagada(valor: bool) -> void:
	apagada = valor
	modulate = Paleta.ACERO_MEDIO if valor else Color.WHITE


func destellar() -> void:
	# un temblor en píxeles enteros (escalar la carta la emborrona)
	var x: float = position.x
	var temblor := create_tween()
	for paso: float in [2.0, -2.0, 1.0, 0.0]:
		temblor.tween_property(self, "position:x", x + paso, 0.04)


func _gui_input(event: InputEvent) -> void:
	var boton := event as InputEventMouseButton
	if boton != null and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT and seleccionable and not apagada:
		pulsada.emit(self)
		accept_event()


func _pintar() -> void:
	var borde: Color = Paleta.ORO_MEDIO if tanque.es_maestro() else Paleta.ACERO_MEDIO
	if marcada:
		borde = Paleta.ROJO_MEDIO
	var estilo := Estilo.panel(Paleta.SUELO_CLARO, borde, 2 if marcada or tanque.es_maestro() else 1)
	_marco.add_theme_stylebox_override("panel", estilo)


func _texto(texto: String, posicion: Vector2, tamano: int, color: Color) -> Label:
	var etiqueta := Estilo.etiqueta_sombra(texto, tamano, color)
	etiqueta.position = posicion
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(etiqueta)
	return etiqueta


func _dato(nombre: String, valor: String, y: float, color: Color) -> void:
	_texto(nombre, Vector2(6, y), Estilo.LETRA, Paleta.ACERO_LUZ)
	var cifra := _texto(valor, Vector2(0, y), Estilo.LETRA, color)
	cifra.size.x = ANCHO - 6
	cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
