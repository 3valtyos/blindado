class_name PantallaColocacion
extends Node
# Colocación del Modo Estrategia (60 s): eliges 4 tanques de tu mano y los
# pones en tus 3 filas. Coger de la bandeja y soltar en el tablero (o pulsar
# y pulsar), arrastrar uno puesto para moverlo, clic derecho para quitarlo y
# R para girarlo. La zona del rival está tapada por la niebla. Al acabar el
# tiempo se completa solo. La bandeja de la izquierda es BandejaColocacion y
# el panel de la derecha, PanelColocacion.

signal terminado(colocaciones: Array[ColocacionEstrategia])

var estado: EstadoEstrategia
var _tablero: TableroVista
var _ui: Control
var _fichas: Array[ColocacionEstrategia] = []  ## las puestas, en orden
var _bandeja: BandejaColocacion
var _llevando: TanqueEstrategia
var _desde_bandeja: bool = false  ## arrastrando desde un botón de la bandeja
var _arrastrando: ColocacionEstrategia
var _seleccion: ColocacionEstrategia
var _hover := Vector2i(-1, -1)
var _raton := Vector2(-1, -1)  ## lo ve _input antes que los botones
var _tiempo: float = Constantes.ESTRATEGIA_COLOCACION_SEGUNDOS
var _reloj: Label
var _panel: PanelColocacion
var _hecho: bool = false


func _ready() -> void:
	# en fila bajo la lista de tanques (GIRAR ya tiene su botón)
	ControlesTactiles.pedir(self, [
		{"texto": "<", "tecla": KEY_Q}, {"texto": ">", "tecla": KEY_E}, {"texto": "X", "tecla": KEY_BACKSPACE},
	] as Array[Dictionary], Vector2(4, 196), true)
	_tablero = TableroVista.new()
	add_child(_tablero)
	_tablero.montar(estado.mapa)
	_tablero.capas.poner_niebla()
	# un poco más lejos y a la derecha, para que quepan la bandeja y el panel
	_tablero.encuadrar(13.4, -0.55)
	var capa := CanvasLayer.new()
	add_child(capa)
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(_ui)
	_montar_ui()
	_actualizar()


func _montar_ui() -> void:
	var cabecera := Estilo.cabecera("RONDA %d · %s" % [estado.ronda, estado.mapa.titulo()], "COLOCA")
	cabecera.position = Vector2(4, 4)
	_ui.add_child(cabecera)
	_reloj = Estilo.etiqueta_sombra("", Estilo.LETRA_TITULO, Paleta.ORO_LUZ)
	_reloj.position = Vector2(196, 4)
	_reloj.size.x = 88
	_reloj.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ui.add_child(_reloj)
	_bandeja = BandejaColocacion.new(estado.mano(0))
	_bandeja.position = Vector2(4, 50)
	_bandeja.cogido.connect(_coger)
	_ui.add_child(_bandeja)

	_panel = PanelColocacion.new()
	_panel.girar_pedido.connect(_girar_seleccion)
	_panel.listo_pedido.connect(_terminar)
	_ui.add_child(_panel)
	var ayuda := Estilo.etiqueta("X QUITA EL ELEGIDO · < > GIRAN LA VISTA" if ControlesTactiles.activo() else "CLIC DCHO. QUITA · Q/E GIRA LA VISTA", Estilo.LETRA, Paleta.ACERO_MEDIO)
	ayuda.position = Vector2(6, 252)
	_ui.add_child(ayuda)


func _process(delta: float) -> void:
	if _hecho:
		return
	var antes := ceili(_tiempo)
	_tiempo -= delta
	_reloj.text = Estilo.formato_tiempo(_tiempo)
	_reloj.add_theme_color_override("font_color", Paleta.ROJO_LUZ if _tiempo < 10.0 else Paleta.ORO_LUZ)
	if ceili(_tiempo) != antes and _tiempo < 10.0 and _tiempo > 0.0:
		Sonido.tocar("cuenta", -10.0)
	if _tiempo <= 0.0:
		_completar_solo()
		_terminar()
		return
	var casilla := _tablero.casilla_en_pantalla(_raton)
	# el botón de la bandeja se queda el ratón: soltar sobre el tablero se ve aquí
	if _desde_bandeja and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_desde_bandeja = false
		if _llevando != null and _libre(casilla):
			_poner(_llevando, casilla)
	if casilla != _hover:
		_hover = casilla
		_pintar_casillas()


func _input(event: InputEvent) -> void:
	var movimiento := event as InputEventMouse
	if movimiento != null:
		_raton = movimiento.position


func _unhandled_input(event: InputEvent) -> void:
	if _hecho:
		return
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo:
		match tecla.physical_keycode:
			KEY_R:
				_girar_seleccion()
			KEY_BACKSPACE, KEY_DELETE:
				if _seleccion != null:
					_quitar(_seleccion)
					_actualizar()
			KEY_Q:
				_tablero.girar_camara(-1)
			KEY_E:
				_tablero.girar_camara(1)
	var boton := event as InputEventMouseButton
	if boton == null:
		return
	var casilla := _tablero.casilla_en_pantalla(boton.position)
	var puesta := _puesta_en(casilla)
	if boton.button_index == MOUSE_BUTTON_RIGHT and boton.pressed:
		if puesta != null:
			_quitar(puesta)
		_llevando = null
		_actualizar()
	elif boton.button_index == MOUSE_BUTTON_LEFT and boton.pressed:
		if _llevando != null and _libre(casilla):
			_poner(_llevando, casilla)
		elif puesta != null:
			_seleccion = puesta
			_arrastrando = puesta
			Sonido.tocar("boton", -10.0, 1.3)
			_actualizar()
	elif boton.button_index == MOUSE_BUTTON_LEFT and not boton.pressed:
		if _llevando != null and _libre(casilla):
			_poner(_llevando, casilla)
		elif _arrastrando != null and _libre(casilla):
			_arrastrando.casilla = casilla
			_tablero.mover_ficha(_arrastrando, casilla, 0.1)
			Sonido.tocar("caja_golpe", -14.0, 1.6)
			_actualizar()
		_arrastrando = null


# --- acciones ----------------------------------------------------------------

func _coger(tanque: TanqueEstrategia) -> void:
	if _fichas.size() >= Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS:
		Estilo.anuncio(_ui, "SOLO 4 TANQUES", Paleta.ROJO_LUZ, 120, 0.6)
		Sonido.tocar("descarte", -8.0, 0.7)
		return
	_llevando = tanque
	_desde_bandeja = true
	Sonido.tocar("carta", -8.0, 1.2)
	_actualizar()


func _poner(tanque: TanqueEstrategia, casilla: Vector2i) -> void:
	var colocacion := ColocacionEstrategia.new(tanque, casilla, TableroEstrategia.mira_inicial(0))
	_fichas.append(colocacion)
	_tablero.poner_ficha(colocacion, tanque, 0, casilla, colocacion.mira)
	_llevando = null
	_seleccion = colocacion
	_actualizar()


func _quitar(colocacion: ColocacionEstrategia) -> void:
	_fichas.erase(colocacion)
	_tablero.quitar_ficha(colocacion)
	if _seleccion == colocacion:
		_seleccion = null
	Sonido.tocar("descarte", -8.0)


func _girar_seleccion() -> void:
	if _seleccion == null:
		return
	var i := TableroEstrategia.DIRECCIONES.find(_seleccion.mira)
	_seleccion.mira = TableroEstrategia.DIRECCIONES[(i + 1) % 4]
	_tablero.girar_ficha(_seleccion, _seleccion.mira)
	Sonido.tocar("boton", -10.0, 0.8)
	_actualizar()


## Se acabó el tiempo: BotColocacion completa con los más fuertes.
func _completar_solo() -> void:
	for nueva in BotColocacion.completar(estado.mano(0), _fichas, 0):
		_poner(nueva.tanque, nueva.casilla)


func _terminar() -> void:
	if _hecho or _fichas.size() != Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS:
		return
	_hecho = true
	_tablero.marcar({})
	Sonido.tocar("revelar")
	terminado.emit(_fichas)


# --- consultas y pintado -------------------------------------------------------

func _puesta_en(casilla: Vector2i) -> ColocacionEstrategia:
	for colocacion in _fichas:
		if colocacion.casilla == casilla:
			return colocacion
	return null


func _libre(casilla: Vector2i) -> bool:
	return TableroEstrategia.es_zona_propia(casilla, 0) and _puesta_en(casilla) == null


func _actualizar() -> void:
	_bandeja.actualizar(_fichas, _llevando)
	var info := "COGE UN TANQUE DE LA IZQUIERDA Y SUÉLTALO EN EL TABLERO. EN LA BATALLA LOS MANDAS TÚ, TURNO A TURNO."
	if _llevando != null:
		info = "%s: SUÉLTALO EN TUS 3 FILAS" % _llevando.nombre().to_upper()
	elif _seleccion != null:
		info = PanelColocacion.ficha(_seleccion.tanque)
	_panel.mostrar(info, _seleccion != null, _fichas.size() == Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS)
	var parejas: Array = []
	var bonus := EscuadronesEstrategia.calcular(_fichas)
	for i in _fichas.size():
		for j in range(i + 1, _fichas.size()):
			if bonus[i]["grupo"] > 1 and _fichas[i].tanque.tipo == _fichas[j].tanque.tipo and TableroEstrategia.distancia(_fichas[i].casilla, _fichas[j].casilla) == 1:
				parejas.append([_fichas[i].casilla, _fichas[j].casilla])
	_tablero.marcar_escuadrones(parejas)
	_pintar_casillas()


## Verde: dónde puedes soltar; amarillo: bajo el ratón; rojo tenue: a dónde
## llega el seleccionado; azul: el seleccionado.
func _pintar_casillas() -> void:
	var casillas: Dictionary = {}
	if _seleccion != null and _llevando == null:
		var datos := _seleccion.tanque.datos()
		for y in Constantes.ESTRATEGIA_TABLERO:
			for x in Constantes.ESTRATEGIA_TABLERO:
				var d := TableroEstrategia.distancia(_seleccion.casilla, Vector2i(x, y))
				if d >= datos["alcance_min"] and d <= datos["alcance"] and y >= Constantes.ESTRATEGIA_FILAS_PROPIAS:
					casillas[Vector2i(x, y)] = Paleta.ROJO_MEDIO
		casillas[_seleccion.casilla] = Paleta.AZUL_LUZ
	if _llevando != null or _arrastrando != null:
		for y in Constantes.ESTRATEGIA_FILAS_PROPIAS:
			for x in Constantes.ESTRATEGIA_TABLERO:
				if _libre(Vector2i(x, y)):
					casillas[Vector2i(x, y)] = Paleta.OLIVA_LUZ
	if TableroEstrategia.dentro(_hover):
		casillas[_hover] = Paleta.ORO_LUZ
	_tablero.marcar(casillas)
