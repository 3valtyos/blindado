class_name MandoBatalla
extends Node
# Lo que hace el jugador en su fase de la batalla: elegir uno de sus tanques
# (clic o TAB; la cámara se acerca un poco), elegir en el abanico de conos
# qué hace (MOVER o DESHACER, DISPARAR, TERMINAR) y después la casilla o el
# objetivo.
# - Al mover: la zona a la que llega (en onda desde el tanque), la ruta roja
#   con su coste, el fantasma del tanque en el destino y escuditos si allí le
#   tapan unos sacos.
# - Al apuntar: hasta dónde llega el disparo (rojo; apagado si algo lo tapa),
#   miras sobre los objetivos y, sobre el que tiene el ratón, la trayectoria,
#   el lado por el que le da y el daño exacto (también en su barra de vida).
# - Con ALT: dónde te pueden disparar los enemigos en su fase.
# Las pistas las dibuja PistasMando. No toca la batalla: pide las acciones
# con "pedido" y PantallaBatalla las hace y las anima. Clic derecho o ESC vuelve atrás; Z deshace el movimiento.

signal pedido(accion: Dictionary)  ## {tipo: mover|deshacer|disparar|objeto|terminar|fin_fase, unidad, casilla?, a?}

var batalla: BatallaEstrategia
var tablero: TableroVista
var marcadores: MarcadoresTanques
var capa: Control  ## donde se dibujan el abanico, la ruta y los avisos

var _menu: MenuConos
var _ruta: TrazoRuta
var _pistas: PistasMando
var _retratos: RetratosEscuadra
var _guia: GuiaBatalla
var _leyenda: LeyendaMapa
var _ayuda: Label
var _activo: bool = false
var _elegido: int = -1
var _modo: String = ""  ## "" | "menu" | "mover" | "disparar"
var _alcance: Dictionary = {}
var _encima := Vector2i(-1, -1)
var _asomado: String = ""  ## el cono que tiene el ratón encima (su zona ya se ve)


func _ready() -> void:
	_pistas = PistasMando.new(batalla, tablero, marcadores, capa)
	_ruta = TrazoRuta.new()
	capa.add_child(_ruta)
	_menu = MenuConos.new()
	capa.add_child(_menu)
	_menu.elegido.connect(_al_elegir)
	_menu.asomado.connect(_al_asomar)
	_ayuda = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ARENA_LUZ)
	_ayuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ayuda.position = Vector2(60, 233)
	_ayuda.size.x = 300
	capa.add_child(_ayuda)
	_retratos = RetratosEscuadra.new()
	capa.add_child(_retratos)
	_guia = GuiaBatalla.new()
	capa.add_child(_guia)
	_leyenda = LeyendaMapa.new()
	capa.add_child(_leyenda)
	_retratos.elegido.connect(func(id: int) -> void:
		if _activo:
			_elegir_tanque(id))


## Empieza (o sigue) la fase del jugador: sigue con el mismo tanque si aún
## puede hacer algo útil; si no, pasa al siguiente que pueda.
func activar() -> void:
	_activo = true
	_guia.esconder(false)
	_pistas.poner_acciones()
	if _elegido >= 0 and ConsultasMando.util(batalla, _elegido):
		_elegir_tanque(_elegido)
		return
	for unidad in batalla.activas():
		if ConsultasMando.util(batalla, unidad.id):
			_elegir_tanque(unidad.id)
			return
	_elegido = -1
	_retratos.poner(batalla, -1)
	_ayuda.text = "NADA MÁS QUE HACER · ENTER: FIN DEL TURNO"


## Un aviso en la línea de pistas, en dorado, que se va al cambiar de pista.
func avisar(texto: String) -> void:
	_ayuda.text = texto
	_ayuda.add_theme_color_override("font_color", Paleta.ORO_LUZ)
	var tween := _ayuda.create_tween()
	tween.tween_interval(3.0)
	tween.tween_callback(func() -> void: _ayuda.add_theme_color_override("font_color", Paleta.ARENA_LUZ))


## ¿Le queda a algún tanque tuyo algo útil (moverse o disparar a algo)?
func queda_algo() -> bool:
	return not ConsultasMando.pendiente(batalla).is_empty()


func desactivar() -> void:
	_activo = false
	_limpiar()
	_menu.cerrar()
	_ayuda.text = ""
	tablero.capas.quitar_zona("peligro")
	tablero.enfocar(Vector2i(-1, -1))


## Acaba tu fase: fuera puntos de acción, retratos y tanques apagados.
func acabar_fase() -> void:
	_elegido = -1
	_retratos.ocultar()
	_guia.esconder(true)
	for unidad in batalla.vivas(0):
		tablero.apagar_ficha(unidad.id, false)


func _process(_delta: float) -> void:
	if _activo and _modo == "menu" and _elegido >= 0 and _menu.visible:
		# el abanico sigue al tanque si se mueve la cámara
		_menu.seguir(tablero.en_pantalla(batalla.unidades[_elegido].casilla, 0.5))


func _unhandled_input(event: InputEvent) -> void:
	if not _activo:
		return
	var movimiento := event as InputEventMouseMotion
	if movimiento != null:
		_al_pasar(tablero.casilla_en_pantalla(movimiento.position))
		return
	var boton := event as InputEventMouseButton
	if boton != null and boton.pressed:
		if boton.button_index == MOUSE_BUTTON_RIGHT:
			_atras()
		elif boton.button_index == MOUSE_BUTTON_LEFT and not _menu.tapa(boton.position):
			_al_pulsar(tablero.casilla_en_pantalla(boton.position))
		return
	var tecla := event as InputEventKey
	if tecla == null or tecla.echo:
		return
	if tecla.physical_keycode == KEY_ALT:
		_pistas.peligro(tecla.pressed)
		return
	if not tecla.pressed:
		return
	match tecla.physical_keycode:
		KEY_H:
			_leyenda.alternar()
		KEY_TAB:
			_siguiente_tanque()
		KEY_Z:
			if _elegido >= 0 and batalla.puede_deshacer(_elegido):
				_pedir({"tipo": "deshacer", "unidad": _elegido})
		KEY_ESCAPE, KEY_BACKSPACE:
			if _modo == "mover" or _modo == "disparar":
				_atras()
				get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER:
			_guia.paso("fin_fase")
			pedido.emit({"tipo": "fin_fase"})


func _texto_atras() -> String:
	return "<-: ATRÁS" if ControlesTactiles.activo() else "CLIC DCHO.: ATRÁS"


func _al_pulsar(casilla: Vector2i) -> void:
	var tuyo := ConsultasMando.tanque_en(batalla, casilla, 0)
	match _modo:
		"mover":
			if _alcance.has(casilla):
				_pedir({"tipo": "mover", "unidad": _elegido, "casilla": casilla})
			elif tuyo >= 0:
				_elegir_tanque(tuyo)
		"disparar":
			var enemigo := ConsultasMando.tanque_en(batalla, casilla, 1)
			if enemigo >= 0 and ConsultasMando.ids_objetivo(batalla, _elegido).has(enemigo):
				_pedir({"tipo": "disparar", "unidad": _elegido, "a": enemigo})
			elif batalla.objetos(_elegido).has(casilla):
				_pedir({"tipo": "objeto", "unidad": _elegido, "casilla": casilla})
			elif tuyo >= 0:
				_elegir_tanque(tuyo)
		_:
			if tuyo >= 0:
				_elegir_tanque(tuyo)


func _al_elegir(accion: String) -> void:
	match accion:
		"mover":
			_modo = "mover"
			_menu.cerrar()
			_alcance = batalla.alcance(_elegido)
			if _asomado != "mover":
				_pistas.quitar_zonas()
				_pistas.zona_movimiento(_elegido, _alcance)
			_ayuda.text = "PULSA UNA CASILLA AZUL · " + _texto_atras()
			_guia.paso("mover")
			_al_pasar(_encima)
		"deshacer":
			_pedir({"tipo": "deshacer", "unidad": _elegido})
		"disparar":
			_modo = "disparar"
			_menu.cerrar()
			if _asomado != "disparar":
				_pistas.quitar_zonas()
				_pistas.zona_de_tiro(_elegido, true)
			_pistas.miras(_elegido)
			_ayuda.text = "PULSA UN OBJETIVO · " + _texto_atras()
			_guia.paso("disparar")
			_al_pasar(_encima)
		"terminar":
			_pedir({"tipo": "terminar", "unidad": _elegido})


func _al_pasar(casilla: Vector2i) -> void:
	_encima = casilla
	_ruta.quitar()
	_pistas.quitar_de_casilla()
	var hay := ConsultasMando.tanque_en(batalla, casilla, -1)
	if hay >= 0:
		_pistas.sobre_tanque(hay, _modo != "disparar")
	if _elegido < 0:
		return
	var unidad := batalla.unidades[_elegido]
	if _modo == "mover" and _alcance.has(casilla):
		var camino := batalla.camino(_elegido, casilla)
		var puntos := PackedVector2Array([tablero.en_pantalla(unidad.casilla, 0.1)])
		for paso in camino:
			puntos.append(tablero.en_pantalla(paso, 0.1))
		_ruta.poner(puntos, _alcance[casilla], unidad.movimiento())
		var antes: Vector2i = camino[-2] if camino.size() >= 2 else unidad.casilla
		_pistas.destino(_elegido, casilla, casilla - antes)
	elif _modo == "disparar":
		var enemigo := ConsultasMando.tanque_en(batalla, casilla, 1)
		if enemigo >= 0 and ConsultasMando.ids_objetivo(batalla, _elegido).has(enemigo):
			_pistas.apuntar_a_tanque(_elegido, enemigo)
		elif batalla.objetos(_elegido).has(casilla):
			_pistas.apuntar_a_objeto(_elegido, casilla)


## Con el ratón sobre MOVER o DISPARAR se ve ya hasta dónde llega (el
## disparo, aunque ahora no pueda: así se ve qué le falta).
func _al_asomar(accion: String) -> void:
	_asomado = accion
	_pistas.quitar_zonas()
	if _elegido < 0:
		return
	if accion == "mover" and batalla.puede_mover(_elegido):
		_pistas.zona_movimiento(_elegido, batalla.alcance(_elegido))
	elif accion == "disparar":
		_pistas.zona_de_tiro(_elegido, true)


func _elegir_tanque(id: int) -> void:
	_limpiar()
	_asomado = ""
	_elegido = id
	var unidad := batalla.unidades[id]
	if not unidad.activa():
		_ayuda.text = "ESE TANQUE YA HA ACABADO ESTE TURNO"
		return
	_modo = "menu"
	_retratos.poner(batalla, id)
	_guia.paso("menu")
	tablero.marcar({unidad.casilla: Paleta.ORO_LUZ})
	tablero.enfocar(unidad.casilla)
	_menu.abrir(tablero.en_pantalla(unidad.casilla, 0.5), ConsultasMando.disponibles(batalla, id), unidad.tanque, batalla.puede_deshacer(id))
	_ayuda.text = "%s · ALT: PELIGRO · H: LEYENDA" % unidad.tanque.nombre().to_upper()
	Sonido.tocar("boton", -12.0, 1.3)


func _siguiente_tanque() -> void:
	var activas := batalla.activas()
	if activas.is_empty():
		return
	var i: int = 0
	for k in activas.size():
		if activas[k].id == _elegido:
			i = (k + 1) % activas.size()
	_elegir_tanque(activas[i].id)


func _atras() -> void:
	if _modo == "mover" or _modo == "disparar":
		_elegir_tanque(_elegido)
	else:
		_limpiar()
		_menu.cerrar()
		_modo = ""
		tablero.enfocar(Vector2i(-1, -1))
		_ayuda.text = "ELIGE UNO DE TUS TANQUES · ENTER: FIN DEL TURNO"


func _pedir(accion: Dictionary) -> void:
	_guia.paso("fin_fase" if accion["tipo"] == "fin_fase" else "accion")
	_limpiar()
	_menu.cerrar()
	_modo = ""
	_activo = false
	_ayuda.text = ""
	pedido.emit(accion)


func _limpiar() -> void:
	_ruta.quitar()
	_pistas.limpiar()
	_alcance = {}
