class_name Estilo
extends RefCounted
# Piezas de UI comunes, siempre con colores de Paleta y la fuente pixel.
# Tamaños de letra: 12 (normal), 24 (títulos), 36 (gigante): múltiplos de 12
# para que la fuente pixel se escale en números enteros.

const LETRA: int = 12
const LETRA_TITULO: int = 24
const LETRA_GIGANTE: int = 36

const FONDO_PANEL: Color = Paleta.SUELO_OSCURO
const BORDE_PANEL: Color = Paleta.ACERO_SOMBRA


static func panel(fondo: Color = FONDO_PANEL, borde: Color = BORDE_PANEL, grosor: int = 1) -> StyleBoxFlat:
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = fondo
	estilo.border_color = borde
	estilo.set_border_width_all(grosor)
	estilo.set_content_margin_all(3)
	estilo.anti_aliasing = false
	return estilo


static func contenedor_panel(fondo: Color = FONDO_PANEL, borde: Color = BORDE_PANEL) -> PanelContainer:
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", panel(fondo, borde))
	return caja


static func etiqueta(texto: String, tamano: int = LETRA, color: Color = Paleta.BLANCO) -> Label:
	var label := Label.new()
	label.text = texto
	label.add_theme_font_size_override("font_size", tamano)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("line_spacing", 0)
	return label


## Etiqueta con sombra de 1 px (para textos sobre el escenario).
static func etiqueta_sombra(texto: String, tamano: int = LETRA, color: Color = Paleta.BLANCO) -> Label:
	var label := etiqueta(texto, tamano, color)
	label.add_theme_color_override("font_shadow_color", Paleta.CONTORNO)
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	return label


static func boton(texto: String, fondo: Color = Paleta.ACERO_SOMBRA, color_texto: Color = Paleta.BLANCO) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", LETRA)
	b.add_theme_color_override("font_color", color_texto)
	b.add_theme_color_override("font_hover_color", color_texto)
	b.add_theme_color_override("font_pressed_color", color_texto)
	b.add_theme_color_override("font_disabled_color", Paleta.ACERO_MEDIO)
	var normal := panel(fondo, Paleta.ACERO_LUZ)
	normal.set_content_margin_all(4)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	var encima := normal.duplicate() as StyleBoxFlat
	encima.border_color = Paleta.BLANCO
	var pulsado := normal.duplicate() as StyleBoxFlat
	pulsado.bg_color = Paleta.CONTORNO
	var desactivado := normal.duplicate() as StyleBoxFlat
	desactivado.bg_color = Paleta.SUELO_CLARO
	desactivado.border_color = Paleta.ACERO_SOMBRA
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", encima)
	b.add_theme_stylebox_override("pressed", pulsado)
	b.add_theme_stylebox_override("disabled", desactivado)
	b.pressed.connect(func() -> void: Sonido.tocar("boton"))
	return b


## Franja de peligro amarilla y negra (arriba y abajo de las pantallas).
static func franja_peligro(alto: int = 6) -> TextureRect:
	var imagen := Image.create(alto * 2, alto, false, Image.FORMAT_RGBA8)
	for x in alto * 2:
		for y in alto:
			var amarillo: bool = floori((x + y) / float(alto)) % 2 == 0
			imagen.set_pixel(x, y, Paleta.ORO_MEDIO if amarillo else Paleta.CONTORNO)
	var textura := TextureRect.new()
	textura.texture = ImageTexture.create_from_image(imagen)
	textura.stretch_mode = TextureRect.STRETCH_TILE
	textura.custom_minimum_size = Vector2(0, alto)
	textura.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	textura.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	return textura


## Cabecera tipo "placa" del vídeo: subtítulo pequeño y título grande.
static func cabecera(subtitulo: String, titulo: String) -> PanelContainer:
	var caja := contenedor_panel(Paleta.SUELO_CLARO, Paleta.ACERO_MEDIO)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 0)
	var sub := etiqueta(subtitulo, LETRA, Paleta.ACERO_LUZ)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var tit := etiqueta(titulo, LETRA_TITULO, Paleta.ORO_LUZ)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.name = "Subtitulo"
	tit.name = "Titulo"
	columna.add_child(sub)
	columna.add_child(tit)
	caja.add_child(columna)
	caja.custom_minimum_size = Vector2(170, 0)
	return caja


static func cambiar_cabecera(caja: PanelContainer, subtitulo: String, titulo: String) -> void:
	var columna := caja.get_child(0)
	(columna.get_node("Subtitulo") as Label).text = subtitulo
	(columna.get_node("Titulo") as Label).text = titulo


## Fondo oscuro, franjas de peligro arriba y abajo y la cabecera centrada.
## Devuelve la cabecera para poder cambiar sus textos.
static func montar_pantalla(raiz: Control, subtitulo: String, titulo: String) -> PanelContainer:
	var fondo := ColorRect.new()
	fondo.color = Paleta.CONTORNO
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(fondo)
	var arriba := franja_peligro(4)
	arriba.set_anchors_preset(Control.PRESET_TOP_WIDE)
	raiz.add_child(arriba)
	var abajo := franja_peligro(4)
	abajo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	abajo.offset_top = -4
	raiz.add_child(abajo)
	var caja := cabecera(subtitulo, titulo)
	caja.set_anchors_preset(Control.PRESET_CENTER_TOP)
	caja.grow_horizontal = Control.GROW_DIRECTION_BOTH
	caja.position.y = 8
	raiz.add_child(caja)
	return caja


## Texto grande con sombra para anuncios ("¡REACTOR!", "¡ACOPLE!"...).
static func anuncio(raiz: Control, texto: String, color: Color, y: float, segundos: float) -> Label:
	var label := etiqueta_sombra(texto, LETRA_TITULO, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_TOP_WIDE)
	label.position.y = y
	label.pivot_offset = Vector2(240, 12)
	raiz.add_child(label)
	label.scale = Vector2(0.4, 0.4)
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	tween.tween_interval(segundos)
	tween.tween_callback(label.queue_free)
	return label


static func formato_tiempo(segundos: float) -> String:
	var total: int = maxi(0, ceili(segundos))
	return "%d:%02d" % [floori(total / 60.0), total % 60]
