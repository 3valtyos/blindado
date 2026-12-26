class_name VisorModelo
extends SubViewportContainer
# Ventanita 3D para la UI (cartas del reparto, tanques del despliegue). Tiene
# su propio mundo, cámara ortográfica a 35°/45° como la de la guerra y la
# misma luz, así los modelos se ven igual que en el combate.

@export var tamano_camara: float = 2.0
@export var altura_mirada: float = 0.4
@export var girar: bool = true
@export var velocidad_giro: float = 0.9

var pivote: Node3D
var camara: Camera3D
var _viewport: SubViewport


func _init() -> void:
	stretch = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Todo se monta al crearse (no en _ready) para poder poner modelos antes de
	# que el visor entre en el árbol.
	_viewport = SubViewport.new()
	_viewport.transparent_bg = true
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_DISABLED
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_viewport)

	var sol := DirectionalLight3D.new()
	sol.transform = Transform3D.IDENTITY.looking_at(-Vector3(0.5, 0.85, 0.12), Vector3.UP)
	_viewport.add_child(sol)

	pivote = Node3D.new()
	_viewport.add_child(pivote)

	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.near = 0.1
	camara.far = 50.0
	camara.current = true
	_viewport.add_child(camara)


func _ready() -> void:
	# Los @export ya tienen su valor: colocar la cámara.
	camara.size = tamano_camara
	var distancia: float = 10.0
	var inclinacion: float = deg_to_rad(Constantes.CAMARA_INCLINACION_GRADOS)
	var giro: float = deg_to_rad(45.0)
	var hacia := Vector3(sin(giro) * cos(inclinacion), sin(inclinacion), cos(giro) * cos(inclinacion))
	var mirar := Vector3(0, altura_mirada, 0)
	camara.transform = Transform3D.IDENTITY.looking_at(-hacia, Vector3.UP)
	camara.position = mirar + hacia * distancia


func _process(delta: float) -> void:
	if girar and pivote != null:
		pivote.rotation.y += velocidad_giro * delta


func vaciar() -> void:
	if pivote == null:
		return
	for hijo in pivote.get_children():
		hijo.queue_free()


## Pone un modelo .obj con el material común de voxels, centrado en el pivote.
func poner_malla(ruta: String) -> MeshInstance3D:
	vaciar()
	var malla := MeshInstance3D.new()
	malla.mesh = load(ruta)
	malla.material_override = load("res://shaders/voxel.tres")
	var caja: AABB = malla.mesh.get_aabb()
	malla.position = -Vector3(caja.get_center().x, 0.0, caja.get_center().z)
	pivote.add_child(malla)
	return malla


func poner_nodo(nodo: Node3D) -> void:
	vaciar()
	pivote.add_child(nodo)
