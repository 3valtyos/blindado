class_name HudBatalla
extends CanvasLayer
# Lo que se ve encima de la batalla del Modo Estrategia: la vida total de
# cada ejército, el turno y de quién es la fase (con FIN DEL TURNO en la
# tuya), todo en una franja fina arriba; la velocidad de las animaciones
# (×1/×2) abajo a la izquierda; las barritas y puntos de acción de cada
# tanque (MarcadoresTanques), los números que flotan y, al acabar, el
# resultado con la clave de la batalla (MVP con su marca sobre el tanque,
# margen) y VER JUGADA, REPETIR y SEGUIR.

signal repetir_pedido
signal seguir_pedido
signal jugada_pedida
signal fin_fase_pedido

const ANCHO_TOTAL: int = 110
const ALTO_FRANJA: int = 22

var tablero: TableroVista
var inicio: Array[Dictionary] = []
var raiz: Control

var marcadores: MarcadoresTanques
var _vida: Array[int] = []
var _totales: Array[ColorRect] = []
var _turno: Label
var _velocidad: Button
var _fase: Label
var _fin_fase: Button
var _final: PanelFinalBatalla
var _marca_mvp: Label
var _mvp_id: int = -1
var _marca_jugada: Label
var _jugada_id: int = -1
var _temblor: float = 0.0
var _latido: Tween


func _ready() -> void:
	raiz = Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)
	marcadores = MarcadoresTanques.new()
	marcadores.tablero = tablero
	marcadores.inicio = inicio
	raiz.add_child(marcadores)
	_montar_franja()
	_velocidad = Estilo.boton("×1 X")
	_velocidad.focus_mode = Control.FOCUS_NONE
	_velocidad.position = Vector2(4, 248)
	_velocidad.custom_minimum_size = Vector2(36, 0)
	_velocidad.pressed.connect(_cambiar_velocidad)
	raiz.add_child(_velocidad)
	_fin_fase = Estilo.boton("FIN DEL TURNO", Paleta.OLIVA_SOMBRA)
	_fin_fase.position = Vector2(382, 244)
	_fin_fase.custom_minimum_size = Vector2(94, 0)
	_fin_fase.focus_mode = Control.FOCUS_NONE
	_fin_fase.visible = false
	_fin_fase.pressed.connect(func() -> void: fin_fase_pedido.emit())
	raiz.add_child(_fin_fase)
	_montar_final()


## La franja de arriba: tu vida total, el turno y la fase, y la del rival.
func _montar_franja() -> void:
	var franja := ColorRect.new()
	franja.color = Paleta.CONTORNO
	franja.size = Vector2(480, ALTO_FRANJA)
	franja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(franja)
	var raya := ColorRect.new()
	raya.color = Paleta.SUELO_CLARO
	raya.position = Vector2(0, ALTO_FRANJA)
	raya.size = Vector2(480, 1)
	raya.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(raya)
	for lado in 2:
		var nombre := Estilo.etiqueta_sombra("TÚ" if lado == 0 else "RIVAL", Estilo.LETRA, Paleta.AZUL_LUZ if lado == 0 else Paleta.ROJO_LUZ)
		nombre.size = nombre.get_minimum_size()
		nombre.position = Vector2(5, 5) if lado == 0 else Vector2(475 - nombre.size.x, 5)
		raiz.add_child(nombre)
		var x: float = 22.0 if lado == 0 else 480.0 - 40.0 - ANCHO_TOTAL
		var fondo := ColorRect.new()
		fondo.color = Paleta.SUELO_OSCURO
		fondo.position = Vector2(x, 8)
		fondo.size = Vector2(ANCHO_TOTAL, 6)
		fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz.add_child(fondo)
		var relleno := ColorRect.new()
		relleno.color = Paleta.AZUL_MEDIO if lado == 0 else Paleta.ROJO_MEDIO
		relleno.position = Vector2(x + 1, 9)
		relleno.size = Vector2(ANCHO_TOTAL - 2, 4)
		relleno.mouse_filter = Control.MOUSE_FILTER_IGNORE
		raiz.add_child(relleno)
		_totales.append(relleno)
	_turno = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ARENA_LUZ)
	_turno.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_turno.position = Vector2(170, 0)
	_turno.size.x = 140
	raiz.add_child(_turno)
	_fase = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.AZUL_LUZ)
	_fase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_fase.position = Vector2(170, 10)
	_fase.size.x = 140
	raiz.add_child(_fase)


## El resultado final (PanelFinalBatalla) y las marcas MVP y ¡AQUÍ!.
func _montar_final() -> void:
	_marca_mvp = _marca("MVP", Paleta.ORO_LUZ)
	_marca_jugada = _marca("¡AQUÍ!", Paleta.BRASA)
	_final = PanelFinalBatalla.new()
	raiz.add_child(_final)
	_final.repetir_pedido.connect(func() -> void: repetir_pedido.emit())
	_final.jugada_pedida.connect(func() -> void: jugada_pedida.emit())
	_final.seguir_pedido.connect(func() -> void: seguir_pedido.emit())


func _marca(texto: String, color: Color) -> Label:
	var etiqueta := Estilo.etiqueta_sombra(texto, Estilo.LETRA, color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	etiqueta.visible = false
	raiz.add_child(etiqueta)
	return etiqueta


## Una barrita por tanque, con su vida al empezar.
func preparar(vidas: Array[int]) -> void:
	_vida = vidas.duplicate()
	marcadores.preparar(vidas)
	_actualizar_totales()


func empezar() -> void:
	_final.visible = false
	marcadores.poner_estados({})
	latir_fin(false)
	poner_fase(-1)
	_turno.text = ""
	_mvp_id = -1
	_jugada_id = -1


## Señala al tanque que va a caer en la jugada clave.
func marcar_jugada(clave: Dictionary) -> void:
	_jugada_id = clave["victima"]


func poner_turno(turno: int) -> void:
	_turno.text = "TURNO %d/%d" % [turno, Constantes.ESTRATEGIA_TURNOS_MAXIMOS] if turno > 0 else "MINAS"


## De quién es la fase (-1: de nadie, p. ej. al repetir). En la tuya sale
## FIN DEL TURNO.
func poner_fase(lado: int) -> void:
	_fase.text = {0: "TU FASE", 1: "RIVAL · ESPACIO: RÁPIDO"}.get(lado, "")
	_fase.add_theme_color_override("font_color", Paleta.AZUL_LUZ if lado == 0 else Paleta.ROJO_LUZ)
	_fin_fase.visible = lado == 0


## FIN DEL TURNO late (cuando ya no te queda nada útil que hacer).
func latir_fin(si: bool) -> void:
	if _latido != null:
		_latido.kill()
		_latido = null
	_fin_fase.modulate = Color.WHITE
	if si:
		_latido = _fin_fase.create_tween().set_loops()
		_latido.tween_property(_fin_fase, "modulate", Color(1.6, 1.6, 1.2), 0.35)
		_latido.tween_property(_fin_fase, "modulate", Color.WHITE, 0.35)


func poner_vida(id: int, vida: int) -> void:
	_vida[id] = vida
	marcadores.poner_vida(id, vida)
	_actualizar_totales()


## Un texto que sube y se desvanece sobre una casilla.
func flotar(casilla: Vector2i, texto: String, color: Color) -> void:
	var etiqueta := Estilo.etiqueta_sombra(texto, Estilo.LETRA, color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	raiz.add_child(etiqueta)
	etiqueta.position = tablero.en_pantalla(casilla, 1.1) - Vector2(etiqueta.get_minimum_size().x / 2.0, 8)
	var tween := etiqueta.create_tween()
	tween.tween_property(etiqueta, "position:y", etiqueta.position.y - 14.0, 0.7).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(etiqueta, "modulate:a", 0.0, 0.3).set_delay(0.5)
	tween.tween_callback(etiqueta.queue_free)


func temblor(fuerza: float) -> void:
	_temblor = maxf(_temblor, fuerza)


func terminar(ganador: int, resumen: Dictionary) -> void:
	poner_fase(-1)
	_jugada_id = -1
	_mvp_id = resumen["mvp"]
	_final.mostrar(ganador, resumen, inicio)
	Sonido.tocar("victoria" if ganador == 0 else "derrota")


func _process(delta: float) -> void:
	_seguir_ficha(_marca_mvp, _mvp_id, 1.25)
	_seguir_ficha(_marca_jugada, _jugada_id, 1.25)
	# temblor en tiempo real (no se acelera con ×2)
	var real := delta / maxf(Engine.time_scale, 0.01)
	_temblor = maxf(0.0, _temblor - real * 12.0)
	tablero.camara.h_offset = randf_range(-1.0, 1.0) * _temblor * 0.02
	tablero.camara.v_offset = randf_range(-1.0, 1.0) * _temblor * 0.02


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode == KEY_X:
		_cambiar_velocidad()


## Pone la etiqueta encima de la ficha (si sigue en el tablero).
func _seguir_ficha(etiqueta: Label, id: int, altura: float) -> void:
	var nodo := tablero.ficha(id) if id >= 0 else null
	etiqueta.visible = nodo != null
	if nodo != null:
		var punto := tablero.camara.unproject_position(nodo.position + Vector3.UP * altura)
		etiqueta.position = (punto - Vector2(etiqueta.get_minimum_size().x / 2.0, 6.0 + 2.0 * sin(Time.get_ticks_msec() / 150.0))).round()


func _cambiar_velocidad() -> void:
	Engine.time_scale = 1.0 if Engine.time_scale > 1.5 else 2.0
	_velocidad.text = "×%d X" % roundi(Engine.time_scale)
	Sonido.tocar("boton", -6.0)


func _actualizar_totales() -> void:
	for lado in 2:
		var actual: int = 0
		var maximo: int = 0
		for id in inicio.size():
			if inicio[id]["lado"] == lado:
				actual += _vida[id]
				maximo += inicio[id]["vida"]
		_totales[lado].size.x = (ANCHO_TOTAL - 2) * (float(actual) / maxf(1.0, maximo))
