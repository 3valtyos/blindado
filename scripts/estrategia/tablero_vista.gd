class_name TableroVista
extends Node3D
# La maqueta 3D del tablero del Modo Estrategia sobre su mesa de mando: las
# casillas (tu zona azul, la del rival roja), los obstáculos (rocas, muros,
# sacos de cobertura, bidones, barro y ruinas, que se pueden quitar), las
# fichas de tanque y la cámara (que puede acercarse a un punto). Lo que se
# pinta sobre las casillas (marcas, zonas, fantasma, niebla) está en "capas"
# (CapasTablero). Solo aspecto: la colocación y la
# batalla le dicen qué enseñar.

const TRAMADO: Shader = preload("res://shaders/tramado.gdshader")
const CASILLA: float = 1.0
const ESCALA_FICHA: float = 0.42
const INCLINACION_GRADOS: float = 52.0
const TAMANO_CAMARA: float = 12.4

var camara: Camera3D
var capas: CapasTablero
var _obstaculos: Dictionary = {}  ## Vector2i -> Node3D
var _fichas: Dictionary = {}  ## clave -> Node3D (la ficha) con "tanque" en meta
var _giro: float = 0.0
var _foco := Vector3(0.0, 0.0, -0.3)  ## a dónde mira la cámara
var _tamano: float = TAMANO_CAMARA
var _tween_camara: Tween


func _ready() -> void:
	# la misma luz y el mismo fondo que la guerra
	var entorno := WorldEnvironment.new()
	entorno.environment = Environment.new()
	entorno.environment.background_mode = Environment.BG_COLOR
	entorno.environment.background_color = Paleta.CONTORNO
	entorno.environment.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	add_child(entorno)
	var sol := DirectionalLight3D.new()
	sol.transform = Transform3D(Basis(Vector3(0.2334, 0.0, -0.9724), Vector3(-0.8320, 0.5176, -0.1997), Vector3(0.5033, 0.8556, 0.1208)), Vector3(0, 8, 0))
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sol.directional_shadow_max_distance = 30.0
	add_child(sol)
	camara = Camera3D.new()
	camara.projection = Camera3D.PROJECTION_ORTHOGONAL
	camara.size = TAMANO_CAMARA
	# profundidad ajustada: con el far por defecto (4000) las sombras se estiran
	camara.near = 5.0
	camara.far = 40.0
	camara.current = true
	add_child(camara)
	_colocar_camara()
	capas = CapasTablero.new()
	capas.vista = self
	add_child(capas)


## Monta la mesa, las casillas y los obstáculos del mapa.
func montar(mapa: MapaEstrategia) -> void:
	var n: int = Constantes.ESTRATEGIA_TABLERO
	for pieza in PiezasTablero.mesa(n, CASILLA):
		add_child(pieza)
	for y in n:
		for x in n:
			var casilla := Vector2i(x, y)
			var losa := PiezasTablero.losa(casilla, mapa, CASILLA)
			losa.position += en_mundo(casilla)
			add_child(losa)
			_obstaculo(mapa.tipo(casilla), casilla)


func en_mundo(casilla: Vector2i) -> Vector3:
	var mitad: float = Constantes.ESTRATEGIA_TABLERO * CASILLA / 2.0
	return Vector3((casilla.x + 0.5) * CASILLA - mitad, 0.0, mitad - (casilla.y + 0.5) * CASILLA)


## La casilla bajo un punto de la pantalla, o (-1, -1).
func casilla_en_pantalla(punto: Vector2) -> Vector2i:
	var origen := camara.project_ray_origin(punto)
	var hacia := camara.project_ray_normal(punto)
	if absf(hacia.y) < 0.0001:
		return Vector2i(-1, -1)
	var en_suelo := origen + hacia * (-origen.y / hacia.y)
	var mitad: float = Constantes.ESTRATEGIA_TABLERO * CASILLA / 2.0
	var casilla := Vector2i(floori((en_suelo.x + mitad) / CASILLA), floori((mitad - en_suelo.z) / CASILLA))
	return casilla if TableroEstrategia.dentro(casilla) else Vector2i(-1, -1)


func en_pantalla(casilla: Vector2i, altura: float = 0.8) -> Vector2:
	return camara.unproject_position(en_mundo(casilla) + Vector3.UP * altura)


# --- marcas (en CapasTablero) -----------------------------------------------

func marcar(casillas: Dictionary) -> void:
	capas.marcar(casillas)


func marcar_escuadrones(parejas: Array) -> void:
	capas.marcar_escuadrones(parejas)


# --- fichas ------------------------------------------------------------------

func poner_ficha(clave: Variant, tanque: TanqueEstrategia, equipo: int, casilla: Vector2i, mira: Vector2i, con_rebote: bool = true) -> Node3D:
	quitar_ficha(clave)
	var nueva := Node3D.new()
	nueva.scale = Vector3.ONE * ESCALA_FICHA
	var modelo := TarjetaTanque.modelo(tanque, equipo)
	nueva.add_child(modelo)
	nueva.set_meta("tanque", modelo)
	add_child(nueva)
	nueva.position = en_mundo(casilla)
	girar_ficha(clave, mira, 0.0, nueva)
	_fichas[clave] = nueva
	if con_rebote:
		var y_final: float = nueva.position.y
		nueva.position.y += 2.0
		var caida := nueva.create_tween()
		caida.tween_property(nueva, "position:y", y_final, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		Sonido.tocar("caja_golpe", -12.0, 1.4)
	return nueva


func ficha(clave: Variant) -> Node3D:
	return _fichas.get(clave)


func modelo_de(clave: Variant) -> Tanque:
	var nodo := ficha(clave)
	return nodo.get_meta("tanque") if nodo != null else null


func quitar_ficha(clave: Variant) -> void:
	if _fichas.has(clave):
		(_fichas[clave] as Node3D).queue_free()
		_fichas.erase(clave)


func quitar_todas() -> void:
	for clave in _fichas.keys():
		quitar_ficha(clave)


## Gira la ficha para que mire en esa dirección del tablero.
func girar_ficha(clave: Variant, mira: Vector2i, segundos: float = 0.15, nodo: Node3D = null) -> void:
	var objetivo := nodo if nodo != null else ficha(clave)
	if objetivo == null:
		return
	var angulo: float = atan2(-float(mira.x), float(mira.y))
	if segundos <= 0.0:
		objetivo.rotation.y = angulo
		return
	var actual: float = objetivo.rotation.y
	angulo = actual + wrapf(angulo - actual, -PI, PI)
	objetivo.create_tween().tween_property(objetivo, "rotation:y", angulo, segundos)


## Apaga (gris tramado por encima) o enciende una ficha: los tanques que ya
## han acabado su turno.
func apagar_ficha(clave: Variant, apagada: bool) -> void:
	var nodo := ficha(clave)
	if nodo == null:
		return
	var capa: Material = null
	if apagada:
		var material := ShaderMaterial.new()
		material.shader = TRAMADO
		material.set_shader_parameter("color", Paleta.ACERO_SOMBRA)
		material.set_shader_parameter("color_borde", Paleta.ACERO_MEDIO)
		material.set_shader_parameter("fuerza", 0.6)
		capa = material
	for malla in nodo.find_children("*", "MeshInstance3D", true, false):
		(malla as MeshInstance3D).material_overlay = capa


## Lleva la ficha a la casilla; si está a más de 1 (una rampa), en un salto.
func mover_ficha(clave: Variant, casilla: Vector2i, segundos: float) -> void:
	var objetivo := ficha(clave)
	if objetivo == null:
		return
	var destino := en_mundo(casilla)
	var tween := objetivo.create_tween()
	tween.tween_property(objetivo, "position:x", destino.x, segundos)
	tween.parallel().tween_property(objetivo, "position:z", destino.z, segundos)
	if objetivo.position.distance_to(destino) > CASILLA * 1.5:
		tween.parallel().tween_property(objetivo, "position:y", 0.9, segundos / 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(objetivo, "position:y", 0.0, segundos / 2.0).set_delay(segundos / 2.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


# --- cámara ---------------------------------------------------------------------

## Cambia lo que abarca la cámara y la corre de lado (en unidades del mundo).
func encuadrar(tamano: float, desvio_x: float) -> void:
	_tamano = tamano
	camara.size = tamano
	camara.h_offset = desvio_x


## Acerca la cámara un poco hacia una casilla (o vuelve a todo el tablero
## con Vector2i(-1, -1)), con suavidad.
func enfocar(casilla: Vector2i, acercar: float = 0.85) -> void:
	var foco := Vector3(0.0, 0.0, -0.3)
	var tamano := _tamano
	if TableroEstrategia.dentro(casilla):
		foco = foco.lerp(en_mundo(casilla), 0.3)
		tamano = _tamano * acercar
	if _tween_camara != null:
		_tween_camara.kill()
	_tween_camara = create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween_camara.tween_method(_poner_foco, _foco, foco, 0.35)
	_tween_camara.tween_property(camara, "size", tamano, 0.35)


## Gira la cámara 90° (Q/E), como en la guerra.
func girar_camara(sentido: int) -> void:
	_giro += sentido * PI / 2.0
	_colocar_camara()


func _poner_foco(foco: Vector3) -> void:
	_foco = foco
	_colocar_camara()


func _colocar_camara() -> void:
	var inclinacion := deg_to_rad(INCLINACION_GRADOS)
	var hacia := Vector3(sin(_giro) * cos(inclinacion), sin(inclinacion), cos(_giro) * cos(inclinacion))
	camara.position = hacia * 20.0 + _foco
	camara.look_at(_foco, Vector3.UP)


## El modelo de un obstáculo (o nada).
func obstaculo(casilla: Vector2i) -> Node3D:
	return _obstaculos.get(casilla)


## Vuelve a poner los obstáculos de "mapa" (para repetir la batalla).
func reponer_obstaculos(mapa: MapaEstrategia) -> void:
	for casilla: Vector2i in _obstaculos.keys():
		quitar_obstaculo(casilla)
	for casilla: Vector2i in mapa.casillas():
		_obstaculo(mapa.tipo(casilla), casilla)


## Lleva un obstáculo a otra casilla deslizándolo (un bloque empujado).
func deslizar_obstaculo(desde: Vector2i, hasta: Vector2i, segundos: float) -> void:
	var deco: Node3D = _obstaculos.get(desde)
	if deco == null or desde == hasta:
		return
	_obstaculos.erase(desde)
	_obstaculos[hasta] = deco
	if segundos <= 0.0:
		deco.position = en_mundo(hasta)
		return
	deco.create_tween().tween_property(deco, "position", en_mundo(hasta), segundos).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## Quita un obstáculo (un muro roto, un bidón que explota).
func quitar_obstaculo(casilla: Vector2i) -> void:
	if _obstaculos.has(casilla):
		(_obstaculos[casilla] as Node3D).queue_free()
		_obstaculos.erase(casilla)


func _obstaculo(tipo: String, casilla: Vector2i) -> void:
	var deco := PiezasTablero.obstaculo(tipo, casilla)
	if deco == null:
		return
	deco.position = en_mundo(casilla)
	add_child(deco)
	_obstaculos[casilla] = deco
