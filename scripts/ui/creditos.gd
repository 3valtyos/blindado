class_name Creditos
extends Control
# Créditos del menú: quién hizo el juego y las licencias de Godot y de sus
# librerías (la licencia MIT de Godot pide que su aviso vaya con el juego;
# Engine las da todas en tiempo de ejecución).

const AUTOR: String = "Carlos"


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var velo := ColorRect.new()
	velo.color = Color(Paleta.CONTORNO, 0.85)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var panel := Estilo.contenedor_panel(Paleta.SUELO_OSCURO, Paleta.ACERO_MEDIO)
	panel.position = Vector2(40, 18)
	panel.custom_minimum_size = Vector2(400, 234)
	panel.size = panel.custom_minimum_size
	add_child(panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 4)
	panel.add_child(columna)
	var version := str(ProjectSettings.get_setting("application/config/version", ""))
	columna.add_child(Estilo.etiqueta("BLINDADO  V" + version, Estilo.LETRA_TITULO, Paleta.ORO_LUZ))
	for linea: String in [
		"DISEÑO, PROGRAMACIÓN, ARTE Y SONIDO: " + AUTOR.to_upper(),
		"MODELOS VOXEL, FUENTE Y SONIDOS HECHOS PARA ESTE JUEGO.",
		"HECHO CON GODOT ENGINE · GODOTENGINE.ORG",
	]:
		columna.add_child(Estilo.etiqueta(linea, Estilo.LETRA, Paleta.ARENA_LUZ))
	var desliza := ScrollContainer.new()
	desliza.custom_minimum_size = Vector2(388, 120)
	desliza.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	desliza.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columna.add_child(desliza)
	var licencias := Estilo.etiqueta(_texto_licencias(), Estilo.LETRA, Paleta.ACERO_LUZ)
	licencias.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	licencias.custom_minimum_size = Vector2(376, 0)
	desliza.add_child(licencias)
	var cerrar := Estilo.boton("CERRAR", Paleta.OLIVA_SOMBRA)
	cerrar.size_flags_horizontal = Control.SIZE_SHRINK_END
	cerrar.pressed.connect(func() -> void: visible = false)
	columna.add_child(cerrar)


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if visible and tecla != null and tecla.pressed and tecla.physical_keycode == KEY_ESCAPE:
		visible = false
		get_viewport().set_input_as_handled()


## Licencia de Godot, las piezas de terceros que lleva dentro y sus textos.
static func _texto_licencias() -> String:
	var partes: PackedStringArray = ["LICENCIA DE GODOT ENGINE", _parrafos(Engine.get_license_text()), "", "COMPONENTES DE TERCEROS"]
	for componente: Dictionary in Engine.get_copyright_info():
		partes.append("")
		partes.append(str(componente["name"]))
		for parte: Dictionary in componente["parts"]:
			for derechos: String in parte["copyright"]:
				partes.append("© " + derechos)
			partes.append("Licencia: " + str(parte["license"]))
	var textos: Dictionary = Engine.get_license_info()
	for nombre: String in textos:
		partes.append("")
		partes.append(nombre)
		partes.append(_parrafos(str(textos[nombre])))
	return "\n".join(partes)


## Los textos de licencia vienen cortados a 80 columnas: se juntan las líneas
## de cada párrafo para que el ajuste de línea de la etiqueta haga su trabajo.
static func _parrafos(texto: String) -> String:
	var parrafos := texto.strip_edges().split("\n\n")
	for i in parrafos.size():
		parrafos[i] = parrafos[i].replace("\n", " ")
	return "\n\n".join(parrafos)
