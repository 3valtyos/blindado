class_name DialogoIniciativa
extends CanvasLayer
# Antes de la batalla, si un ejército tiene más iniciativa (más ligero, o
# Duples), elige si empieza o cede el primer turno (docs/modo_estrategia.md).
# Si la tienes tú, pregunta EMPEZAR / CEDER; si la tiene el rival, solo avisa
# de lo que ha elegido. Emite elegido(cede) y se quita.

signal elegido(cede: bool)

const ANCHO: int = 290

## Vacío: la iniciativa es tuya y se pregunta. true/false: lo eligió el rival.
var rival_cede: Variant = null


func _ready() -> void:
	layer = 40  # por encima de la interfaz de cualquier pantalla
	var velo := ColorRect.new()
	velo.color = Color(Paleta.CONTORNO, 0.75)
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var caja := PanelContainer.new()
	caja.add_theme_stylebox_override("panel", Estilo.panel())
	caja.custom_minimum_size = Vector2(ANCHO, 0)
	centro.add_child(caja)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 6)
	caja.add_child(columna)
	var tuya := rival_cede == null
	var titulo := Estilo.etiqueta_sombra("TIENES LA INICIATIVA" if tuya else "INICIATIVA DEL RIVAL", Estilo.LETRA_TITULO, Paleta.ORO_LUZ)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	var texto := Estilo.etiqueta(_explicacion(tuya), Estilo.LETRA, Paleta.ARENA_LUZ)
	texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	texto.custom_minimum_size = Vector2(ANCHO - 10, 0)
	columna.add_child(texto)
	var botones := HBoxContainer.new()
	botones.alignment = BoxContainer.ALIGNMENT_CENTER
	botones.add_theme_constant_override("separation", 6)
	columna.add_child(botones)
	if tuya:
		var empezar := Estilo.boton("EMPEZAR YO", Paleta.OLIVA_SOMBRA)
		empezar.pressed.connect(_elegir.bind(false))
		botones.add_child(empezar)
		var ceder := Estilo.boton("QUE EMPIECE ÉL")
		ceder.pressed.connect(_elegir.bind(true))
		botones.add_child(ceder)
	else:
		var vale := Estilo.boton("A LA BATALLA", Paleta.OLIVA_SOMBRA)
		vale.pressed.connect(_elegir.bind(bool(rival_cede)))
		botones.add_child(vale)


func _explicacion(tuya: bool) -> String:
	if tuya:
		return "Tu ejército es más ligero (o tiene Duples): eliges quién mueve primero. Empezar da la primera jugada; ceder te deja responder."
	if rival_cede:
		return "Te cede el primer turno: empiezas tú."
	return "Prefiere empezar: mueve él primero."


func _elegir(cede: bool) -> void:
	Sonido.tocar("boton")
	elegido.emit(cede)
	queue_free()
