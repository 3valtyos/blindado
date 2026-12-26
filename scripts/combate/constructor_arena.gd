class_name ConstructorArena
extends RefCounted
# Monta la parte visible y física de la arena a partir de su mapa de letras
# (leyenda en Mapas): suelo, bordes, obstáculos, hierba y salidas. Cada
# obstáculo se le apunta a la Arena (registrar_obstaculo) para que lo tenga en
# cuenta en la navegación y en el minimapa.

const MARGEN_SUELO: float = 3.0  ## suelo de más alrededor del borde.
## Lo que para balas choca al menos hasta esta altura, aunque el modelo sea más
## bajo (sacos, rocas pequeñas): las balas vuelan a la altura del cañón y, sin
## esto, pasarían por encima y esa cobertura no serviría.
const ALTURA_CHOQUE_MINIMA: float = 1.4

var arena: Arena
var salidas: Dictionary = {}  ## "1".."4" -> Vector3
var _rng := RandomNumberGenerator.new()


func _init(p_arena: Arena) -> void:
	arena = p_arena
	_rng.seed = 2024


func construir() -> void:
	_crear_suelo()
	_crear_bordes()
	var mapa := arena.mapa
	for fila in mapa.size():
		for columna in mapa[fila].length():
			_crear_casilla(mapa[fila][columna], columna, fila)


func _crear_suelo() -> void:
	var suelo := StaticBody3D.new()
	suelo.collision_layer = Capas.SUELO
	suelo.collision_mask = 0
	var total: float = arena.lado + MARGEN_SUELO * 2.0
	var losa := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(total, 0.3, total)
	losa.mesh = caja
	losa.position.y = -0.15
	losa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	losa.material_override = load("res://scenes/guerra/suelo_material.tres")
	suelo.add_child(losa)
	var colision := CollisionShape3D.new()
	var forma := BoxShape3D.new()
	forma.size = caja.size
	colision.shape = forma
	colision.position.y = -0.15
	suelo.add_child(colision)
	arena.add_child(suelo)


func _crear_bordes() -> void:
	# paredes invisibles que paran tanques y balas, y una fila de muros que
	# marca el borde de la zona de juego
	var lado: float = arena.lado
	var bordes := StaticBody3D.new()
	bordes.collision_layer = Capas.MUROS
	bordes.collision_mask = 0
	var mitad: float = lado / 2.0
	for i in 4:
		var colision := CollisionShape3D.new()
		var forma := BoxShape3D.new()
		forma.size = Vector3(lado + 2.0, 3.0, 1.0)
		colision.shape = forma
		var signo: float = -1.0 if i % 2 == 0 else 1.0
		if i < 2:
			colision.position = Vector3(0.0, 1.5, signo * (mitad + 0.5))
		else:
			colision.position = Vector3(signo * (mitad + 0.5), 1.5, 0.0)
			colision.rotation_degrees.y = 90.0
		bordes.add_child(colision)
	arena.add_child(bordes)
	var muro: Mesh = load("res://assets/modelos/cobertura_muro.obj")
	var material: Material = load("res://shaders/voxel.tres")
	var tramos: int = int(lado / 2.0)
	for i in tramos:
		var u: float = -mitad + 1.0 + i * 2.0
		for posicion: Vector3 in [
			Vector3(u, 0, -mitad - 0.25), Vector3(u, 0, mitad + 0.25),
			Vector3(-mitad - 0.25, 0, u), Vector3(mitad + 0.25, 0, u),
		]:
			var tramo := MeshInstance3D.new()
			tramo.mesh = muro
			tramo.material_override = material
			tramo.position = posicion
			if absf(posicion.x) > mitad:
				tramo.rotation_degrees.y = 90.0
			arena.add_child(tramo)


func _crear_casilla(letra: String, columna: int, fila: int) -> void:
	var centro := arena.centro_casilla(columna, fila)
	match letra:
		"M", "W":
			var muro := _obstaculo("cobertura_muro", _caja(2.0, 1.0, 0.5), 1.0, Capas.MUROS, centro, letra == "W")
			muro.tapa_la_vista = true
		"s", "S":
			var sacos := _obstaculo("cobertura_sacos", _caja(2.0, 0.75, 0.75), 0.75, Capas.MUROS, centro, letra == "S")
			_hacer_rompible(sacos, Constantes.COBERTURA_SACOS_VIDA, [Paleta.ARENA_MEDIO, Paleta.ARENA_LUZ, Paleta.ARENA_SOMBRA])
		"v", "V":
			_obstaculo("cobertura_valla", _caja(2.0, 0.75, 0.375), 0.75, Capas.BAJOS, centro, letra == "V")
		"R":
			var roca := _obstaculo("roca_grande", _cilindro(0.95, 1.6), 1.6, Capas.MUROS, centro, false)
			roca.rotation_degrees.y = _rng.randi_range(0, 3) * 90.0
			roca.tapa_la_vista = true
		"r":
			for desvio: Vector3 in [Vector3(-0.45, 0, -0.35), Vector3(0.5, 0, 0.4)]:
				var piedra := _obstaculo("roca_pequena", _cilindro(0.55, 0.75), 0.75, Capas.MUROS, centro + desvio, false)
				piedra.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
		"c":
			for desvio: Vector3 in [Vector3(-0.5, 0, -0.45), Vector3(0.5, 0, 0.45)]:
				var caja := _obstaculo("caja_madera", _caja(1.0, 1.0, 1.0), 1.0, Capas.MUROS, centro + desvio, false)
				caja.rotation_degrees.y = _rng.randf_range(-12.0, 12.0)
				caja.tapa_la_vista = true
				_hacer_rompible(caja, Constantes.COBERTURA_CAJAS_VIDA, [Paleta.MADERA_LUZ, Paleta.MADERA_SOMBRA, Paleta.ARENA_MEDIO])
		"b":
			for desvio: Vector3 in [Vector3(-0.4, 0, 0.1), Vector3(0.45, 0, -0.3), Vector3(0.2, 0, 0.6)]:
				_obstaculo("cobertura_bidon", _cilindro(0.36, 1.0), 1.0, Capas.MUROS, centro + desvio, false)
		"e":
			_obstaculo("erizo", _caja(1.1, 1.0, 1.1), 1.0, Capas.BAJOS, centro, false)
		"B":
			# un búnker por bloque de 2×2: se crea desde su casilla de arriba a la izquierda
			var mapa := arena.mapa
			var arriba: bool = fila > 0 and mapa[fila - 1][columna] == "B"
			var izquierda: bool = columna > 0 and mapa[fila][columna - 1] == "B"
			if not arriba and not izquierda:
				var mitad_celda: float = Constantes.ARENA_CELDA / 2.0
				var bunker := _obstaculo(
					"bunker", _caja(4.0, 1.75, 4.0), 1.75, Capas.MUROS, centro + Vector3(mitad_celda, 0, mitad_celda), false
				)
				bunker.tapa_la_vista = true
		",":
			for _i in _rng.randi_range(2, 4):
				var mata := MeshInstance3D.new()
				mata.mesh = load("res://assets/modelos/hierba.obj")
				mata.material_override = load("res://shaders/voxel.tres")
				mata.position = centro + Vector3(_rng.randf_range(-0.8, 0.8), 0, _rng.randf_range(-0.8, 0.8))
				mata.rotation_degrees.y = _rng.randf_range(0.0, 360.0)
				arena.add_child(mata)
		"1", "2", "3", "4":
			salidas[letra] = centro


func _caja(x: float, y: float, z: float) -> BoxShape3D:
	var forma := BoxShape3D.new()
	forma.size = Vector3(x, y, z)
	return forma


func _cilindro(radio: float, alto: float) -> CylinderShape3D:
	var forma := CylinderShape3D.new()
	forma.radius = radio
	forma.height = alto
	return forma


func _obstaculo(modelo: String, forma: Shape3D, alto: float, capa: int, posicion: Vector3, girado: bool) -> Cobertura:
	if capa == Capas.MUROS and alto < ALTURA_CHOQUE_MINIMA:
		alto = ALTURA_CHOQUE_MINIMA
		if forma is BoxShape3D:
			(forma as BoxShape3D).size.y = alto
		else:
			(forma as CylinderShape3D).height = alto
	var cobertura := Cobertura.crear("res://assets/modelos/%s.obj" % modelo, forma, alto, capa)
	cobertura.position = posicion
	if girado:
		cobertura.rotation_degrees.y = 90.0
	arena.add_child(cobertura)
	# huella en el suelo para la navegación y el minimapa
	var medio: Vector2
	if forma is BoxShape3D:
		var tamano: Vector3 = (forma as BoxShape3D).size
		medio = Vector2(tamano.z, tamano.x) / 2.0 if girado else Vector2(tamano.x, tamano.z) / 2.0
	else:
		var radio: float = (forma as CylinderShape3D).radius
		medio = Vector2(radio, radio)
	cobertura.huella_suelo = Rect2(Vector2(posicion.x, posicion.z) - medio, medio * 2.0)
	arena.registrar_obstaculo(cobertura, capa)
	return cobertura


func _hacer_rompible(cobertura: Cobertura, vida: int, colores: Array[Color]) -> void:
	cobertura.rompible = true
	cobertura.vida = vida
	cobertura.colores_al_romper = colores
