class_name HudGuerra
extends CanvasLayer
# HUD de la guerra (se construye por código, todo a 480×270):
# - arriba: vida total de cada tripulación y tiempo;
# - abajo a la izquierda: CALOR del tanque del jugador (y TURBO si lo tiene);
# - encima de cada tanque: nombre y vida; números de daño flotantes;
# - al acabar: ¡VICTORIA! / DERROTA y el botón REVANCHA.

signal revancha_pedida
signal menu_pedido

const SEGMENTOS_CALOR: int = 10

var _barra_azul: BarraSegmentos
var _barra_roja: BarraSegmentos
var _tiempo: Label
var _barra_calor: BarraSegmentos
var _etiqueta_calor: Label
var _etiqueta_turbo: Label
var _marcadores: Dictionary = {}  # Tanque -> Control
var _capa_marcadores: Control
var _aviso: Label
var _jugador: Tanque
var _minimapa: Minimapa
var _mira: CapaMira
var _huecos_pilotos: Array[Control] = []
var _capa_afectado: CapaAfectado
var _reparacion_pendiente: Dictionary = {}  ## tanque -> vida reparada aún sin mostrar


func _ready() -> void:
	layer = 10
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	_capa_marcadores = Control.new()
	_capa_marcadores.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa_marcadores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(_capa_marcadores)

	# Franjas de peligro arriba y abajo, como un marco.
	var franja_arriba := Estilo.franja_peligro(4)
	franja_arriba.set_anchors_preset(Control.PRESET_TOP_WIDE)
	raiz.add_child(franja_arriba)
	var franja_abajo := Estilo.franja_peligro(4)
	franja_abajo.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	franja_abajo.offset_top = -4
	raiz.add_child(franja_abajo)

	# los avisos de aleaciones rivales van por debajo de los paneles, para
	# que el marcador, el minimapa y el calor se lean siempre
	_capa_afectado = CapaAfectado.new()
	raiz.add_child(_capa_afectado)
	raiz.add_child(_crear_marcador_superior())
	var panel_calor := _crear_panel_calor()
	_capa_afectado.panel_calor = panel_calor
	raiz.add_child(panel_calor)

	_minimapa = Minimapa.new()
	_minimapa.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_minimapa.offset_left = -Minimapa.LADO - 8
	_minimapa.offset_right = -8
	_minimapa.offset_top = 10
	_minimapa.offset_bottom = 10 + Minimapa.LADO
	raiz.add_child(_minimapa)
	_mira = CapaMira.new()
	raiz.add_child(_mira)

	_aviso = Estilo.etiqueta_sombra("", Estilo.LETRA_TITULO, Paleta.ORO_LUZ)
	_aviso.set_anchors_preset(Control.PRESET_CENTER)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.grow_vertical = Control.GROW_DIRECTION_BOTH
	_aviso.position.y -= 50
	raiz.add_child(_aviso)


func _crear_marcador_superior() -> Control:
	var panel := Estilo.contenedor_panel(Paleta.SUELO_CLARO, Paleta.ACERO_MEDIO)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.position.y = 7
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 6)
	_barra_azul = BarraSegmentos.new()
	_barra_azul.segmentos = 20
	_barra_azul.ancho_segmento = 2
	_barra_azul.alto = 5
	_barra_azul.color_lleno = Paleta.AZUL_MEDIO
	_barra_azul.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_barra_roja = BarraSegmentos.new()
	_barra_roja.segmentos = 20
	_barra_roja.ancho_segmento = 2
	_barra_roja.alto = 5
	_barra_roja.color_lleno = Paleta.ROJO_MEDIO
	_barra_roja.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tiempo = Estilo.etiqueta("1:30", Estilo.LETRA, Paleta.ORO_LUZ)
	for _equipo in 2:
		var hueco := HBoxContainer.new()
		hueco.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_huecos_pilotos.append(hueco)
	fila.add_child(_huecos_pilotos[0])
	fila.add_child(_barra_azul)
	fila.add_child(_tiempo)
	fila.add_child(_barra_roja)
	fila.add_child(_huecos_pilotos[1])
	panel.add_child(fila)
	return panel


func _crear_panel_calor() -> Control:
	var panel := Estilo.contenedor_panel(Paleta.SUELO_CLARO, Paleta.ACERO_MEDIO)
	panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.position = Vector2(6, -10)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 1)
	var fila := HBoxContainer.new()
	_etiqueta_calor = Estilo.etiqueta("CALOR", Estilo.LETRA, Paleta.ACERO_LUZ)
	_etiqueta_turbo = Estilo.etiqueta("", Estilo.LETRA, Paleta.ACERO_MEDIO)
	_etiqueta_turbo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_etiqueta_turbo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fila.add_child(_etiqueta_calor)
	fila.add_child(_etiqueta_turbo)
	_barra_calor = BarraSegmentos.new()
	_barra_calor.segmentos = SEGMENTOS_CALOR
	_barra_calor.ancho_segmento = 7
	_barra_calor.alto = 5
	_barra_calor.color_lleno = Paleta.ARENA_LUZ
	columna.add_child(fila)
	columna.add_child(_barra_calor)
	panel.add_child(columna)
	return panel


# --- API -------------------------------------------------------------------

func seguir_jugador(tanque: Tanque) -> void:
	_jugador = tanque
	_minimapa.jugador = tanque
	_mira.jugador = tanque
	_capa_afectado.jugador = tanque
	if tanque != null:
		tanque.acierto.connect(func(_objetivo: Tanque) -> void: _mira.acierto())


func preparar_minimapa(arena: Arena) -> void:
	_minimapa.preparar(arena)


func golpe_recibido() -> void:
	_mira.golpe()


func anadir_tanque(tanque: Tanque) -> void:
	var marcador := Control.new()
	marcador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var color_equipo: Color = Paleta.AZUL_LUZ if tanque.equipo == 0 else Paleta.ROJO_LUZ
	var nombre := Estilo.etiqueta_sombra(tanque.nombre, Estilo.LETRA, Paleta.BLANCO)
	nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nombre.position = Vector2(-30, -15)
	nombre.size = Vector2(60, 12)
	var barra := BarraSegmentos.new()
	barra.segmentos = 12
	barra.ancho_segmento = 1
	barra.alto = 3
	barra.color_lleno = color_equipo
	barra.position = Vector2(-12, -2)
	barra.name = "Vida"
	# el calor del rival solo se ve si llevas Radar (ver _process)
	var calor := BarraSegmentos.new()
	calor.segmentos = 12
	calor.ancho_segmento = 1
	calor.alto = 2
	calor.color_lleno = Paleta.RADAR
	calor.position = Vector2(-12, 3)
	calor.name = "Calor"
	calor.visible = false
	marcador.add_child(nombre)
	marcador.add_child(barra)
	marcador.add_child(calor)
	_capa_marcadores.add_child(marcador)
	_marcadores[tanque] = marcador
	tanque.impactado.connect(_al_impactar)
	tanque.destruido.connect(_al_destruir)
	tanque.reparado.connect(_al_reparar)
	tanque.afectado.connect(_al_afectar)
	_actualizar_vida(tanque)


func actualizar(tiempo_restante: float, vida_equipos: Array[float]) -> void:
	_tiempo.text = Estilo.formato_tiempo(tiempo_restante)
	_tiempo.add_theme_color_override(
		"font_color", Paleta.ROJO_LUZ if tiempo_restante <= 10.0 else Paleta.ORO_LUZ
	)
	_barra_azul.llenos = vida_equipos[0] * _barra_azul.segmentos
	_barra_roja.llenos = vida_equipos[1] * _barra_roja.segmentos


func mostrar_aviso(texto: String, segundos: float = 1.2, tamano: int = Estilo.LETRA_TITULO) -> void:
	_aviso.text = texto
	_aviso.add_theme_font_size_override("font_size", tamano)
	_aviso.visible = true
	_aviso.scale = Vector2.ONE
	if segundos > 0.0:
		var tween := create_tween()
		tween.tween_interval(segundos)
		tween.tween_callback(func() -> void: _aviso.visible = false)


func mostrar_final(gana_jugador: bool, equipo_ganador: int, rondas: Array[int]) -> void:
	_aviso.visible = false
	CartelesGuerra.final(
		self, gana_jugador, equipo_ganador, rondas,
		func() -> void: revancha_pedida.emit(), func() -> void: menu_pedido.emit()
	)


func mostrar_ronda(gana_jugador: bool, equipo_ganador: int, rondas: Array[int]) -> void:
	_aviso.visible = false
	CartelesGuerra.ronda(self, gana_jugador, equipo_ganador, rondas)


## Pilotos de rondas ganadas a los lados del marcador de arriba.
func poner_marcador(rondas: Array[int]) -> void:
	for equipo in 2:
		var hueco: Control = _huecos_pilotos[equipo]
		for hijo in hueco.get_children():
			hijo.queue_free()
		hueco.add_child(CartelesGuerra.pilotos(equipo, rondas[equipo]))


# --- por frame ---------------------------------------------------------------

func _process(_delta: float) -> void:
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	for tanque: Tanque in _marcadores:
		if not is_instance_valid(tanque):
			continue
		var marcador: Control = _marcadores[tanque]
		var punto := tanque.global_position + Vector3.UP * 1.5
		marcador.position = camara.unproject_position(punto).round()
		var calor := marcador.get_node("Calor") as BarraSegmentos
		calor.visible = _ve_calor_de(tanque)
		if calor.visible:
			calor.llenos = tanque.calor.fraccion() * calor.segmentos
			calor.color_lleno = Paleta.BRASA if tanque.calor.bloqueado else Paleta.RADAR
	if is_instance_valid(_jugador):
		var calor := _jugador.calor
		_barra_calor.llenos = calor.fraccion() * SEGMENTOS_CALOR
		_barra_calor.color_lleno = Paleta.BRASA if calor.bloqueado else Paleta.ARENA_LUZ
		_etiqueta_calor.text = "¡BLOQUEADO!" if calor.bloqueado else "CALOR"
		_etiqueta_calor.add_theme_color_override(
			"font_color", Paleta.BRASA if calor.bloqueado else Paleta.ACERO_LUZ
		)
		if _jugador.cualidades.acoples.tiene_turbo:
			_etiqueta_turbo.text = " TURBO" if _jugador.turbo_listo() else " turbo"
			_etiqueta_turbo.add_theme_color_override(
				"font_color", Paleta.ORO_LUZ if _jugador.turbo_listo() else Paleta.ACERO_MEDIO
			)


func _actualizar_vida(tanque: Tanque) -> void:
	var marcador: Control = _marcadores.get(tanque)
	if marcador == null:
		return
	var barra := marcador.get_node("Vida") as BarraSegmentos
	barra.llenos = tanque.integridad.fraccion() * barra.segmentos


func _al_impactar(tanque: Tanque, perdida: int, absorbido: int) -> void:
	_actualizar_vida(tanque)
	var camara := get_viewport().get_camera_3d()
	if camara == null:
		return
	var punto := camara.unproject_position(tanque.global_position + Vector3.UP * 1.0).round()
	if perdida > 0:
		_numero_flotante("-%d" % perdida, punto, Paleta.ORO_LUZ, perdida >= Constantes.PESO_DANO_PERFECTO)
	if absorbido > 0:
		_numero_flotante("-%d" % absorbido, punto + Vector2(10, -4), Paleta.AZUL_LUZ, false)


func _al_reparar(tanque: Tanque, cantidad: int) -> void:
	_actualizar_vida(tanque)
	if tanque == _jugador:
		_capa_afectado.curado()
	# Soldadura repara de poco en poco: se suma y sale un solo "+N" cada rato
	var pendiente: int = _reparacion_pendiente.get(tanque, 0)
	_reparacion_pendiente[tanque] = pendiente + cantidad
	if pendiente == 0:
		get_tree().create_timer(Constantes.AVISO_CURA_AGRUPAR).timeout.connect(_mostrar_reparacion.bind(tanque))


func _mostrar_reparacion(tanque: Tanque) -> void:
	var total: int = _reparacion_pendiente.get(tanque, 0)
	_reparacion_pendiente.erase(tanque)
	var camara := get_viewport().get_camera_3d()
	if total > 0 and camara != null and is_instance_valid(tanque):
		var punto := camara.unproject_position(tanque.global_position + Vector3.UP * 1.0).round()
		_numero_flotante("+%d" % total, punto, Paleta.SOLDADURA, false)


func _al_afectar(tanque: Tanque, aleacion: String) -> void:
	if tanque == _jugador:
		_capa_afectado.afectado(aleacion)


## Radar: ves el calor de los rivales.
func _ve_calor_de(tanque: Tanque) -> bool:
	return (
		is_instance_valid(_jugador)
		and tanque.equipo != _jugador.equipo
		and _jugador.cualidades.aleacion("radar") > 0
	)


func _al_destruir(tanque: Tanque, _tirador: Node) -> void:
	var marcador: Control = _marcadores.get(tanque)
	if marcador != null:
		marcador.queue_free()
	_marcadores.erase(tanque)


## Número de daño que salta: aparece grande, se encoge de golpe y sube.
## Los golpes fuertes salen con letra de título.
func _numero_flotante(texto: String, punto: Vector2, color: Color, fuerte: bool) -> void:
	var tamano: int = Estilo.LETRA_TITULO if fuerte else Estilo.LETRA
	var label := Estilo.etiqueta_sombra(texto, tamano, color)
	var medida := label.get_minimum_size()
	label.pivot_offset = medida / 2.0
	label.position = (punto - medida / 2.0 + Vector2(randf_range(-6, 6), 0)).round()
	label.scale = Vector2.ONE * 1.8
	_capa_marcadores.add_child(label)
	var pop := create_tween()
	pop.tween_property(label, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 18.0, 0.8).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tween.tween_callback(label.queue_free)
