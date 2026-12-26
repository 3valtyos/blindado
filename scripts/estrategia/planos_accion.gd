class_name PlanosAccion
extends Node
# Los «planos de cine» que se ven dentro de los conos del mando (MenuConos):
# un pequeño plató 3D por acción, con su propio mundo, el tanque real que
# tienes elegido, cámara en perspectiva (la única excepción a la cámara
# ortográfica del juego, ver docs/arte.md), fondo y luz de recorte del color
# de la acción. Se pinta a baja resolución para que case con el pixel art.
#   - MOVER: travelling lateral bajo, el tanque avanza y levanta polvo.
#   - DESHACER: el mismo plano, marcha atrás y en dorado.
#   - DISPARAR: contrapicado de 3/4 desde delante; retroceso y fogonazo.
#   - TERMINAR: plano cenital que sube despacio; el tanque descansa.
# Quieto, cada plano muestra su fotograma más claro; con el ratón encima,
# se anima y la cámara se acerca. Solo se pintan con el menú abierto.

const TAM := Vector2i(96, 80)
const ACCIONES: Array[String] = ["mover", "deshacer", "disparar", "terminar"]
const CICLO: Dictionary = {"mover": 1.6, "deshacer": 1.6, "disparar": 1.3, "terminar": 2.4}  ## segundos por vuelta

var _platos: Dictionary = {}  ## acción -> {vista, tanque, camara, ...}
var _tipo: String = ""
var _animado: String = ""
var _tiempo: float = 0.0


func _ready() -> void:
	for accion in ACCIONES:
		_platos[accion] = _montar(accion)


## Pone en todos los platós el tanque de ese tipo (si no estaba ya).
func preparar(tanque: TanqueEstrategia) -> void:
	if tanque.tipo != _tipo:
		_tipo = tanque.tipo
		for accion in ACCIONES:
			_poner_tanque(accion, tanque)
	_animado = ""
	for accion in ACCIONES:
		_posar(accion, -1.0)


func textura(accion: String) -> Texture2D:
	return (_platos[accion]["vista"] as SubViewport).get_texture()


## Anima el plano de esa acción ("" para parar todos).
func animar(accion: String) -> void:
	if _animado != "" and _animado != accion:
		_posar(_animado, -1.0)
	_animado = accion
	_tiempo = 0.0


## Deja de pintar (con el menú cerrado no gastan nada).
func dormir() -> void:
	_animado = ""
	for accion in ACCIONES:
		(_platos[accion]["vista"] as SubViewport).render_target_update_mode = SubViewport.UPDATE_DISABLED


func _process(delta: float) -> void:
	if _animado == "":
		return
	_tiempo += delta
	_posar(_animado, fmod(_tiempo, CICLO[_animado]) / CICLO[_animado], minf(1.0, _tiempo / 0.35))


# --- montaje ---------------------------------------------------------------

func _montar(accion: String) -> Dictionary:
	var tonos: Array = MenuConos.COLORES[accion]
	var vista := SubViewport.new()
	vista.size = TAM
	vista.own_world_3d = true
	vista.msaa_3d = Viewport.MSAA_DISABLED
	vista.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vista)
	var entorno := Environment.new()
	entorno.background_mode = Environment.BG_COLOR
	entorno.background_color = (tonos[0] as Color).darkened(0.35)
	entorno.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	entorno.ambient_light_color = Color(0.6, 0.6, 0.68)
	var mundo := WorldEnvironment.new()
	mundo.environment = entorno
	vista.add_child(mundo)
	var sol := DirectionalLight3D.new()
	sol.shadow_enabled = true
	sol.light_energy = 0.8
	sol.transform = Transform3D.IDENTITY.looking_at(Vector3(-0.5, -0.85, -0.3), Vector3.UP)
	vista.add_child(sol)
	# luz de recorte por detrás, del color de la acción: separa el tanque del fondo
	var recorte := DirectionalLight3D.new()
	recorte.light_color = tonos[2]
	recorte.light_energy = 1.0
	recorte.transform = Transform3D.IDENTITY.looking_at(Vector3(0.2, -0.3, 1.0), Vector3.UP)
	vista.add_child(recorte)
	var suelo := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(30, 30)
	suelo.mesh = plano
	suelo.material_override = PiezasTablero.color_plano((tonos[0] as Color).darkened(0.1))
	vista.add_child(suelo)
	var camara := Camera3D.new()
	camara.current = true
	vista.add_child(camara)
	var plato := {"vista": vista, "camara": camara, "tanque": null, "extras": []}
	match accion:
		"mover", "deshacer":
			for k in 5:
				var polvo := MeshInstance3D.new()
				var caja := BoxMesh.new()
				caja.size = Vector3.ONE * (0.36 - k * 0.05)
				polvo.mesh = caja
				polvo.material_override = PiezasTablero.color_plano(Paleta.ARENA_LUZ if accion == "mover" else Paleta.ORO_LUZ)
				vista.add_child(polvo)
				plato["extras"].append(polvo)
		"disparar":
			# luz de relleno desde la cámara: el tanque viene de frente
			var relleno := DirectionalLight3D.new()
			relleno.light_energy = 0.7
			relleno.transform = Transform3D.IDENTITY.looking_at(Vector3(-1.0, -0.5, 0.3), Vector3.UP)
			vista.add_child(relleno)
			var fogonazo := OmniLight3D.new()
			fogonazo.light_color = Paleta.ORO_LUZ
			fogonazo.omni_range = 3.0
			vista.add_child(fogonazo)
			var bola := MeshInstance3D.new()
			var cubo := BoxMesh.new()
			cubo.size = Vector3.ONE * 0.4
			bola.mesh = cubo
			var brillo := StandardMaterial3D.new()
			brillo.albedo_color = Paleta.ORO_LUZ
			brillo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			bola.material_override = brillo
			vista.add_child(bola)
			plato["extras"].append_array([fogonazo, bola])
	return plato


func _poner_tanque(accion: String, tanque: TanqueEstrategia) -> void:
	var plato: Dictionary = _platos[accion]
	var viejo: Node3D = plato["tanque"]
	if viejo != null:
		viejo.queue_free()
	var nuevo := TarjetaTanque.modelo(tanque, 0)
	(plato["vista"] as SubViewport).add_child(nuevo)
	plato["tanque"] = nuevo


# --- planos ------------------------------------------------------------------

## Coloca el plano de "accion" en el instante t (0..1 de su ciclo; -1 = el
## fotograma quieto). "cerca" (0..1) acerca la cámara al empezar a animarse.
func _posar(accion: String, t: float, cerca: float = 0.0) -> void:
	var plato: Dictionary = _platos[accion]
	var tanque: Tanque = plato["tanque"]
	if tanque == null or not tanque.is_inside_tree():
		return
	var vista: SubViewport = plato["vista"]
	var camara: Camera3D = plato["camara"]
	var extras: Array = plato["extras"]
	var quieto: bool = t < 0.0
	var acercar: float = ease(cerca, 0.4)
	match accion:
		"mover", "deshacer":
			var sentido: float = 1.0 if accion == "mover" else -1.0
			var x: float = 0.0 if quieto else lerpf(-0.9, 0.9, t) * sentido
			tanque.rotation.y = deg_to_rad(-90)
			tanque.position = Vector3(-x, 0.03 * sin(t * TAU * 6.0) if not quieto else 0.0, 0)
			camara.fov = lerpf(38.0, 31.0, acercar)
			camara.position = Vector3(3.0 - x * 0.6, 0.9, 5.4)
			camara.look_at(Vector3(-x * 0.8 - 0.2, 0.6, 0), Vector3.UP)
			camara.rotate_object_local(Vector3.FORWARD, deg_to_rad(-6))
			for k in extras.size():
				var polvo: MeshInstance3D = extras[k]
				var fase: float = fmod((t if not quieto else 0.3) + k * 0.2, 1.0)
				polvo.position = tanque.position + Vector3((1.9 + fase * 1.6) * sentido, 0.15 + fase * 0.5, 0.4 - k * 0.15)
				polvo.scale = Vector3.ONE * (1.0 - fase)
		"disparar":
			tanque.rotation.y = deg_to_rad(-35)
			# quieto, en pleno disparo: así se reconoce mejor
			var golpe: float = 0.8 if quieto else clampf(1.0 - absf(t - 0.25) * 5.0, 0.0, 1.0)
			if not tanque.has_meta("canon_z"):
				tanque.set_meta("canon_z", tanque.malla_canon.position.z)
			tanque.malla_canon.position.z = float(tanque.get_meta("canon_z")) + golpe * 0.3
			var luz: OmniLight3D = extras[0]
			var bola: MeshInstance3D = extras[1]
			var punta: Vector3 = tanque.canon_punta.global_position + tanque.direccion_canon() * 0.35
			luz.global_position = punta
			bola.global_position = punta
			luz.light_energy = 4.0 * golpe
			bola.visible = golpe > 0.35
			bola.scale = Vector3.ONE * (0.5 + golpe * 0.7)
			bola.rotation = Vector3(0.6, 0.7 + t, 0.2)
			var temblor := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.06 * golpe if not quieto else Vector3.ZERO
			camara.fov = lerpf(40.0, 34.0, acercar)
			camara.position = Vector3(5.2, 0.55, -2.6) + temblor
			camara.look_at(Vector3(-0.1, 0.7, -1.2), Vector3.UP)
		"terminar":
			tanque.rotation.y = deg_to_rad(200)
			var subir: float = 0.0 if quieto else ease(t, 0.5)
			camara.fov = lerpf(30.0, 26.0, acercar)
			camara.position = Vector3(4.2, 6.0 + subir * 1.2, 4.2)
			camara.look_at(Vector3(0, 0.3, 0), Vector3.UP)
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS if not quieto else SubViewport.UPDATE_ONCE
