class_name ArcoSoldadura
extends Node3D
# Arco eléctrico turquesa entre el tanque que suelda y su compañero: un
# camino quebrado que cambia a saltos (12 veces por segundo), con núcleo
# blanco, y chispas y un brillo en los dos extremos. Solo es aspecto.

const TRAMOS: int = 7
const SALTOS_POR_SEGUNDO: float = 12.0
const ALTURA: float = 0.9
const CURVA_MAXIMA: float = 0.35  ## cuánto se separa el arco de la recta (m)

var _fuera: Array[MeshInstance3D] = []
var _nucleo: Array[MeshInstance3D] = []
var _extremos: Array[MeshInstance3D] = []
var _espera: float = 0.0
var _puntos: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	top_level = true
	_rng.randomize()
	var turquesa := _material(Paleta.SOLDADURA)
	var blanco := _material(Paleta.BLANCO)
	for i in TRAMOS:
		_fuera.append(_caja(Vector3(0.11, 0.11, 1.0), turquesa))
		_nucleo.append(_caja(Vector3(0.045, 0.045, 1.0), blanco))
	for i in 2:
		_extremos.append(_caja(Vector3.ONE * 0.22, blanco))
	visible = false


## Pinta el arco entre dos tanques (o lo esconde si no hay compañero).
func unir(desde: Tanque, hasta: Tanque, delta: float) -> void:
	visible = is_instance_valid(hasta)
	if not visible:
		return
	var a := desde.global_position + Vector3.UP * ALTURA
	var b := hasta.global_position + Vector3.UP * ALTURA
	if a.distance_to(b) < 0.2:
		visible = false
		return
	_espera -= delta
	if _espera > 0.0 and _puntos.size() == TRAMOS + 1:
		# entre saltos solo se mueven los extremos con los tanques
		_puntos[0] = a
		_puntos[TRAMOS] = b
	else:
		_espera = 1.0 / SALTOS_POR_SEGUNDO
		_puntos = _camino(a, b)
		_saltar_chispas(a, b)
	for i in TRAMOS:
		_estirar(_fuera[i], _puntos[i], _puntos[i + 1])
		_estirar(_nucleo[i], _puntos[i], _puntos[i + 1])
	_extremos[0].global_position = a
	_extremos[1].global_position = b


func _camino(a: Vector3, b: Vector3) -> Array[Vector3]:
	var puntos: Array[Vector3] = []
	var lado := (b - a).cross(Vector3.UP).normalized()
	for i in TRAMOS + 1:
		var t := float(i) / TRAMOS
		var curva := sin(t * PI) * CURVA_MAXIMA
		var desvio := lado * _rng.randf_range(-curva, curva) + Vector3.UP * _rng.randf_range(-curva, curva) * 0.6
		puntos.append(a.lerp(b, t) + desvio)
	return puntos


func _saltar_chispas(a: Vector3, b: Vector3) -> void:
	# los brillos de los extremos laten a saltos
	for extremo in _extremos:
		extremo.scale = Vector3.ONE * _rng.randf_range(0.5, 1.2)
	if _rng.randf() < 0.5:
		var colores: Array[Color] = [Paleta.SOLDADURA, Paleta.BLANCO]
		Efectos.cubitos(get_parent(), b, colores, 3, 2.0)
		if _rng.randf() < 0.5:
			Efectos.cubitos(get_parent(), a, colores, 2, 1.5)


func _estirar(caja: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	caja.global_position = (a + b) / 2.0
	caja.global_basis = Basis.looking_at(b - a).scaled(Vector3(1.0, 1.0, a.distance_to(b)))


func _caja(tamano: Vector3, material: Material) -> MeshInstance3D:
	var caja := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = tamano
	malla.material = material
	caja.mesh = malla
	caja.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(caja)
	return caja


static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material
