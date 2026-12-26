class_name PartidaEstrategia
extends Node
# Una partida del Modo Estrategia contra un bot (docs/modo_estrategia.md):
# por cada ronda, Mano (reparto + Taller) → Colocación → Revelación y
# batalla. Al mejor de 3; quien pierde una ronda recibe 6 tanques en la
# siguiente. Al final, Revancha o Menú. ESC pausa.

const ESCENA_MENU: String = "res://scenes/ui/menu.tscn"
const FUNDIDO_SEGUNDOS: float = 0.4

var estado: EstadoEstrategia
var _bot := BotColocacion.new()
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
	estado = EstadoEstrategia.new()
	_nueva_ronda()


func _nueva_ronda() -> void:
	estado.nueva_ronda()
	var mano := PantallaMano.new()
	mano.estado = estado
	mano.terminado.connect(_ir_a_colocar, CONNECT_ONE_SHOT)
	await _cambiar_a(mano)


func _ir_a_colocar() -> void:
	var colocacion := PantallaColocacion.new()
	colocacion.estado = estado
	colocacion.terminado.connect(_ir_a_la_batalla, CONNECT_ONE_SHOT)
	await _cambiar_a(colocacion)


func _ir_a_la_batalla(mias: Array[ColocacionEstrategia]) -> void:
	var batalla := PantallaBatalla.new()
	batalla.estado = estado
	batalla.colocaciones_0 = mias
	batalla.colocaciones_1 = _colocar_rival()
	match BatallaEstrategia.quien_elige(batalla.colocaciones_0, batalla.colocaciones_1):
		0:
			var dialogo := DialogoIniciativa.new()
			_actual.add_child(dialogo)
			batalla.cede = await dialogo.elegido
		1:
			batalla.cede = BotBatallaEstrategia.new().ceder_iniciativa()
			var aviso := DialogoIniciativa.new()
			aviso.rival_cede = batalla.cede
			_actual.add_child(aviso)
			await aviso.elegido
	batalla.terminado.connect(_al_acabar_ronda, CONNECT_ONE_SHOT)
	await _cambiar_a(batalla)


## El bot rival: usa el Taller si no llega a 31, elige 4 y los coloca
## (los de corto alcance delante).
func _colocar_rival() -> Array[ColocacionEstrategia]:
	if estado.puede_taller(1):
		estado.taller(1, BotColocacion.descartes_taller(estado.mano(1)))
	return _bot.colocar(BotColocacion.elegir(estado.mano(1)), 1, "listo")


func _al_acabar_ronda(ganador: int) -> void:
	Engine.time_scale = 1.0
	estado.registrar(ganador)
	if estado.terminada():
		var final := PantallaFinalEstrategia.new()
		final.estado = estado
		final.revancha_pedida.connect(nueva_partida, CONNECT_ONE_SHOT)
		final.menu_pedido.connect(_ir_al_menu, CONNECT_ONE_SHOT)
		await _cambiar_a(final)
	else:
		_nueva_ronda()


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
	aclarar.tween_property(_velo, "modulate:a", 0.0, FUNDIDO_SEGUNDOS * 1.5)
	await aclarar.finished
	_cambiando = false


# --- pausa -------------------------------------------------------------------

func _poner_pausa(valor: bool) -> void:
	if valor and _cambiando:
		return
	get_tree().paused = valor
	_pausa.visible = valor


func _crear_pausa() -> Control:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	var velo := ColorRect.new()
	velo.color = Color(Paleta.CONTORNO, 0.7)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.add_child(velo)
	var columna := VBoxContainer.new()
	columna.position = Vector2(165, 80)
	columna.custom_minimum_size = Vector2(150, 0)
	columna.add_theme_constant_override("separation", 5)
	var titulo := Estilo.etiqueta_sombra("PAUSA", Estilo.LETRA_GIGANTE, Paleta.ORO_LUZ)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	columna.add_child(titulo)
	var seguir := Estilo.boton("CONTINUAR", Paleta.OLIVA_SOMBRA)
	seguir.pressed.connect(_poner_pausa.bind(false))
	columna.add_child(seguir)
	var pantalla := Estilo.boton("PANTALLA COMPLETA (F11)")
	pantalla.pressed.connect(func() -> void: Ajustes.poner_pantalla_completa(not Ajustes.pantalla_completa))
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
	Engine.time_scale = 1.0
	_pausa.visible = false
	var oscurecer := create_tween()
	oscurecer.tween_property(_velo, "modulate:a", 1.0, FUNDIDO_SEGUNDOS)
	await oscurecer.finished
	get_tree().change_scene_to_file(ESCENA_MENU)
