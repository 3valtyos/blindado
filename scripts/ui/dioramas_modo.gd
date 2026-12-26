class_name DioramasModo
extends RefCounted
# Las maquetas 3D de la pantalla de elegir modo. Solo aspecto.
# - normal(): dos tanques en una losa de arena que se disparan;
# - estrategia(): el tablero de 8 × 8 con sus zonas y tanques colocados, y
#   uno que cae en su casilla de vez en cuando (como al colocarlo).

const ESCENA_TANQUE: PackedScene = preload("res://scenes/guerra/tanque.tscn")
const SUELO: String = "res://scenes/guerra/suelo_material.tres"
const VOXEL: String = "res://shaders/voxel.tres"
const CADA_DISPARO: float = 1.6
const CASILLA: float = 0.5
const ESCALA_FICHA: float = 0.3


static func normal() -> Node3D:
	var raiz := Node3D.new()
	var losa := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(6, 0.3, 6)
	losa.mesh = caja
	losa.position.y = -0.15
	losa.material_override = load(SUELO)
	raiz.add_child(losa)
	for datos: Array in [["cobertura_sacos", Vector3(0.0, 0, 0.2), 45.0], ["cobertura_bidon", Vector3(2.2, 0, 1.8), 0.0], ["cobertura_valla", Vector3(-2.3, 0, -1.6), 90.0]]:
		raiz.add_child(_deco(datos[0], datos[1], datos[2]))
	var azul := _tanque(0, "oliva", [8, 8, 5, 1])
	var rojo := _tanque(1, "arena", [7, 6, 4, 4])
	azul.position = Vector3(-1.7, 0, 1.7)
	rojo.position = Vector3(1.7, 0, -1.7)
	raiz.add_child(azul)
	raiz.add_child(rojo)
	azul.rotation.y = atan2(-(rojo.position.x - azul.position.x), -(rojo.position.z - azul.position.z))
	rojo.rotation.y = azul.rotation.y + PI
	var reloj := Timer.new()
	reloj.wait_time = CADA_DISPARO
	reloj.autostart = true
	var turno := [0]
	reloj.timeout.connect(
		func() -> void:
			var tirador: Tanque = azul if turno[0] % 2 == 0 else rojo
			var blanco: Tanque = rojo if tirador == azul else azul
			turno[0] += 1
			_disparo(raiz, tirador, blanco)
	)
	raiz.add_child(reloj)
	return raiz


static func estrategia() -> Node3D:
	var raiz := Node3D.new()
	var lado: int = Constantes.ESTRATEGIA_TABLERO
	var mitad: float = lado * CASILLA / 2.0
	# mesa de mando bajo el tablero
	var mesa := MeshInstance3D.new()
	var tablero := BoxMesh.new()
	tablero.size = Vector3(lado * CASILLA + 0.4, 0.25, lado * CASILLA + 0.4)
	mesa.mesh = tablero
	mesa.position.y = -0.18
	mesa.material_override = _color(Paleta.MADERA_SOMBRA)
	raiz.add_child(mesa)
	var colores := {0: [Paleta.AZUL_SOMBRA, Paleta.AZUL_MEDIO], 1: [Paleta.ROJO_SOMBRA, Paleta.ROJO_MEDIO], -1: [Paleta.SUELO_OSCURO, Paleta.SUELO_CLARO]}
	for y in lado:
		for x in lado:
			var zona: int = 0 if TableroEstrategia.es_zona_propia(Vector2i(x, y), 0) else (1 if TableroEstrategia.es_zona_propia(Vector2i(x, y), 1) else -1)
			var casilla := MeshInstance3D.new()
			var losa := BoxMesh.new()
			losa.size = Vector3(CASILLA - 0.04, 0.08, CASILLA - 0.04)
			casilla.mesh = losa
			casilla.material_override = _color(colores[zona][(x + y) % 2])
			casilla.position = _en_casilla(Vector2i(x, y), mitad) + Vector3.DOWN * 0.04
			raiz.add_child(casilla)
	for roca: Vector2i in [Vector2i(2, 3), Vector2i(5, 4)]:
		var deco := _deco("cobertura_bidon", _en_casilla(roca, mitad), 0.0)
		deco.scale = Vector3.ONE * 0.45
		raiz.add_child(deco)
	var fichas: Array[Node3D] = []
	for datos: Array in [[0, Vector2i(2, 2), [8, 8, 8, 8]], [0, Vector2i(4, 2), [7, 7, 6, 6]], [0, Vector2i(3, 0), [5, 5, 3, 3]],
			[1, Vector2i(3, 5), [8, 8, 7, 7]], [1, Vector2i(5, 5), [1, 1, 1, 1]], [1, Vector2i(4, 7), [5, 5, 4, 4]]]:
		var ficha := Node3D.new()
		ficha.scale = Vector3.ONE * ESCALA_FICHA
		var tanque := _tanque(datos[0], "oliva" if datos[0] == 0 else "arena", datos[2])
		ficha.add_child(tanque)
		ficha.position = _en_casilla(datos[1], mitad)
		ficha.rotation.y = 0.0 if datos[0] == 0 else PI
		raiz.add_child(ficha)
		fichas.append(ficha)
	# una ficha cae en su casilla con rebote, como al colocarla
	var caida := raiz.create_tween().set_loops()
	var ficha_viva := fichas[1]
	var abajo: float = ficha_viva.position.y
	caida.tween_interval(1.2)
	caida.tween_property(ficha_viva, "position:y", abajo + 1.4, 0.0)
	caida.tween_property(ficha_viva, "position:y", abajo, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	caida.tween_interval(1.4)
	return raiz


static func _en_casilla(casilla: Vector2i, mitad: float) -> Vector3:
	# la fila 0 (lado azul) queda cerca de la cámara
	return Vector3((casilla.x + 0.5) * CASILLA - mitad, 0.0, mitad - (casilla.y + 0.5) * CASILLA)


static func _disparo(raiz: Node3D, tirador: Tanque, blanco: Tanque) -> void:
	if not tirador.is_inside_tree():
		return
	var desde := tirador.canon_punta.global_position
	var hasta := blanco.global_position + Vector3.UP * 0.6
	var direccion := (hasta - desde).normalized()
	Efectos.fogonazo(raiz, desde, direccion)
	Sonido.tocar("disparo", -18.0)
	var bala := MeshInstance3D.new()
	var malla := BoxMesh.new()
	malla.size = Vector3(0.14, 0.14, 0.3)
	bala.mesh = malla
	bala.material_override = _color(Paleta.ORO_LUZ)
	raiz.add_child(bala)
	bala.global_position = desde
	bala.look_at(hasta, Vector3.UP)
	var vuelo := bala.create_tween()
	vuelo.tween_property(bala, "global_position", hasta, 0.28)
	vuelo.tween_callback(
		func() -> void:
			Efectos.chispa(raiz, hasta)
			AspectoTanque.destello(blanco, false)
			bala.queue_free()
	)


static func _tanque(equipo: int, pintura: String, niveles: Array) -> Tanque:
	var tanque: Tanque = ESCENA_TANQUE.instantiate()
	tanque.piloto = Tanque.Piloto.NINGUNO
	var piezas: Array[Pieza] = []
	for nivel: int in niveles:
		piezas.append(Pieza.new(nivel, Constantes.NIVELES_PESOS[nivel - 1]))
	tanque.configurar("", equipo, pintura, CalculoTanque.calcular(piezas))
	tanque.ready.connect(func() -> void: tanque.activo = false)
	return tanque


static func _deco(nombre: String, posicion: Vector3, giro: float) -> MeshInstance3D:
	var deco := MeshInstance3D.new()
	deco.mesh = load("res://assets/modelos/%s.obj" % nombre)
	deco.material_override = load(VOXEL)
	deco.position = posicion
	deco.rotation_degrees.y = giro
	return deco


static func _color(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
