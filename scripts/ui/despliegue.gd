class_name Despliegue
extends Control
# Fase 2 — Despliegue (docs/reglamento.md, ≈5 s): los cuatro tanques con sus
# cualidades en barras (blindaje, puntería, peso y acoples) y se pasa
# directamente al combate. Tocar la pantalla lo salta.
# No se enseñan los Niveles de las piezas: solo las cualidades.

signal terminado

const ESCENA_TANQUE: PackedScene = preload("res://scenes/guerra/tanque.tscn")
const SEGMENTOS: int = 10
const ANCHO_PANEL: int = 200
const ALTO_PANEL: int = 92

var partida: EstadoPartida
var _terminado: bool = false


func _ready() -> void:
	ControlesTactiles.pedir(self, [] as Array[Dictionary], Vector2(449, 4))  # II arriba a la derecha
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if partida == null:
		partida = EstadoPartida.new()
		partida.repartir()
	Estilo.montar_pantalla(self, "CUALIDADES A LA VISTA", "DESPLIEGUE")

	# 2×2: azules a la izquierda, rojos a la derecha.
	var por_equipo: Array[int] = [0, 0]
	for i in partida.jugadores.size():
		var jugador: EstadoPartida.Jugador = partida.jugadores[i]
		var fila: int = por_equipo[jugador.equipo]
		por_equipo[jugador.equipo] += 1
		var panel := _crear_panel(i)
		var destino := Vector2(
			24 if jugador.equipo == 0 else 480 - 24 - ANCHO_PANEL, 56 + fila * (ALTO_PANEL + 10)
		)
		panel.position = destino + Vector2(-260 if jugador.equipo == 0 else 260, 0)
		add_child(panel)
		var entrada := create_tween()
		entrada.tween_interval(0.08 * i)
		entrada.tween_property(panel, "position", destino, 0.3).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)

	var vs := Estilo.contenedor_panel(Paleta.ORO_MEDIO, Paleta.ORO_LUZ)
	vs.add_child(Estilo.etiqueta("VS", Estilo.LETRA_TITULO, Paleta.CONTORNO))
	vs.position = Vector2(229, 140)
	add_child(vs)

	var temporizador := get_tree().create_timer(Constantes.DESPLIEGUE_DURACION_SEGUNDOS, false)
	temporizador.timeout.connect(_terminar)


func _gui_input(event: InputEvent) -> void:
	var clic := event as InputEventMouseButton
	if clic != null and clic.pressed:
		_terminar()


func _terminar() -> void:
	if _terminado:
		return
	_terminado = true
	terminado.emit()


func _crear_panel(indice: int) -> Control:
	var jugador: EstadoPartida.Jugador = partida.jugadores[indice]
	var cualidades := partida.cualidades(indice)
	var azul := jugador.equipo == 0
	var panel := Panel.new()
	panel.size = Vector2(ANCHO_PANEL, ALTO_PANEL)
	panel.add_theme_stylebox_override("panel", Estilo.panel(Paleta.SUELO_OSCURO, Paleta.ACERO_SOMBRA))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# barra de nombre con el color de la tripulación
	var barra := ColorRect.new()
	barra.color = Paleta.AZUL_MEDIO if azul else Paleta.ROJO_MEDIO
	barra.position = Vector2(1, 1)
	barra.size = Vector2(ANCHO_PANEL - 2, 12)
	panel.add_child(barra)
	var nombre := Estilo.etiqueta(jugador.nombre, Estilo.LETRA, Paleta.BLANCO)
	nombre.position = Vector2(4, 1)
	panel.add_child(nombre)
	var peso := Estilo.etiqueta(
		"%d T" % cualidades.peso,
		Estilo.LETRA,
		Paleta.ORO_LUZ if cualidades.peso == Constantes.PESO_PERFECTO else Paleta.BLANCO
	)
	peso.position = Vector2(ANCHO_PANEL - 34, 1)
	panel.add_child(peso)

	# aleaciones activas: una chapa del color de cada una con su ×N
	var chapas := HBoxContainer.new()
	chapas.add_theme_constant_override("separation", 2)
	chapas.position = Vector2(80, 2)
	for aleacion: String in cualidades.aleaciones:
		var chapa := PanelContainer.new()
		var estilo := Estilo.panel(ColorAleacion.de(aleacion), Paleta.CONTORNO)
		estilo.content_margin_left = 2
		estilo.content_margin_right = 2
		estilo.content_margin_top = 0
		estilo.content_margin_bottom = 0
		chapa.add_theme_stylebox_override("panel", estilo)
		var texto := "%s×%d" % [Constantes.ALEACIONES[aleacion]["nombre"].left(4), cualidades.aleacion(aleacion)]
		chapa.add_child(Estilo.etiqueta(texto, Estilo.LETRA, ColorAleacion.texto_sobre(aleacion)))
		chapas.add_child(chapa)
	panel.add_child(chapas)

	# el tanque, girando
	var fondo := ColorRect.new()
	fondo.color = Paleta.CONTORNO
	fondo.position = Vector2(4, 16)
	fondo.size = Vector2(72, 72)
	panel.add_child(fondo)
	var visor := VisorModelo.new()
	visor.tamano_camara = 3.0
	visor.altura_mirada = 0.55
	visor.velocidad_giro = 0.7
	visor.position = Vector2(4, 16)
	visor.size = Vector2(72, 72)
	panel.add_child(visor)
	var tanque: Tanque = ESCENA_TANQUE.instantiate()
	tanque.piloto = Tanque.Piloto.NINGUNO
	tanque.configurar(jugador.nombre, jugador.equipo, jugador.pintura, cualidades)
	visor.poner_nodo(tanque)
	tanque.activo = false

	# cualidades en barras
	var filas := [
		["VIDA", float(cualidades.vida) / _blindaje_maximo()],
		["PUNT", float(cualidades.punteria) / Constantes.PUNTERIA_MAXIMA],
		["DAÑO", float(cualidades.dano_por_disparo) / Constantes.PESO_DANO_ALTO],
		["VEL", cualidades.velocidad / Constantes.VELOCIDAD_RAPIDA_MAXIMA],
	]
	for f in filas.size():
		var y: int = 16 + f * 12
		var etiqueta := Estilo.etiqueta(filas[f][0], Estilo.LETRA, Paleta.ACERO_LUZ)
		etiqueta.position = Vector2(82, y)
		panel.add_child(etiqueta)
		var segmentos := BarraSegmentos.new()
		segmentos.segmentos = SEGMENTOS
		segmentos.ancho_segmento = 7
		segmentos.alto = 5
		segmentos.color_lleno = Paleta.ARENA_LUZ
		segmentos.position = Vector2(112, y + 4)
		panel.add_child(segmentos)
		segmentos.llenos = 0.0
		var tween := segmentos.create_tween()
		tween.tween_interval(0.35)
		tween.tween_property(segmentos, "llenos", ceilf(filas[f][1] * SEGMENTOS), 0.4)

	var acople := Estilo.contenedor_panel(Paleta.CONTORNO, Paleta.ACERO_SOMBRA)
	var texto_acople := Estilo.etiqueta(_texto_acoples(cualidades.acoples), Estilo.LETRA, Paleta.ORO_LUZ)
	if not cualidades.acoples.tiene_escudo:
		texto_acople.add_theme_color_override("font_color", Paleta.ACERO_MEDIO)
	acople.add_child(texto_acople)
	acople.position = Vector2(82, 69)
	panel.add_child(acople)
	return panel


func _texto_acoples(acoples: Acoples.Resultado) -> String:
	if not acoples.tiene_escudo:
		return "SIN ACOPLE"
	var partes: Array[String] = ["ESCUDO %d" % acoples.escudo_cantidad]
	if acoples.tiene_refrigeracion:
		partes.append("REFRIG.")
	if acoples.tiene_turbo:
		partes.append("TURBO")
	return " · ".join(partes)


## Blindaje con las 2 piezas de Nivel más alto posibles (Nivel 8 + Nivel 8).
func _blindaje_maximo() -> float:
	return float(Constantes.NIVELES_NOMBRES.size() * 2 * Constantes.BLINDAJE_MULTIPLICADOR)
