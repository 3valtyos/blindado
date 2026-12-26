class_name Arena
extends Node3D
# La arena de la guerra, construida a partir de un mapa de letras (Mapas) por
# ConstructorArena. Además de los obstáculos guarda:
# - una rejilla de navegación (AStarGrid2D, casillas de 1 unidad) para los bots;
# - las huellas de las orugas (un número fijo, las viejas se reutilizan);
# - una imagen pequeña del mapa para el minimapa del HUD.
# docs/reglamento.md: "Arena ... con muros y rocas para cubrirse (algunos se
# rompen a disparos)". docs/arte.md: los muros que tapan un tanque se traman.

signal obstaculo_roto(rect_suelo: Rect2)

const MAX_HUELLAS: int = 900
const RESOLUCION_NAV: float = 1.0  ## lado de cada casilla de navegación.
const ALTURA_VISTA: float = 0.6  ## altura de los rayos de visión.

var mapa: Array[String] = Mapas.PRINCIPAL
var lado: float  ## lado de la zona de juego, en unidades.
var navegacion := AStarGrid2D.new()
var imagen_minimapa: Image

var _celdas_nav: int
var _bloqueos: PackedInt32Array  ## cuántos obstáculos tapan cada casilla de navegación.
var _salidas: Dictionary = {}  ## "1".."4" -> Vector3
var _huellas: MultiMesh
var _huella_siguiente: int = 0
var _tapados: Array[Cobertura] = []


func _ready() -> void:
	add_to_group("arena")
	lado = mapa.size() * Constantes.ARENA_CELDA
	_celdas_nav = int(lado / RESOLUCION_NAV)
	_bloqueos.resize(_celdas_nav * _celdas_nav)
	navegacion.region = Rect2i(0, 0, _celdas_nav, _celdas_nav)
	navegacion.cell_size = Vector2(RESOLUCION_NAV, RESOLUCION_NAV)
	navegacion.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	navegacion.update()
	imagen_minimapa = Image.create(_celdas_nav, _celdas_nav, false, Image.FORMAT_RGBA8)
	imagen_minimapa.fill(Paleta.SUELO_OSCURO)
	_bloquear_borde()
	_crear_huellas()
	var constructor := ConstructorArena.new(self)
	constructor.construir()
	_salidas = constructor.salidas


# --- consultas ---------------------------------------------------------------

## Salidas de las tripulaciones en orden: azul 1, azul 2, roja 1, roja 2.
func salidas() -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for clave in ["1", "2", "3", "4"]:
		lista.append(_salidas.get(clave, Vector3.ZERO))
	return lista


func centro_casilla(columna: int, fila: int) -> Vector3:
	var mitad: float = lado / 2.0
	return Vector3(
		(columna + 0.5) * Constantes.ARENA_CELDA - mitad, 0.0, (fila + 0.5) * Constantes.ARENA_CELDA - mitad
	)


func _a_celda_nav(punto: Vector3) -> Vector2i:
	var mitad: float = lado / 2.0
	return Vector2i(
		clampi(floori((punto.x + mitad) / RESOLUCION_NAV), 0, _celdas_nav - 1),
		clampi(floori((punto.z + mitad) / RESOLUCION_NAV), 0, _celdas_nav - 1)
	)


func _a_mundo(celda: Vector2i) -> Vector3:
	var mitad: float = lado / 2.0
	return Vector3((celda.x + 0.5) * RESOLUCION_NAV - mitad, 0.0, (celda.y + 0.5) * RESOLUCION_NAV - mitad)


func es_libre(punto: Vector3) -> bool:
	return not navegacion.is_point_solid(_a_celda_nav(punto))


## La casilla libre más cercana a un punto (en espiral), en el mundo.
func punto_libre_cercano(punto: Vector3) -> Vector3:
	var celda := _a_celda_nav(punto)
	if not navegacion.is_point_solid(celda):
		return _a_mundo(celda)
	for radio in range(1, 8):
		for dx in range(-radio, radio + 1):
			for dy in range(-radio, radio + 1):
				if absi(dx) != radio and absi(dy) != radio:
					continue
				var otra := celda + Vector2i(dx, dy)
				if navegacion.is_in_boundsv(otra) and not navegacion.is_point_solid(otra):
					return _a_mundo(otra)
	return punto


## Camino por casillas libres (puntos del mundo, sin el de salida).
func camino(desde: Vector3, hasta: Vector3) -> PackedVector3Array:
	var inicio := _a_celda_nav(punto_libre_cercano(desde))
	var fin := _a_celda_nav(punto_libre_cercano(hasta))
	var puntos := PackedVector3Array()
	for celda in navegacion.get_id_path(inicio, fin, true):
		puntos.append(_a_mundo(celda))
	if puntos.size() > 0:
		puntos.remove_at(0)
	return puntos


## ¿Hay línea de tiro entre dos puntos? (solo cuentan los obstáculos que paran
## balas). Con ancho > 0 también comprueba dos rayos a los lados: así una bala
## que sale un poco torcida no se come la esquina de un muro.
func hay_vision(desde: Vector3, hasta: Vector3, ancho: float = 0.0) -> bool:
	var espacio := get_world_3d().direct_space_state
	var a := Vector3(desde.x, ALTURA_VISTA, desde.z)
	var b := Vector3(hasta.x, ALTURA_VISTA, hasta.z)
	var costado := (b - a).cross(Vector3.UP).normalized() * ancho
	var desvios: Array[Vector3] = [Vector3.ZERO]
	if ancho > 0.0:
		desvios.append_array([costado, -costado])
	for desvio in desvios:
		var consulta := PhysicsRayQueryParameters3D.create(a + desvio, b + desvio, Capas.MUROS)
		if not espacio.intersect_ray(consulta).is_empty():
			return false
	return true


# --- huellas y tramado ---------------------------------------------------------

func huella(punto: Vector3, giro: float) -> void:
	var base := Basis(Vector3.UP, giro)
	_huellas.set_instance_transform(_huella_siguiente, Transform3D(base, Vector3(punto.x, 0.008, punto.z)))
	_huella_siguiente = (_huella_siguiente + 1) % MAX_HUELLAS
	_huellas.visible_instance_count = maxi(_huellas.visible_instance_count, _huella_siguiente)


## Traman los obstáculos altos que se interponen entre la cámara y un tanque.
func actualizar_tapados(tanques: Array, camara: Camera3D) -> void:
	var hacia_camara: Vector3 = camara.global_transform.basis.z
	var espacio := get_world_3d().direct_space_state
	var nuevos: Array[Cobertura] = []
	for tanque: Node3D in tanques:
		if not is_instance_valid(tanque):
			continue
		var excluir: Array[RID] = []
		for punto_alto: float in [0.4, 1.0]:
			var desde: Vector3 = tanque.global_position + Vector3.UP * punto_alto
			for _intento in 3:
				var consulta := PhysicsRayQueryParameters3D.create(desde, desde + hacia_camara * 9.0, Capas.MUROS)
				consulta.exclude = excluir
				var choque := espacio.intersect_ray(consulta)
				if choque.is_empty():
					break
				excluir.append(choque["rid"])
				var cobertura := choque["collider"] as Cobertura
				if cobertura != null and cobertura.tapa_la_vista and not nuevos.has(cobertura):
					nuevos.append(cobertura)
	for cobertura in _tapados:
		if is_instance_valid(cobertura) and not nuevos.has(cobertura):
			cobertura.poner_tapando(false)
	for cobertura in nuevos:
		cobertura.poner_tapando(true)
	_tapados = nuevos


# --- construcción --------------------------------------------------------------

## Lo llama ConstructorArena por cada obstáculo: lo quita de la navegación y
## del minimapa, y lo devuelve si se rompe.
func registrar_obstaculo(cobertura: Cobertura, capa: int) -> void:
	_bloquear(cobertura.huella_suelo, 1, capa)
	cobertura.rota.connect(_al_romperse)


func _bloquear_borde() -> void:
	# las casillas del borde no se pisan
	for i in _celdas_nav:
		for celda: Vector2i in [Vector2i(i, 0), Vector2i(i, _celdas_nav - 1), Vector2i(0, i), Vector2i(_celdas_nav - 1, i)]:
			navegacion.set_point_solid(celda, true)


func _crear_huellas() -> void:
	_huellas = MultiMesh.new()
	_huellas.transform_format = MultiMesh.TRANSFORM_3D
	var placa := BoxMesh.new()
	placa.size = Vector3(0.24, 0.01, 0.12)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Paleta.CONTORNO
	placa.material = material
	_huellas.mesh = placa
	_huellas.instance_count = MAX_HUELLAS
	_huellas.visible_instance_count = 0
	var instancia := MultiMeshInstance3D.new()
	instancia.multimesh = _huellas
	instancia.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instancia)


func _al_romperse(cobertura: Cobertura) -> void:
	_bloquear(cobertura.huella_suelo, -1, Capas.MUROS)
	_tapados.erase(cobertura)
	obstaculo_roto.emit(cobertura.huella_suelo)


## Suma (o resta) un bloqueo en las casillas de navegación que pisa un
## rectángulo, ensanchado con el radio de un tanque para que no rocen.
func _bloquear(rect: Rect2, cambio: int, capa: int) -> void:
	var ancho := rect.grow(Tanque.RADIO * 0.85)
	var desde := _a_celda_nav(Vector3(ancho.position.x, 0, ancho.position.y))
	var hasta := _a_celda_nav(Vector3(ancho.end.x, 0, ancho.end.y))
	for cx in range(desde.x, hasta.x + 1):
		for cy in range(desde.y, hasta.y + 1):
			var centro := _a_mundo(Vector2i(cx, cy))
			if not ancho.has_point(Vector2(centro.x, centro.z)):
				continue
			var indice: int = cy * _celdas_nav + cx
			_bloqueos[indice] = maxi(0, _bloqueos[indice] + cambio)
			var bloqueada: bool = _bloqueos[indice] > 0
			if cx > 0 and cy > 0 and cx < _celdas_nav - 1 and cy < _celdas_nav - 1:
				navegacion.set_point_solid(Vector2i(cx, cy), bloqueada)
			# en el minimapa solo se pinta lo que ocupa de verdad (sin ensanchar)
			if rect.has_point(Vector2(centro.x, centro.z)) or not bloqueada:
				var color: Color = Paleta.SUELO_OSCURO
				if bloqueada and rect.has_point(Vector2(centro.x, centro.z)):
					color = Paleta.ACERO_MEDIO if capa == Capas.MUROS else Paleta.MADERA_SOMBRA
				imagen_minimapa.set_pixel(cx, cy, color)
