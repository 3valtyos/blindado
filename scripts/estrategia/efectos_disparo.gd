class_name EfectosDisparo
extends RefCounted
# Los gestos de un disparo en la maqueta de la batalla, sin estado: la
# torreta gira hacia el blanco, el tanque retrocede un poco y el proyectil
# vuela (en arco si es el Mortero). Los usa ReproductorBatalla.

const RETROCESO: float = 0.12  ## unidades que retrocede el tanque al disparar
const GIRO_TORRETA: float = 0.12  ## segundos que tarda en apuntar


## Gira la torreta de "tirador" hacia "hacia" (y espera a que acabe).
static func apuntar(tirador: Tanque, hacia: Vector3) -> void:
	var torreta := tirador.torreta
	var d := hacia - torreta.global_position
	if Vector2(d.x, d.z).length() < 0.01:
		return
	var desde_y: float = torreta.global_rotation.y
	var hasta_y: float = atan2(-d.x, -d.z)
	var giro := torreta.create_tween()
	giro.tween_method(func(t: float) -> void: torreta.global_rotation.y = lerp_angle(desde_y, hasta_y, t), 0.0, 1.0, GIRO_TORRETA)
	await giro.finished


## El tanque (en "sitio") se echa atrás un poco al disparar y vuelve.
static func retroceso(nodo: Node3D, sitio: Vector3, hacia: Vector3) -> void:
	if nodo == null:
		return
	var atras := sitio - hacia
	atras.y = 0.0
	atras = atras.normalized() * RETROCESO
	var golpe := nodo.create_tween()
	golpe.tween_property(nodo, "position", sitio + atras, 0.04)
	golpe.tween_property(nodo, "position", sitio, 0.14).set_ease(Tween.EASE_OUT)


## Un proyectil de "desde" a "hasta" (y espera a que llegue).
static func proyectil(tablero: TableroVista, desde: Vector3, hasta: Vector3, en_arco: bool) -> void:
	var bala := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = Vector3.ONE * 0.12
	bala.mesh = malla
	bala.material_override = PiezasTablero.color_plano(Paleta.ORO_LUZ)
	tablero.add_child(bala)
	bala.position = desde
	var segundos: float = 0.45 if en_arco else 0.06 + desde.distance_to(hasta) * 0.03
	var tween := bala.create_tween()
	tween.tween_method(
		func(t: float) -> void:
			bala.position = desde.lerp(hasta, t) + Vector3.UP * (sin(t * PI) * 2.2 if en_arco else 0.0),
		0.0, 1.0, segundos
	)
	tween.tween_callback(bala.queue_free)
	await tween.finished
