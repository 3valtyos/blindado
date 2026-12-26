class_name RastroOrugas
extends Node3D
# Lo que deja un tanque al moverse: polvo detrás de las orugas y huellas en el
# suelo (las pinta la Arena, que guarda un número fijo de huellas).

const PASO_HUELLA: float = 0.4  ## cada cuántas unidades recorridas se deja huella.
const SEPARACION_ORUGAS: float = 0.5  ## media distancia entre las dos orugas.
const VELOCIDAD_CON_POLVO: float = 1.5

var _polvo: CPUParticles3D
var _ultima_huella: Vector3
var _tanque: CharacterBody3D


func _ready() -> void:
	_tanque = get_parent() as CharacterBody3D
	_ultima_huella = global_position
	_polvo = CPUParticles3D.new()
	_polvo.amount = 18
	_polvo.lifetime = 0.6
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.12
	cubo.material = load(Efectos.MATERIAL_CUBITOS_RUTA)
	_polvo.mesh = cubo
	_polvo.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_polvo.emission_box_extents = Vector3(0.55, 0.05, 0.1)
	_polvo.direction = Vector3.UP
	_polvo.spread = 35.0
	_polvo.initial_velocity_min = 0.4
	_polvo.initial_velocity_max = 1.0
	_polvo.gravity = Vector3(0, -1.5, 0)
	_polvo.scale_amount_min = 0.6
	_polvo.scale_amount_max = 1.4
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	_polvo.scale_amount_curve = curva
	var colores: Array[Color] = [Paleta.ARENA_SOMBRA, Paleta.SUELO_CLARO, Paleta.ACERO_SOMBRA]
	_polvo.color_initial_ramp = Efectos.rampa_de(colores)
	_polvo.emitting = false
	add_child(_polvo)


## modelo: el nodo que gira con el casco (para saber dónde está "detrás").
func actualizar(modelo: Node3D) -> void:
	var rapidez: float = Vector2(_tanque.velocity.x, _tanque.velocity.z).length()
	_polvo.emitting = rapidez > VELOCIDAD_CON_POLVO
	var atras: Vector3 = modelo.global_transform.basis.z
	_polvo.global_position = _tanque.global_position + atras * 0.75 + Vector3.UP * 0.1
	if _tanque.global_position.distance_to(_ultima_huella) < PASO_HUELLA:
		return
	_ultima_huella = _tanque.global_position
	var arena := get_tree().get_first_node_in_group("arena")
	if arena == null:
		return
	var lado: Vector3 = modelo.global_transform.basis.x
	var giro: float = modelo.global_rotation.y
	arena.huella(_tanque.global_position + lado * SEPARACION_ORUGAS, giro)
	arena.huella(_tanque.global_position - lado * SEPARACION_ORUGAS, giro)
