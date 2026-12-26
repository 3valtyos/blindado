class_name Bala
extends Area3D
# Proyectil en línea recta. El daño sale del Peso del tanque que dispara
# (docs/reglamento.md, tabla de Peso). No hay fuego amigo: una bala que choca
# con un compañero se pierde sin hacer daño. Las vallas y los erizos (capa
# BAJOS) no paran las balas.

var dano: int = 0
var equipo: int = -1
## Veces que rebota en muros antes de perderse (aleación Rebote).
var rebotes: int = 0
var _tirador: Node = null
var _vida_restante: float = Constantes.ALCANCE_BALA_SEGUNDOS


func configurar(tirador: Node, p_equipo: int, p_dano: int) -> void:
	_tirador = tirador
	equipo = p_equipo
	dano = p_dano


func _ready() -> void:
	collision_layer = 0
	collision_mask = Capas.MUROS | Capas.TANQUES
	body_entered.connect(_al_chocar)


func _physics_process(delta: float) -> void:
	global_position += -global_transform.basis.z * Constantes.VELOCIDAD_BALA * delta
	_vida_restante -= delta
	if _vida_restante <= 0.0:
		# se acaba el alcance: cae y deja un poco de polvo
		Efectos.chispa(get_parent(), global_position)
		queue_free()


func _al_chocar(cuerpo: Node) -> void:
	if is_queued_for_deletion():
		return
	if not is_instance_valid(_tirador):
		_tirador = null  # el tanque que disparó ya ha explotado
	elif cuerpo == _tirador:
		return
	# Sin "is Tanque": tanque.gd precarga esta escena y no queremos un ciclo.
	var equipo_cuerpo: Variant = cuerpo.get("equipo")
	var es_companero: bool = equipo_cuerpo != null and int(equipo_cuerpo) == equipo
	if not es_companero and cuerpo.has_method("recibir_impacto"):
		cuerpo.recibir_impacto(dano, _tirador, -global_transform.basis.z)
	if equipo_cuerpo == null and rebotes > 0:
		_rebotar(cuerpo)
		return
	if equipo_cuerpo == null:
		var colores: Variant = cuerpo.get("colores_al_romper")
		var lista: Array[Color] = [Paleta.ACERO_LUZ, Paleta.ACERO_MEDIO]
		if colores is Array:
			lista.assign(colores)
		Efectos.impacto_muro(get_parent(), global_position, lista)
		Sonido.tocar_en("impacto", global_position, -9.0, 0.7)
	else:
		Efectos.chispa(get_parent(), global_position)
	queue_free()


## Pinta la bala del color de una aleación.
func tenir(color: Color) -> void:
	var visual := $Visual as MeshInstance3D
	var material := visual.get_surface_override_material(0).duplicate() as StandardMaterial3D
	material.albedo_color = color
	visual.set_surface_override_material(0, material)


## Rebota en el muro como la luz en un espejo (busca la cara con un rayo).
func _rebotar(cuerpo: Node) -> void:
	rebotes -= 1
	var adelante := -global_transform.basis.z
	var consulta := PhysicsRayQueryParameters3D.create(
		global_position - adelante * 0.8, global_position + adelante * 0.8, Capas.MUROS
	)
	var golpe := get_world_3d().direct_space_state.intersect_ray(consulta)
	var normal: Vector3 = -adelante
	if not golpe.is_empty():
		normal = golpe["normal"]
		global_position = golpe["position"] + normal * 0.2
	normal.y = 0.0
	var nueva := adelante.bounce(normal.normalized()) if normal.length() > 0.01 else -adelante
	nueva.y = 0.0
	global_basis = Basis.looking_at(nueva.normalized())
	_vida_restante = maxf(_vida_restante, Constantes.ALCANCE_BALA_SEGUNDOS * 0.5)
	if cuerpo.has_method("recibir_impacto"):
		cuerpo.recibir_impacto(dano, _tirador, adelante)
	Efectos.chispa(get_parent(), global_position)
	Sonido.tocar_en("impacto", global_position, -12.0, 1.4)


## Por dónde iría una bala recta (sin dispersión): los puntos donde choca con
## muros o coberturas (rebotando si tiene rebotes) y, si no choca, el final
## del alcance. Para la mirilla del jugador. "choques" dice cuántos de los
## puntos son choques de verdad.
static func trayectoria(
	mundo: World3D, desde: Vector3, direccion: Vector3, rebotes_bala: int
) -> Dictionary:
	var puntos: Array[Vector3] = []
	var choques: int = 0
	var restante: float = Constantes.VELOCIDAD_BALA * Constantes.ALCANCE_BALA_SEGUNDOS
	direccion.y = 0.0
	direccion = direccion.normalized()
	var origen := desde
	for i in rebotes_bala + 1:
		var consulta := PhysicsRayQueryParameters3D.create(origen, origen + direccion * restante, Capas.MUROS)
		var golpe := mundo.direct_space_state.intersect_ray(consulta)
		if golpe.is_empty():
			puntos.append(origen + direccion * restante)
			break
		var punto: Vector3 = golpe["position"]
		puntos.append(punto)
		choques += 1
		restante -= origen.distance_to(punto)
		var normal: Vector3 = golpe["normal"]
		normal.y = 0.0
		if restante <= 0.0 or normal.length() < 0.01:
			break
		direccion = direccion.bounce(normal.normalized())
		origen = punto + normal.normalized() * 0.2
	return {"puntos": puntos, "choques": choques}


## Estela de humo (Pólvora): se queda en el sitio por donde pasa la bala.
func echar_humo() -> void:
	var humo := Efectos.crear_humo()
	humo.local_coords = false
	humo.amount = 24
	humo.lifetime = 0.5
	humo.initial_velocity_min = 0.2
	humo.initial_velocity_max = 0.5
	add_child(humo)
	humo.emitting = true
