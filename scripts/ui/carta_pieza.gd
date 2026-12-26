class_name CartaPieza
extends Control
# Carta de una pieza (reparto y Taller), como en el vídeo de referencia:
# Nivel grande arriba a la izquierda, Peso arriba a la derecha, el modelo
# voxel girando, el nombre, qué aporta (PUNTERÍA / BLINDAJE / RELLENO) y una
# barra con el Nivel. Las Maestras llevan marco dorado.

signal pulsada(carta: CartaPieza)

const ANCHO: int = 96
const ALTO: int = 140
const MODELOS: Array[String] = [
	"pieza_remache", "pieza_perno", "pieza_placa", "pieza_engranaje",
	"pieza_oruga", "pieza_canon", "pieza_torreta", "pieza_reactor",
]
const TEXTO_ROL: Dictionary = {
	"punteria": ["+ PUNTERÍA", Paleta.AZUL_LUZ],
	"blindaje": ["# BLINDAJE", Paleta.ORO_LUZ],
	"relleno": ["· RELLENO", Paleta.ACERO_LUZ],
}

var pieza: Pieza
var revelada: bool = false
var seleccionada: bool = false
var seleccionable: bool = false

var _marco: Panel
var _caja_nivel: PanelContainer
var _nivel: Label
var _peso: Label
var _visor: VisorModelo
var _nombre: Label
var _rol: Label
var _pips: BarraSegmentos
var _sello: Label
var _contenido: Control
var _franja: PanelContainer
var _franja_texto: Label


func _ready() -> void:
	custom_minimum_size = Vector2(ANCHO, ALTO)
	size = custom_minimum_size
	pivot_offset = size / 2.0
	mouse_filter = Control.MOUSE_FILTER_STOP

	_marco = Panel.new()
	_marco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_marco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_marco)

	_contenido = Control.new()
	_contenido.set_anchors_preset(Control.PRESET_FULL_RECT)
	_contenido.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_contenido)

	_caja_nivel = PanelContainer.new()
	_caja_nivel.position = Vector2(4, 4)
	_caja_nivel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nivel = Estilo.etiqueta("?", Estilo.LETRA_TITULO, Paleta.CONTORNO)
	_nivel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nivel.custom_minimum_size = Vector2(14, 0)
	_caja_nivel.add_child(_nivel)
	_contenido.add_child(_caja_nivel)

	var niv := Estilo.etiqueta("NIV", Estilo.LETRA, Paleta.ACERO_MEDIO)
	niv.position = Vector2(26, 4)
	_contenido.add_child(niv)

	_peso = Estilo.etiqueta("", Estilo.LETRA, Paleta.BLANCO)
	var caja_peso := Estilo.contenedor_panel(Paleta.CONTORNO, Paleta.ACERO_SOMBRA)
	caja_peso.add_theme_stylebox_override("panel", _estilo_pequeno(Paleta.CONTORNO, Paleta.ACERO_SOMBRA))
	caja_peso.add_child(_peso)
	caja_peso.position = Vector2(ANCHO - 30, 4)
	caja_peso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caja_peso.name = "CajaPeso"
	_contenido.add_child(caja_peso)

	var fondo_visor := Panel.new()
	fondo_visor.add_theme_stylebox_override("panel", Estilo.panel(Paleta.CONTORNO, Paleta.CONTORNO))
	fondo_visor.position = Vector2(6, 33)
	fondo_visor.size = Vector2(ANCHO - 12, 60)
	fondo_visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_contenido.add_child(fondo_visor)

	_visor = VisorModelo.new()
	_visor.tamano_camara = 2.1
	_visor.altura_mirada = 0.45
	_visor.position = Vector2(6, 33)
	_visor.size = Vector2(ANCHO - 12, 60)
	_contenido.add_child(_visor)

	var placa := PanelContainer.new()
	placa.add_theme_stylebox_override("panel", _estilo_pequeno(Paleta.SUELO_OSCURO, Paleta.ACERO_SOMBRA))
	placa.position = Vector2(6, 96)
	placa.size = Vector2(ANCHO - 12, 14)
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_nombre = Estilo.etiqueta("", Estilo.LETRA, Paleta.BLANCO)
	_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	placa.add_child(_nombre)
	_contenido.add_child(placa)

	_rol = Estilo.etiqueta("", Estilo.LETRA, Paleta.ACERO_LUZ)
	_rol.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rol.position = Vector2(0, 112)
	_rol.size = Vector2(ANCHO, 12)
	_contenido.add_child(_rol)

	_pips = BarraSegmentos.new()
	_pips.segmentos = 8
	_pips.ancho_segmento = 8
	_pips.alto = 3
	_pips.position = Vector2(floori((ANCHO - _pips.custom_minimum_size.x) / 2.0), 130)
	_contenido.add_child(_pips)

	# franja con la aleación de la pieza (si tiene), sobre el modelo
	_franja = PanelContainer.new()
	_franja.position = Vector2(6, 80)
	_franja.size = Vector2(ANCHO - 12, 13)
	_franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_franja_texto = Estilo.etiqueta("", Estilo.LETRA, Paleta.CONTORNO)
	_franja_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_franja.add_child(_franja_texto)
	_franja.visible = false
	_contenido.add_child(_franja)

	_sello = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ROJO_LUZ)
	_sello.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sello.position = Vector2(0, 58)
	_sello.size = Vector2(ANCHO, 12)
	add_child(_sello)

	mostrar_tapada(false)


func _estilo_pequeno(fondo: Color, borde: Color) -> StyleBoxFlat:
	var estilo := Estilo.panel(fondo, borde)
	estilo.content_margin_left = 2
	estilo.content_margin_right = 2
	estilo.content_margin_top = 1
	estilo.content_margin_bottom = 1
	return estilo


func _gui_input(event: InputEvent) -> void:
	var clic := event as InputEventMouseButton
	if clic != null and clic.pressed and clic.button_index == MOUSE_BUTTON_LEFT:
		pulsada.emit(self)
		accept_event()


# --- estados -----------------------------------------------------------------

## Cara tapada: pieza con "?" sin datos. Con pista_maestra brilla en dorado.
func mostrar_tapada(pista_maestra: bool) -> void:
	revelada = false
	_marco.add_theme_stylebox_override(
		"panel",
		Estilo.panel(Paleta.SUELO_CLARO, Paleta.ORO_LUZ if pista_maestra else Paleta.ACERO_MEDIO, 2 if pista_maestra else 1)
	)
	_nivel.text = "?"
	_caja_nivel.add_theme_stylebox_override(
		"panel", _estilo_pequeno(Paleta.ORO_MEDIO if pista_maestra else Paleta.ACERO_MEDIO, Paleta.CONTORNO)
	)
	_peso.text = "?T"
	_nombre.text = "???"
	_rol.text = ""
	_pips.llenos = 0
	_franja.visible = false
	if _visor.pivote != null:
		_visor.poner_malla(
			"res://assets/modelos/%s.obj" % ("pieza_tapada_maestra" if pista_maestra else "pieza_tapada")
		)
	else:
		_visor.ready.connect(
			func() -> void: _visor.poner_malla("res://assets/modelos/pieza_tapada.obj"), CONNECT_ONE_SHOT
		)


## Muestra la pieza ya descubierta (sin animación).
func mostrar_pieza(p_pieza: Pieza, rol: String) -> void:
	pieza = p_pieza
	revelada = true
	var maestra := pieza.es_maestra()
	_marco.add_theme_stylebox_override(
		"panel",
		Estilo.panel(Paleta.SUELO_CLARO if not maestra else Paleta.SUELO_OSCURO, Paleta.ORO_MEDIO if maestra else Paleta.ACERO_MEDIO, 2 if maestra else 1)
	)
	_caja_nivel.add_theme_stylebox_override(
		"panel", _estilo_pequeno(Paleta.ORO_MEDIO if maestra else Paleta.ARENA_LUZ, Paleta.CONTORNO)
	)
	_nivel.text = str(pieza.nivel)
	_peso.text = "%dT" % pieza.peso
	_nombre.text = pieza.nombre.to_upper()
	_nombre.add_theme_color_override("font_color", Paleta.ORO_LUZ if maestra else Paleta.BLANCO)
	poner_rol(rol)
	_pips.llenos = pieza.nivel
	_pips.color_lleno = Paleta.ORO_MEDIO if maestra else Paleta.ARENA_LUZ
	_visor.poner_malla("res://assets/modelos/%s.obj" % MODELOS[pieza.nivel - 1])
	poner_aleacion(pieza.aleacion)


## Franja de color con el nombre de la aleación (vacío = sin franja).
func poner_aleacion(nombre: String) -> void:
	_franja.visible = nombre != ""
	if nombre == "":
		return
	_franja.add_theme_stylebox_override("panel", _estilo_pequeno(ColorAleacion.de(nombre), Paleta.CONTORNO))
	_franja_texto.text = Constantes.ALEACIONES[nombre]["nombre"]
	_franja_texto.add_theme_color_override("font_color", ColorAleacion.texto_sobre(nombre))


## Forja: la carta se marca como destino posible de la aleación elegida.
func poner_destino(valor: bool, activo: bool) -> void:
	seleccionable = valor
	_sello.text = "AQUÍ" if valor else ""
	_sello.add_theme_color_override("font_color", Paleta.ORO_LUZ)
	modulate = Color.WHITE if valor or not activo else Color(0.55, 0.55, 0.6)


func poner_rol(rol: String) -> void:
	if not TEXTO_ROL.has(rol):
		_rol.text = ""
		return
	_rol.text = TEXTO_ROL[rol][0]
	_rol.add_theme_color_override("font_color", TEXTO_ROL[rol][1])


## Animación de revelado: pista dorada (si es Maestra), giro con rebote y
## vuelta completa del modelo. Devuelve el tween para poder esperarlo.
func revelar(p_pieza: Pieza, rol: String, velocidad: float = 1.0) -> Tween:
	var tween := create_tween()
	if p_pieza.es_maestra():
		# pista de rareza: brilla en dorado y da un saltito antes de girar
		var pista: float = Constantes.REPARTO_PISTA_RAREZA_SEGUNDOS / velocidad
		tween.tween_callback(mostrar_tapada.bind(true))
		tween.tween_property(self, "scale", Vector2(1.08, 1.08), pista * 0.3).set_trans(Tween.TRANS_BACK)
		tween.tween_property(self, "scale", Vector2.ONE, pista * 0.3)
		tween.tween_interval(pista * 0.4)
	var mitad: float = Constantes.REPARTO_REVELACION_SEGUNDOS / velocidad / 2.0
	tween.tween_property(self, "scale:x", 0.0, mitad * 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(mostrar_pieza.bind(p_pieza, rol))
	tween.tween_property(self, "scale:x", 1.0, mitad * 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "scale", Vector2(1.12, 1.12), mitad * 0.4).set_trans(Tween.TRANS_BACK)
	tween.tween_property(self, "scale", Vector2.ONE, mitad * 0.6).set_trans(Tween.TRANS_BOUNCE).set_ease(
		Tween.EASE_OUT
	)
	# una vuelta rápida del modelo
	tween.parallel().tween_method(
		func(v: float) -> void: _visor.pivote.rotation.y = v, 0.0, TAU, mitad
	)
	return tween


## Reparto: la carta tapada se levanta y se ilumina al pasar el ratón.
func resaltar(valor: bool) -> void:
	if revelada:
		valor = false
	var tween := create_tween().set_parallel()
	tween.tween_property(_contenido, "position:y", -5.0 if valor else 0.0, 0.1)
	tween.tween_property(_marco, "position:y", -5.0 if valor else 0.0, 0.1)
	_marco.add_theme_stylebox_override(
		"panel",
		Estilo.panel(Paleta.SUELO_CLARO, Paleta.BLANCO if valor else Paleta.ACERO_MEDIO, 2 if valor else 1)
	)


## Tiembla cada vez más fuerte (antes de descubrir la última pieza).
func temblar(segundos: float) -> Tween:
	var tween := create_tween()
	var pasos: int = 16
	for i in pasos:
		var fuerza: float = 0.8 + 4.0 * float(i) / pasos
		tween.tween_property(self, "rotation_degrees", fuerza * (1.0 if i % 2 == 0 else -1.0), segundos / pasos)
	tween.tween_property(self, "rotation_degrees", 0.0, 0.05)
	return tween


## Taller: marcar la carta para descartarla.
func poner_seleccionada(valor: bool) -> void:
	seleccionada = valor
	_sello.text = "DESCARTAR" if valor else ""
	var tween := create_tween()
	tween.tween_property(_contenido, "position:y", -6.0 if valor else 0.0, 0.08)
	tween.parallel().tween_property(_marco, "position:y", -6.0 if valor else 0.0, 0.08)
	modulate = Color(0.75, 0.75, 0.8) if valor else Color.WHITE
