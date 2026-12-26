class_name Partida
extends Node
# Una partida completa (docs/reglamento.md: "Rondas y Forja"): Reparto →
# Taller → Despliegue → Guerra, y luego Forja → Guerra hasta que una
# tripulación gana 3 rondas (al mejor de 5). Al final, Revancha o Menú.
# Cada fase es su propia escena y avisa con la señal "terminado"; aquí solo
# se encadenan, con un fundido entre una y otra. ESC pausa la partida.

const ESCENA_MENU: String = "res://scenes/ui/menu.tscn"
const ESCENA_REPARTO: PackedScene = preload("res://scenes/reparto/reparto.tscn")
const ESCENA_TALLER: PackedScene = preload("res://scenes/taller/taller.tscn")
const ESCENA_DESPLIEGUE: PackedScene = preload("res://scenes/despliegue/despliegue.tscn")
const ESCENA_GUERRA: PackedScene = preload("res://scenes/guerra/guerra.tscn")
const ESCENA_FORJA: PackedScene = preload("res://scenes/forja/forja.tscn")
const INDICE_JUGADOR: int = 0
const FUNDIDO_SEGUNDOS: float = 0.45

var estado: EstadoPartida
var _actual: Node
var _velo: ColorRect
var _pausa: Control
var _cambiando: bool = false


func _ready() -> void:
	var capa := CanvasLayer.new()
	capa.layer = 50
	add_child(capa)
	_velo = ColorRect.new()
	_velo.color = Paleta.CONTORNO
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_velo)

	var capa_pausa := CanvasLayer.new()
	capa_pausa.layer = 60
	capa_pausa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(capa_pausa)
	_pausa = _crear_pausa()
	_pausa.visible = false
	capa_pausa.add_child(_pausa)
	var tecla_pausa := TeclaPausa.new()
	tecla_pausa.pulsada.connect(func() -> void: _poner_pausa(not get_tree().paused))
	add_child(tecla_pausa)
	nueva_partida()


func nueva_partida() -> void:
	estado = EstadoPartida.new()
	estado.repartir()
	var reparto: Reparto = ESCENA_REPARTO.instantiate()
	reparto.partida = estado
	reparto.indice_jugador = INDICE_JUGADOR
	reparto.terminado.connect(_ir_al_taller, CONNECT_ONE_SHOT)
	await _cambiar_a(reparto)


func _ir_al_taller() -> void:
	var taller: Taller = ESCENA_TALLER.instantiate()
	taller.partida = estado
	taller.indice_jugador = INDICE_JUGADOR
	taller.terminado.connect(_ir_al_despliegue, CONNECT_ONE_SHOT)
	await _cambiar_a(taller)


func _ir_al_despliegue() -> void:
	var despliegue: Despliegue = ESCENA_DESPLIEGUE.instantiate()
	despliegue.partida = estado
	despliegue.terminado.connect(_ir_a_la_guerra, CONNECT_ONE_SHOT)
	await _cambiar_a(despliegue)


func _ir_a_la_guerra() -> void:
	var guerra: Guerra = ESCENA_GUERRA.instantiate()
	guerra.partida = estado
	guerra.ronda_terminada.connect(_ir_a_la_forja, CONNECT_ONE_SHOT)
	guerra.revancha_pedida.connect(nueva_partida, CONNECT_ONE_SHOT)
	guerra.menu_pedido.connect(_ir_al_menu, CONNECT_ONE_SHOT)
	await _cambiar_a(guerra)
	guerra.iniciar(Guerra.participantes_de(estado))


func _ir_a_la_forja() -> void:
	var forja: Forja = ESCENA_FORJA.instantiate()
	forja.partida = estado
	forja.indice_jugador = INDICE_JUGADOR
	forja.terminado.connect(_ir_a_la_guerra, CONNECT_ONE_SHOT)
	await _cambiar_a(forja)


func _cambiar_a(siguiente: Node) -> void:
	_cambiando = true
	if _actual != null:
		var oscurecer := create_tween()
		oscurecer.tween_property(_velo, "modulate:a", 1.0, FUNDIDO_SEGUNDOS)
		await oscurecer.finished
		_actual.queue_free()
	_actual = siguiente
	add_child(siguiente)
	var aclarar := create_tween()
	aclarar.tween_property(_velo, "modulate:a", 0.0, FUNDIDO_SEGUNDOS * 2.0)
	await aclarar.finished
	_cambiando = false


# --- pausa -------------------------------------------------------------------

func _poner_pausa(valor: bool) -> void:
	if valor and _cambiando:
		return
	get_tree().paused = valor
	_pausa.visible = valor
	# En la guerra el ratón se esconde (hay una mirilla propia).
	if valor:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif _actual is Guerra:
		(_actual as Guerra).recuperar_raton()


func _crear_pausa() -> Control:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.process_mode = Node.PROCESS_MODE_ALWAYS
	var velo := ColorRect.new()
	velo.color = Color(Paleta.CONTORNO, 0.7)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(velo)
	var columna := VBoxContainer.new()
	columna.set_anchors_preset(Control.PRESET_CENTER)
	columna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	columna.grow_vertical = Control.GROW_DIRECTION_BOTH
	columna.add_theme_constant_override("separation", 5)
	columna.custom_minimum_size = Vector2(150, 0)
	var titulo := Estilo.etiqueta_sombra("PAUSA", Estilo.LETRA_GIGANTE, Paleta.ORO_LUZ)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	var seguir := Estilo.boton("CONTINUAR", Paleta.OLIVA_SOMBRA)
	seguir.pressed.connect(_poner_pausa.bind(false))
	columna.add_child(seguir)
	var pantalla := Estilo.boton("PANTALLA COMPLETA (F11)")
	pantalla.pressed.connect(
		func() -> void: Ajustes.poner_pantalla_completa(not Ajustes.pantalla_completa)
	)
	pantalla.visible = not OS.has_feature("mobile")
	columna.add_child(pantalla)
	columna.add_child(Ajustes.boton_sonido())
	var menu := Estilo.boton("SALIR AL MENÚ", Paleta.ROJO_SOMBRA)
	menu.pressed.connect(_ir_al_menu)
	columna.add_child(menu)
	raiz.add_child(columna)
	return raiz


func _ir_al_menu() -> void:
	get_tree().paused = false
	_pausa.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var oscurecer := create_tween()
	oscurecer.tween_property(_velo, "modulate:a", 1.0, FUNDIDO_SEGUNDOS)
	await oscurecer.finished
	get_tree().change_scene_to_file(ESCENA_MENU)
