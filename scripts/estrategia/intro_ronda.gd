class_name IntroRonda
extends Node
# Intro de cada ronda del Modo Estrategia, antes del reparto: en negro
# aparecen la ronda y el mapa; se ve la maqueta del mapa; cae una caja de
# suministros en paracaídas en el centro, tiembla y salta la tapa (como en el
# reparto del modo normal). Las cartas las saca después PantallaMano desde
# punto_salida(). Un clic o una tecla la salta.

signal acabada

const ALTURA_INICIAL: float = 9.0
const ALTURA_SUELTA: float = 1.6
const ALTO_CAJA: float = 10.0 / 8.0
const MATERIAL_VOXEL: String = "res://shaders/voxel.tres"

var tablero: TableroVista
var ronda: int = 1
var nombre_mapa: String = ""
var _capa: Control
var _negro: ColorRect
var _titulo: Label
var _subtitulo: Label
var _pista: Label
var _tween: Tween
var _bulto: Node3D
var _terminada: bool = false


func _init(p_tablero: TableroVista, capa: Control, p_ronda: int, p_mapa: String) -> void:
	tablero = p_tablero
	_capa = capa
	ronda = p_ronda
	nombre_mapa = p_mapa


## Dónde (en pantalla) se abrió la caja: de ahí salen las cartas.
func punto_salida() -> Vector2:
	return tablero.camara.unproject_position(Vector3(0.0, ALTO_CAJA, 0.0))


func reproducir() -> void:
	_montar_textos()
	_montar_caja()
	_tween = create_tween()
	# 1. en negro: RONDA y el mapa
	_tween.tween_property(_titulo, "modulate:a", 1.0, 0.25)
	_tween.parallel().tween_property(_titulo, "scale", Vector2.ONE, 0.35).from(Vector2(1.6, 1.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(Sonido.tocar.bind("caja_golpe", -10.0, 0.7))
	_tween.tween_property(_subtitulo, "modulate:a", 1.0, 0.2)
	_tween.tween_interval(0.6)
	# 2. se aclara y la cámara se aleja sobre la maqueta
	_tween.tween_property(_negro, "modulate:a", 0.0, 0.5)
	_tween.parallel().tween_property(_titulo, "position:y", 14.0, 0.5).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_subtitulo, "position:y", 44.0, 0.5).set_trans(Tween.TRANS_SINE)
	# 3. baja la caja en paracaídas, meciéndose
	var paracaidas: Node3D = _bulto.get_meta("paracaidas")
	var bajada: float = 1.3
	_tween.parallel().tween_property(_bulto, "position:y", ALTURA_SUELTA, bajada).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_callback(_mecer.bind(bajada))
	# 4. suelta el paracaídas y cae de golpe
	_tween.tween_callback(func() -> void:
		paracaidas.reparent(tablero)
		var vuelo := paracaidas.create_tween().set_parallel()
		vuelo.tween_property(paracaidas, "position", paracaidas.position + Vector3(-3.0, 5.0, -3.0), 1.4).set_ease(Tween.EASE_IN)
		vuelo.tween_property(paracaidas, "scale", Vector3.ONE * 0.2, 1.4)
		vuelo.chain().tween_callback(paracaidas.queue_free))
	_tween.tween_property(_bulto, "position:y", 0.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_golpe_suelo)
	_tween.tween_property(_bulto, "scale", Vector3.ONE, 0.4).from(Vector3(1.2, 0.75, 1.2)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	# 5. tiembla y salta la tapa
	for golpe in 2:
		_tween.tween_callback(Sonido.tocar.bind("caja_crujido", -6.0 + golpe * 3.0))
		for paso in 4:
			var fuerza: float = (5.0 + golpe * 5.0) * (1.0 if paso % 2 == 0 else -1.0)
			_tween.tween_property(_bulto, "rotation_degrees:z", fuerza, 0.035)
		_tween.tween_property(_bulto, "rotation_degrees:z", 0.0, 0.035)
		_tween.tween_interval(0.12)
	_tween.tween_callback(_abrir_tapa)
	_tween.tween_interval(0.25)
	_tween.tween_property(_titulo, "modulate:a", 0.0, 0.3)
	_tween.parallel().tween_property(_subtitulo, "modulate:a", 0.0, 0.3)
	_tween.parallel().tween_property(_pista, "modulate:a", 0.0, 0.2)
	await _tween.finished
	_acabar()


## Salta la intro (clic o tecla): todo pasa de golpe a su estado final.
func saltar() -> void:
	if _terminada or _tween == null or not _tween.is_valid():
		return
	_tween.custom_step(60.0)


func _input(event: InputEvent) -> void:
	if _terminada:
		return
	var raton := event as InputEventMouseButton
	var tecla := event as InputEventKey
	if (raton != null and raton.pressed) or (tecla != null and tecla.pressed and not tecla.echo and tecla.physical_keycode != KEY_ESCAPE):
		saltar()
		get_viewport().set_input_as_handled()


func _acabar() -> void:
	if _terminada:
		return
	_terminada = true
	_negro.queue_free()
	_titulo.queue_free()
	_subtitulo.queue_free()
	_pista.queue_free()
	acabada.emit()


func _montar_textos() -> void:
	_negro = ColorRect.new()
	_negro.color = Paleta.CONTORNO
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(_negro)
	var ancho: float = _capa.get_viewport().get_visible_rect().size.x
	_titulo = Estilo.etiqueta_sombra("RONDA %d" % ronda, Estilo.LETRA_GIGANTE, Paleta.ORO_LUZ)
	_subtitulo = Estilo.etiqueta_sombra("MAPA: %s" % nombre_mapa, Estilo.LETRA, Paleta.ARENA_LUZ)
	_pista = Estilo.etiqueta("TOCA PARA SALTAR" if ControlesTactiles.activo() else "CLIC PARA SALTAR", Estilo.LETRA, Paleta.ACERO_MEDIO)
	for pareja: Array in [[_titulo, 96.0, 40.0], [_subtitulo, 140.0, 14.0], [_pista, 250.0, 14.0]]:
		var etiqueta: Label = pareja[0]
		etiqueta.position = Vector2(0, pareja[1])
		etiqueta.size = Vector2(ancho, pareja[2])
		etiqueta.pivot_offset = etiqueta.size / 2.0
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		etiqueta.modulate.a = 0.0 if etiqueta != _pista else 1.0
		_capa.add_child(etiqueta)


func _montar_caja() -> void:
	_bulto = Node3D.new()
	_bulto.position.y = ALTURA_INICIAL
	tablero.add_child(_bulto)
	var cuerpo := _malla("caja_cuerpo", _bulto)
	var tapa := _malla("caja_tapa", _bulto)
	# desde lo alto su sombra cae lejos, en medio del tablero: solo al tocar suelo
	for malla in [cuerpo, tapa]:
		malla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_bulto.set_meta("cuerpo", cuerpo)
	tapa.position.y = ALTO_CAJA
	_bulto.set_meta("tapa", tapa)
	var paracaidas := _malla("paracaidas", _bulto)
	paracaidas.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # su sombra tapaba medio tablero
	paracaidas.position.y = ALTO_CAJA + 0.125
	_bulto.set_meta("paracaidas", paracaidas)


func _malla(nombre: String, padre: Node3D) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = load("res://assets/modelos/%s.obj" % nombre)
	malla.material_override = load(MATERIAL_VOXEL)
	padre.add_child(malla)
	return malla


func _mecer(segundos: float) -> void:
	var vaiven := _bulto.create_tween()
	for i in 4:
		var lado: float = 8.0 if i % 2 == 0 else -8.0
		vaiven.tween_property(_bulto, "rotation_degrees:z", lado * (1.0 - i * 0.2), segundos / 4.0).set_trans(Tween.TRANS_SINE)
	vaiven.tween_property(_bulto, "rotation_degrees:z", 0.0, 0.1)


func _golpe_suelo() -> void:
	for clave: String in ["cuerpo", "tapa"]:
		(_bulto.get_meta(clave) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	Sonido.tocar("caja_golpe")
	var polvo: Array[Color] = [Paleta.ARENA_SOMBRA, Paleta.ARENA_MEDIO, Paleta.MADERA_LUZ]
	Efectos.cubitos(tablero, Vector3(0, 0.1, 0), polvo, 26, 2.6)
	_temblor(4.0)


func _abrir_tapa() -> void:
	Sonido.tocar("caja_abre")
	var brillo: Array[Color] = [Paleta.ORO_LUZ, Paleta.BLANCO, Paleta.ORO_MEDIO]
	Efectos.cubitos(tablero, Vector3(0, ALTO_CAJA, 0), brillo, 30, 5.0)
	_temblor(3.0)
	var tapa: Node3D = _bulto.get_meta("tapa")
	tapa.reparent(tablero)
	var vuelo := tapa.create_tween().set_parallel()
	vuelo.tween_property(tapa, "position:x", -2.6, 0.8)
	vuelo.tween_property(tapa, "position:z", 1.4, 0.8)
	vuelo.tween_property(tapa, "rotation:x", TAU * 2.0, 0.8)
	var altura := tapa.create_tween()
	altura.tween_property(tapa, "position:y", 3.4, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	altura.tween_property(tapa, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	altura.tween_callback(Sonido.tocar.bind("caja_golpe", -10.0))


## Sacude la cámara unos píxeles enteros de pantalla.
func _temblor(pixeles: float) -> void:
	var cam := tablero.camara
	var pixel: float = cam.size / get_viewport().get_visible_rect().size.y
	var sacudida := create_tween()
	for i in 5:
		var fuerza: float = roundf(pixeles * (1.0 - i / 5.0)) * pixel
		sacudida.tween_property(cam, "h_offset", fuerza * (1.0 if i % 2 == 0 else -1.0), 0.03)
		sacudida.parallel().tween_property(cam, "v_offset", -fuerza * (1.0 if i % 2 == 0 else -1.0), 0.03)
	sacudida.tween_property(cam, "h_offset", 0.0, 0.03)
	sacudida.parallel().tween_property(cam, "v_offset", 0.0, 0.03)
