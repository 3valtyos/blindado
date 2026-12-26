class_name EfectosAleacionTanque
extends Node3D
# Lo que se VE de las aleaciones de un tanque (no cambia ninguna regla):
# - aura de cubitos del color de cada aleación que lleva;
# - Turbina: siluetas tramadas del tanque que se quedan atrás al moverse,
#   y rayas de velocidad;
# - Plomo: nubes de polvo pesado de las orugas;
# - Radar: un barrido verde que gira en el suelo cada pocos segundos;
# - Espejo: destellos plateados mientras el reflejo está listo;
# - Soldadura: un arco eléctrico hasta el compañero que repara.
# Lo que te hacen las aleaciones rivales no se ve aquí, en el tanque, sino
# en los bordes de tu pantalla (CapaAfectado).

const TRAMADO: Shader = preload("res://shaders/tramado.gdshader")
const BARRIDO: Shader = preload("res://shaders/barrido_radar.gdshader")

var tanque: Tanque
var _esperas: Dictionary = {}  ## efecto -> segundos hasta el siguiente
var _arco: ArcoSoldadura
var _barrido: MeshInstance3D
var _material_linea: StandardMaterial3D
var _rng := RandomNumberGenerator.new()


func _init(p_tanque: Tanque) -> void:
	tanque = p_tanque
	name = "EfectosAleacion"


func _ready() -> void:
	_rng.randomize()
	_crear_aura()
	_material_linea = StandardMaterial3D.new()
	_material_linea.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material_linea.albedo_color = Paleta.BLANCO
	if _nivel("soldadura") > 0:
		_arco = ArcoSoldadura.new()
		add_child(_arco)
	if _nivel("radar") > 0:
		_barrido = _crear_barrido()


func _nivel(nombre: String) -> int:
	return tanque.cualidades.aleacion(nombre)


## true cada "cada" segundos para ese efecto.
func _toca(efecto: String, cada: float, delta: float) -> bool:
	var queda: float = _esperas.get(efecto, 0.0) - delta
	if queda <= 0.0:
		_esperas[efecto] = cada
		return true
	_esperas[efecto] = queda
	return false


func _process(delta: float) -> void:
	var aleaciones := tanque.aleaciones()
	if _arco != null:
		_arco.unir(tanque, aleaciones.soldando if aleaciones != null else null, delta)
	if _barrido != null and _barrido.visible:
		_barrido.global_position = Vector3(tanque.global_position.x, 0.06, tanque.global_position.z)
	if not tanque.activo:
		return
	var plana := Vector3(tanque.velocity.x, 0.0, tanque.velocity.z)
	var moviendose: bool = plana.length() > 1.0
	if moviendose and _nivel("turbina") > 0:
		if _toca("turbina", Constantes.VISUAL_TURBINA_LINEAS, delta):
			_linea_velocidad(plana.normalized())
		if _toca("fantasma", Constantes.VISUAL_TURBINA_FANTASMA, delta):
			_fantasma()
	if moviendose and _nivel("plomo") > 0 and _toca("plomo", Constantes.VISUAL_PLOMO_POLVO, delta):
		_polvo_plomo(plana.normalized())
	if _barrido != null and _toca("radar", Constantes.VISUAL_RADAR_ONDA, delta):
		_lanzar_barrido()
	if aleaciones != null and aleaciones.espejo_listo() and _toca("espejo", Constantes.VISUAL_ESPEJO_BRILLO, delta):
		Efectos.cubitos(tanque.get_parent(), tanque.global_position + Vector3.UP * 0.9, [Paleta.ESPEJO, Paleta.BLANCO] as Array[Color], 6, 1.2)


# --- Turbina -----------------------------------------------------------------

## Copia tramada del tanque que se queda donde estaba y se desvanece.
func _fantasma() -> void:
	var material := _material_tramado(ColorAleacion.de("turbina"), Paleta.BLANCO, 0.6)
	var copia := Node3D.new()
	tanque.get_parent().add_child(copia)
	for malla: MeshInstance3D in [tanque.malla_orugas, tanque.malla_casco, tanque.malla_torreta, tanque.malla_canon]:
		var pieza := MeshInstance3D.new()
		pieza.mesh = malla.mesh
		pieza.material_override = material
		pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		copia.add_child(pieza)
		pieza.global_transform = malla.global_transform
	var tween := copia.create_tween()
	tween.tween_method(
		func(v: float) -> void: material.set_shader_parameter("fuerza", v),
		0.6, 0.0, Constantes.VISUAL_TURBINA_FANTASMA_VIDA
	)
	tween.tween_callback(copia.queue_free)


## Raya blanca que sale de detrás del tanque y se encoge enseguida.
func _linea_velocidad(hacia: Vector3) -> void:
	var linea := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = Vector3(0.05, 0.05, 1.0)
	malla.material = _material_linea
	linea.mesh = malla
	linea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tanque.get_parent().add_child(linea)
	var lado := Vector3(-hacia.z, 0.0, hacia.x)
	linea.global_position = (
		tanque.global_position
		- hacia * 1.1
		+ lado * _rng.randf_range(-0.7, 0.7)
		+ Vector3.UP * _rng.randf_range(0.2, 0.9)
	)
	linea.global_basis = Basis.looking_at(hacia)
	var tween := linea.create_tween()
	tween.tween_property(linea, "global_position", linea.global_position - hacia * 0.8, 0.22)
	tween.parallel().tween_property(linea, "scale", Vector3(1.0, 1.0, 0.0), 0.22)
	tween.tween_callback(linea.queue_free)


# --- Plomo -------------------------------------------------------------------

## Nubes de polvo gris que se hinchan junto a las orugas, se quedan bajas y
## se deshacen tramadas; y unos grumos que saltan poco (pesan).
func _polvo_plomo(hacia: Vector3) -> void:
	var lado := Vector3(-hacia.z, 0.0, hacia.x) * 0.65
	for signo: float in [-1.0, 1.0]:
		var punto := tanque.global_position - hacia * 0.7 + lado * signo
		_nube(punto, hacia)
	var colores: Array[Color] = [Paleta.PLOMO, Paleta.ACERO_SOMBRA]
	Efectos.cubitos(tanque.get_parent(), tanque.global_position - hacia * 0.7 + Vector3.UP * 0.1, colores, 3, 0.7)


func _nube(punto: Vector3, hacia: Vector3) -> void:
	var material := _material_tramado(Paleta.ACERO_MEDIO, Paleta.ACERO_LUZ, 0.85)
	var nube := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = Vector3.ONE * 0.4
	nube.mesh = malla
	nube.material_override = material
	nube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tanque.get_parent().add_child(nube)
	nube.global_position = punto + Vector3.UP * 0.15
	nube.rotation.y = _rng.randf_range(0.0, TAU)
	nube.scale = Vector3.ONE * 0.4
	var vida: float = 0.7
	var tween := nube.create_tween().set_parallel()
	tween.tween_property(nube, "scale", Vector3(1.6, 0.9, 1.6), vida).set_ease(Tween.EASE_OUT)
	tween.tween_property(nube, "global_position", nube.global_position - hacia * 0.4 + Vector3.UP * 0.12, vida)
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter("fuerza", v), 0.85, 0.0, vida)
	tween.chain().tween_callback(nube.queue_free)


# --- Radar -------------------------------------------------------------------

func _crear_barrido() -> MeshInstance3D:
	var disco := MeshInstance3D.new()
	var malla := PlaneMesh.new()
	malla.size = Vector2.ONE * Constantes.VISUAL_RADAR_RADIO * 2.0
	var material := ShaderMaterial.new()
	material.shader = BARRIDO
	material.set_shader_parameter("color", Paleta.RADAR)
	material.set_shader_parameter("color_luz", Paleta.BLANCO)
	malla.material = material
	disco.mesh = malla
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	disco.top_level = true
	disco.visible = false
	add_child(disco)
	return disco


## Una vuelta del barrido; se apaga tramado en el último cuarto.
func _lanzar_barrido() -> void:
	var material := (_barrido.mesh as PlaneMesh).material as ShaderMaterial
	_barrido.visible = true
	_barrido.global_position = Vector3(tanque.global_position.x, 0.06, tanque.global_position.z)
	var vuelta: float = Constantes.VISUAL_RADAR_BARRIDO
	var tween := _barrido.create_tween()
	tween.tween_method(
		func(v: float) -> void:
			material.set_shader_parameter("angulo", v * TAU)
			material.set_shader_parameter("fuerza", clampf((1.0 - v) * 4.0, 0.0, 1.0)),
		0.0, 1.0, vuelta
	)
	tween.tween_callback(func() -> void: _barrido.visible = false)


# --- comunes -----------------------------------------------------------------

func _material_tramado(color: Color, borde: Color, fuerza: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TRAMADO
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("color_borde", borde)
	material.set_shader_parameter("fuerza", fuerza)
	return material


## Unos cubitos del color de cada aleación suben del tanque: se ve de lejos
## qué lleva cada uno.
func _crear_aura() -> void:
	for nombre: String in tanque.cualidades.aleaciones:
		var aura := CPUParticles3D.new()
		var malla := BoxMesh.new()
		malla.size = Vector3.ONE * 0.09
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = ColorAleacion.de(nombre)
		malla.material = material
		aura.mesh = malla
		aura.amount = 3 + 2 * _nivel(nombre)
		aura.lifetime = 1.0
		aura.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		aura.emission_box_extents = Vector3(0.6, 0.1, 0.6)
		aura.direction = Vector3.UP
		aura.spread = 10.0
		aura.gravity = Vector3.ZERO
		aura.initial_velocity_min = 0.6
		aura.initial_velocity_max = 1.0
		aura.scale_amount_min = 0.6
		aura.scale_amount_max = 1.0
		aura.position = Vector3.UP * 0.4
		add_child(aura)
