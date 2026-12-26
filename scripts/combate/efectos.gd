class_name Efectos
extends RefCounted
# Efectos visuales del combate, creados por código y con colores de la paleta
# (docs/arte.md: "Al morir, el tanque se deshace en cubitos con los colores de
# su paleta"; "Si un tanque está sobrecalentado echa humo gris").

const MATERIAL_VOXEL: ShaderMaterial = preload("res://shaders/voxel.tres")

const MATERIAL_CUBITOS_RUTA: String = "res://shaders/cubitos.tres"


## Ráfaga de cubitos que salen volando y caen. colores: Array[Color] de la paleta.
static func cubitos(padre: Node, posicion: Vector3, colores: Array[Color], cantidad: int = 40, fuerza: float = 4.0) -> void:
	var particulas := CPUParticles3D.new()
	particulas.emitting = false
	particulas.one_shot = true
	particulas.explosiveness = 0.95
	particulas.amount = cantidad
	particulas.lifetime = 1.4
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.11
	cubo.material = load(MATERIAL_CUBITOS_RUTA)
	particulas.mesh = cubo
	particulas.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particulas.emission_sphere_radius = 0.45
	particulas.direction = Vector3.UP
	particulas.spread = 70.0
	particulas.initial_velocity_min = fuerza * 0.5
	particulas.initial_velocity_max = fuerza
	particulas.gravity = Vector3(0, -14, 0)
	particulas.angular_velocity_min = -360.0
	particulas.angular_velocity_max = 360.0
	particulas.scale_amount_min = 0.7
	particulas.scale_amount_max = 1.5
	# CPUParticles no choca con el suelo: los cubitos se encogen antes de
	# atravesarlo (los restos que se quedan en el suelo los pone restos()).
	particulas.lifetime = 0.9
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 1.0))
	curva.add_point(Vector2(0.6, 0.9))
	curva.add_point(Vector2(1.0, 0.0))
	particulas.scale_amount_curve = curva
	particulas.color_initial_ramp = rampa_de(colores)
	padre.add_child(particulas)
	particulas.global_position = posicion
	particulas.emitting = true
	_liberar_al_acabar(particulas, particulas.lifetime + 0.2)


## Chispa pequeña donde choca una bala.
static func chispa(padre: Node, posicion: Vector3) -> void:
	var colores: Array[Color] = [Paleta.ORO_LUZ, Paleta.BLANCO, Paleta.BRASA]
	cubitos(padre, posicion, colores, 6, 2.0)


## Explosión de un tanque: destello, onda en el suelo, cubitos de su pintura,
## su equipo, acero y brasa, y restos que se quedan.
static func explosion_tanque(padre: Node, posicion: Vector3, colores: Array[Color]) -> void:
	var todos: Array[Color] = colores.duplicate()
	todos.append_array([Paleta.ACERO_SOMBRA, Paleta.BRASA, Paleta.ORO_MEDIO, Paleta.CONTORNO])
	cubitos(padre, posicion + Vector3.UP * 0.4, todos, 90, 7.0)
	var fuego: Array[Color] = [Paleta.ORO_LUZ, Paleta.BRASA, Paleta.BLANCO]
	cubitos(padre, posicion + Vector3.UP * 0.6, fuego, 40, 4.0)
	onda(padre, posicion, 3.2, Paleta.ORO_LUZ)
	destello_luz(padre, posicion + Vector3.UP * 1.0, 9.0, 0.35)
	marca_quemada(padre, posicion)
	restos(padre, posicion, todos, 18)


## Fogonazo en la boca del cañón: un cubo brillante que se apaga al momento y
## un poco de humo hacia delante.
static func fogonazo(padre: Node, posicion: Vector3, direccion: Vector3) -> void:
	var llama := MeshInstance3D.new()
	var cubo := BoxMesh.new()
	cubo.size = Vector3(0.34, 0.34, 0.5)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Paleta.ORO_LUZ
	cubo.material = material
	llama.mesh = cubo
	llama.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(llama)
	llama.global_position = posicion + direccion * 0.2
	llama.look_at(llama.global_position + direccion, Vector3.UP)
	var tween := llama.create_tween()
	tween.tween_property(llama, "scale", Vector3.ONE * 0.2, 0.07)
	tween.tween_callback(llama.queue_free)
	var humo_disparo: Array[Color] = [Paleta.ACERO_LUZ, Paleta.BLANCO, Paleta.ACERO_MEDIO]
	cubitos(padre, posicion + direccion * 0.3, humo_disparo, 5, 1.2)


## Onda que se abre en el suelo (explosiones y golpes fuertes).
static func onda(padre: Node, posicion: Vector3, radio: float, color: Color) -> void:
	var aro := MeshInstance3D.new()
	var malla := TorusMesh.new()
	malla.inner_radius = 0.85
	malla.outer_radius = 1.0
	malla.rings = 24
	malla.ring_segments = 4
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	malla.material = material
	aro.mesh = malla
	aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(aro)
	aro.global_position = Vector3(posicion.x, 0.05, posicion.z)
	aro.scale = Vector3(0.2, 0.05, 0.2)
	var tween := aro.create_tween()
	tween.tween_property(aro, "scale", Vector3(radio, 0.05, radio), 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_callback(aro.queue_free)


## Luz que se enciende y se apaga de golpe (explosiones).
static func destello_luz(padre: Node, posicion: Vector3, alcance: float, segundos: float) -> void:
	var luz := OmniLight3D.new()
	luz.light_color = Paleta.ORO_LUZ
	luz.omni_range = alcance
	luz.light_energy = 4.0
	padre.add_child(luz)
	luz.global_position = posicion
	var tween := luz.create_tween()
	tween.tween_property(luz, "light_energy", 0.0, segundos)
	tween.tween_callback(luz.queue_free)


## Polvo y astillas donde una bala choca con un muro.
static func impacto_muro(padre: Node, posicion: Vector3, colores: Array[Color]) -> void:
	var todos: Array[Color] = colores.duplicate()
	todos.append(Paleta.ORO_LUZ)
	cubitos(padre, posicion, todos, 8, 2.4)


## Cubitos que se quedan quietos en el suelo alrededor de un punto.
static func restos(padre: Node, posicion: Vector3, colores: Array[Color], cantidad: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in cantidad:
		var cubo := MeshInstance3D.new()
		var malla := BoxMesh.new()
		var lado: float = rng.randf_range(0.08, 0.16)
		malla.size = Vector3.ONE * lado
		var material := StandardMaterial3D.new()
		material.albedo_color = colores[rng.randi_range(0, colores.size() - 1)]
		material.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		material.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		malla.material = material
		cubo.mesh = malla
		padre.add_child(cubo)
		var angulo: float = rng.randf_range(0.0, TAU)
		var distancia: float = rng.randf_range(0.3, 1.4)
		cubo.global_position = posicion + Vector3(cos(angulo), 0.0, sin(angulo)) * distancia
		cubo.global_position.y = lado / 2.0
		cubo.rotation.y = rng.randf_range(0.0, TAU)


## El casco y las orugas quemados de un tanque se quedan humeando donde
## explotó, toda la ronda.
static func chatarra(padre: Node, transformacion: Transform3D, mallas: Array[MeshInstance3D]) -> void:
	var restos_tanque := Node3D.new()
	restos_tanque.name = "Chatarra"
	restos_tanque.add_to_group("chatarra")
	padre.add_child(restos_tanque)
	restos_tanque.global_transform = transformacion
	for malla in mallas:
		var copia := MeshInstance3D.new()
		copia.mesh = malla.mesh
		var material: ShaderMaterial = MATERIAL_VOXEL.duplicate()
		material.set_shader_parameter("color_destello", Paleta.PLOMO)
		material.set_shader_parameter("destello", 0.8)
		copia.material_override = material
		restos_tanque.add_child(copia)
		copia.transform = malla.transform
	restos_tanque.rotate_object_local(Vector3.FORWARD, 0.12)
	var humo := crear_humo(true)
	humo.position = Vector3.UP * 0.6
	restos_tanque.add_child(humo)
	humo.emitting = true  # ya dentro del árbol: fuera da error


## Mancha negra que queda en el suelo donde explota un tanque.
static func marca_quemada(padre: Node, posicion: Vector3) -> void:
	var marca := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 0.75
	disco.bottom_radius = 0.75
	disco.height = 0.01
	disco.radial_segments = 12
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Paleta.CONTORNO
	disco.material = material
	marca.mesh = disco
	marca.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(marca)
	marca.global_position = Vector3(posicion.x, 0.012, posicion.z)


## Emisor de humo gris para el sobrecalentamiento (se enciende y apaga fuera).
## Con negro = true, humo oscuro y más fino: el tanque está muy tocado.
static func crear_humo(negro: bool = false) -> CPUParticles3D:
	var humo := CPUParticles3D.new()
	humo.emitting = false
	humo.amount = 32
	humo.lifetime = 1.6
	var cubo := BoxMesh.new()
	cubo.size = Vector3.ONE * 0.24
	cubo.material = load(MATERIAL_CUBITOS_RUTA)
	humo.mesh = cubo
	humo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	humo.emission_sphere_radius = 0.25
	humo.direction = Vector3.UP
	humo.spread = 20.0
	humo.initial_velocity_min = 1.0
	humo.initial_velocity_max = 1.8
	humo.gravity = Vector3(0, 0.8, 0)
	humo.scale_amount_min = 1.0
	humo.scale_amount_max = 2.2
	var curva := Curve.new()
	curva.add_point(Vector2(0.0, 0.6))
	curva.add_point(Vector2(0.4, 1.0))
	curva.add_point(Vector2(1.0, 0.0))
	humo.scale_amount_curve = curva
	var colores: Array[Color] = [Paleta.ACERO_LUZ, Paleta.ACERO_MEDIO, Paleta.BLANCO]
	if negro:
		colores = [Paleta.CONTORNO, Paleta.ACERO_SOMBRA, Paleta.SUELO_CLARO]
		humo.amount = 14
		humo.scale_amount_max = 1.5
	humo.color_initial_ramp = rampa_de(colores)
	return humo


static func rampa_de(colores: Array[Color]) -> Gradient:
	# Gradiente "a saltos": cada partícula coge uno de los colores, sin mezclas.
	var rampa := Gradient.new()
	rampa.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	var offsets := PackedFloat32Array()
	var lista := PackedColorArray()
	for i in colores.size():
		offsets.append(float(i) / colores.size())
		lista.append(colores[i])
	rampa.offsets = offsets
	rampa.colors = lista
	return rampa


static func _liberar_al_acabar(nodo: Node, segundos: float) -> void:
	var temporizador := nodo.get_tree().create_timer(segundos, false)
	temporizador.timeout.connect(nodo.queue_free)
