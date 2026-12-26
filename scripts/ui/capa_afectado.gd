class_name CapaAfectado
extends Control
# Lo que ves en tu pantalla cuando una aleación rival te hace efecto. Lo pinta
# el shader shaders/afectado.gdshader; aquí solo se le dan los valores:
# - Hielo: escarcha de cristales facetados que crece desde los bordes y se
#   derrite encogiéndose según se acaba el frenazo;
# - Voltio: arcos eléctricos por los bordes y alrededor de tu calor, con un
#   fallo de señal al recibirlo;
# - Espejo: cristal roto desde el lado del rival que te la devolvió; las
#   esquirlas se sueltan al final;
# - Excavadora: barro y grietas que entran por el lado del golpe.
# Y una buena: si un compañero te suelda, dos sopletes recorren el borde de
# tu pantalla dejando un cordón de soldadura que se enfría, con chispas y
# cruces "+" que brotan alrededor de cada soplete.
# Va siempre en la pantalla, nunca sobre el tanque. Solo es aviso visual.

const SHADER: Shader = preload("res://shaders/afectado.gdshader")
const FOTOGRAMAS_POR_SEGUNDO: float = 12.0  ## la animación va a saltos, como pixel art.
const HIELO_CRECE_POR_SEGUNDO: float = 5.0

var jugador: Tanque
## Panel de CALOR del HUD: los arcos de Voltio lo rodean.
var panel_calor: Control
var _voltio: float = 0.0
var _espejo: float = 0.0
var _embestida: float = 0.0
var _hielo: float = 0.0
var _cura: float = 0.0
var _cura_tiempo: float = 0.0  ## segundos que llevas recibiendo soldadura
var _lienzo: ColorRect
var _material: ShaderMaterial


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	var colores := {
		"c_contorno": Paleta.CONTORNO, "c_blanco": Paleta.BLANCO, "c_hielo": Paleta.HIELO,
		"c_azul_luz": Paleta.AZUL_LUZ, "c_azul_medio": Paleta.AZUL_MEDIO, "c_azul_sombra": Paleta.AZUL_SOMBRA,
		"c_voltio": Paleta.VOLTIO, "c_oro": Paleta.ORO_MEDIO, "c_oro_sombra": Paleta.ORO_SOMBRA,
		"c_espejo": Paleta.ESPEJO, "c_acero": Paleta.ACERO_LUZ,
		"c_oro_luz": Paleta.ORO_LUZ, "c_cura": Paleta.SOLDADURA, "c_brasa": Paleta.BRASA, "c_rojo_sombra": Paleta.ROJO_SOMBRA,
		"c_acero_medio": Paleta.ACERO_MEDIO, "c_acero_sombra": Paleta.ACERO_SOMBRA,
		"c_tierra_luz": Paleta.ARENA_SOMBRA, "c_tierra": Paleta.EXCAVADORA, "c_tierra_sombra": Paleta.MADERA_SOMBRA,
	}
	for nombre: String in colores:
		_material.set_shader_parameter(nombre, colores[nombre])
	_lienzo = ColorRect.new()
	_lienzo.material = _material
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.visible = false
	add_child(_lienzo)


## Un compañero te está reparando (Soldadura).
func curado() -> void:
	_cura = Constantes.AVISO_CURA_SEGUNDOS


func afectado(aleacion: String) -> void:
	match aleacion:
		"voltio":
			_voltio = Constantes.AVISO_VOLTIO_SEGUNDOS
		"espejo":
			_espejo = Constantes.AVISO_ESPEJO_SEGUNDOS
			_material.set_shader_parameter("espejo_centro", _punto_en_borde(_hacia_rival(), 26.0))
		"excavadora":
			_embestida = Constantes.AVISO_EMBESTIDA_SEGUNDOS
			_material.set_shader_parameter("embestida_dir", _hacia_rival())


func _process(delta: float) -> void:
	_voltio = maxf(0.0, _voltio - delta)
	_espejo = maxf(0.0, _espejo - delta)
	_embestida = maxf(0.0, _embestida - delta)
	_cura = maxf(0.0, _cura - delta)
	_cura_tiempo = _cura_tiempo + delta if _cura > 0.0 else 0.0
	var objetivo_hielo: float = 0.0
	if is_instance_valid(jugador) and jugador.esta_frenado():
		objetivo_hielo = sqrt(clampf(jugador.frenado_restante() / Constantes.HIELO_SEGUNDOS, 0.0, 1.0))
	# crece deprisa y se derrite al ritmo del frenazo
	_hielo = minf(_hielo + HIELO_CRECE_POR_SEGUNDO * delta, objetivo_hielo)
	var activo := _hielo > 0.0 or _voltio > 0.0 or _espejo > 0.0 or _embestida > 0.0 or _cura > 0.0
	_lienzo.visible = activo
	if not activo:
		return
	var paso: float = floorf(Time.get_ticks_msec() / 1000.0 * FOTOGRAMAS_POR_SEGUNDO)
	_material.set_shader_parameter("paso", fmod(paso, 997.0))
	_material.set_shader_parameter("hielo", _hielo)
	_material.set_shader_parameter("voltio", _voltio / Constantes.AVISO_VOLTIO_SEGUNDOS)
	_material.set_shader_parameter("espejo", _espejo / Constantes.AVISO_ESPEJO_SEGUNDOS)
	_material.set_shader_parameter("embestida", _embestida / Constantes.AVISO_EMBESTIDA_SEGUNDOS)
	_material.set_shader_parameter("cura", _cura / Constantes.AVISO_CURA_SEGUNDOS)
	_material.set_shader_parameter("cura_tiempo", _cura_tiempo)
	if panel_calor != null:
		var caja := panel_calor.get_global_rect()
		_material.set_shader_parameter("rect_calor", Vector4(caja.position.x, caja.position.y, caja.size.x, caja.size.y))


## Dirección en pantalla desde tu tanque hacia el rival más cercano (de
## ahí viene el golpe). Si no hay ninguno, hacia abajo.
func _hacia_rival() -> Vector2:
	var camara := get_viewport().get_camera_3d()
	if camara == null or not is_instance_valid(jugador):
		return Vector2.DOWN
	var mejor: Tanque = null
	for nodo in get_tree().get_nodes_in_group("tanques"):
		var otro := nodo as Tanque
		if otro == null or otro.equipo == jugador.equipo or not otro.is_inside_tree():
			continue
		if mejor == null or otro.global_position.distance_to(jugador.global_position) < mejor.global_position.distance_to(jugador.global_position):
			mejor = otro
	if mejor == null:
		return Vector2.DOWN
	var hacia := camara.unproject_position(mejor.global_position) - camara.unproject_position(jugador.global_position)
	return hacia.normalized() if hacia.length() > 0.5 else Vector2.DOWN


## Punto del borde de la pantalla en esa dirección desde el centro, metido
## "margen" píxeles hacia dentro.
func _punto_en_borde(direccion: Vector2, margen: float) -> Vector2:
	var mitad := size / 2.0 - Vector2(margen, margen)
	var escala: float = minf(
		mitad.x / absf(direccion.x) if absf(direccion.x) > 0.001 else INF,
		mitad.y / absf(direccion.y) if absf(direccion.y) > 0.001 else INF
	)
	return size / 2.0 + direccion * escala
