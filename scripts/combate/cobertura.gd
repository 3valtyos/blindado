class_name Cobertura
extends StaticBody3D
# Un obstáculo de la arena: muro, roca, sacos, caja, valla, erizo o búnker.
# Si es "rompible" se deshace en cubitos al recibir suficientes disparos
# (docs/reglamento.md: "muros y rocas para cubrirse (algunos se rompen a
# disparos)"). Si "tapa_la_vista", se trama (semitransparente a cuadros)
# cuando tapa un tanque (docs/arte.md: "Los muros que tapen un tanque se
# vuelven semitransparentes").

signal rota(cobertura: Cobertura)

@export var rompible: bool = false
@export var colores_al_romper: Array[Color] = [Paleta.ARENA_MEDIO, Paleta.ARENA_LUZ, Paleta.ARENA_SOMBRA]

var vida: int = Constantes.COBERTURA_SACOS_VIDA
var tapa_la_vista: bool = false
## Rectángulo que ocupa en el suelo (x, z del mundo), para la navegación.
var huella_suelo: Rect2

var _materiales: Array[ShaderMaterial] = []
var _tapando: bool = false


## Crea un obstáculo con su modelo voxel y una forma de choque.
## forma: la forma de choque; se coloca a media altura (alto / 2).
static func crear(ruta_modelo: String, forma: Shape3D, alto: float, capa: int) -> Cobertura:
	var cobertura := Cobertura.new()
	cobertura.collision_layer = capa
	cobertura.collision_mask = 0
	var malla := MeshInstance3D.new()
	malla.name = "Malla"
	malla.mesh = load(ruta_modelo)
	cobertura.add_child(malla)
	var colision := CollisionShape3D.new()
	colision.shape = forma
	colision.position.y = alto / 2.0
	cobertura.add_child(colision)
	return cobertura


func _ready() -> void:
	for hijo in get_children():
		var malla := hijo as MeshInstance3D
		if malla == null:
			continue
		# material propio (y su contorno) para el destello y el tramado
		var material := (load("res://shaders/voxel.tres") as ShaderMaterial).duplicate() as ShaderMaterial
		material.next_pass = material.next_pass.duplicate()
		malla.material_override = material
		_materiales.append(material)


func poner_tapando(valor: bool) -> void:
	if valor == _tapando:
		return
	_tapando = valor
	for material in _materiales:
		material.set_shader_parameter("tramado", valor)
		(material.next_pass as ShaderMaterial).set_shader_parameter("tramado", valor)


func recibir_impacto(dano: int, _tirador: Node, _direccion: Vector3 = Vector3.ZERO) -> void:
	if not rompible or vida <= 0:
		return
	vida -= dano
	for material in _materiales:
		var tween := create_tween()
		tween.tween_method(
			func(v: float) -> void: material.set_shader_parameter("destello", v), 0.8, 0.0, 0.12
		)
	if vida <= 0:
		Efectos.cubitos(get_parent(), global_position + Vector3.UP * 0.3, colores_al_romper, 34, 3.5)
		Efectos.restos(get_parent(), global_position, colores_al_romper, 6)
		Sonido.tocar_en("rotura", global_position)
		rota.emit(self)
		queue_free()
