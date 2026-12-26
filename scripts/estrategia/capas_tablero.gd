class_name CapasTablero
extends Node3D
# Lo que se pinta encima de las casillas de TableroVista: las marcas
# (selección, objetivos), las zonas con nombre (hasta dónde se mueve, hasta
# dónde dispara, el peligro enemigo) con su contorno y una onda que sale del
# tanque al aparecer, las barras de los escuadrones y el «fantasma» del tanque
# en el sitio al que irá, tus minas (azules, con una luz que parpadea; el
# rival no las ve) y la niebla sobre la zona rival mientras colocas.
# Todo opaco o tramado: lo transparente se lleva mal con el contorno y el
# pixelado.

const TRAMADO: Shader = preload("res://shaders/tramado.gdshader")
const GROSOR_BORDE: float = 0.07
const ONDA_POR_CASILLA: float = 0.035  ## segundos de retraso por casilla de distancia

var vista: TableroVista
var _marcas: Dictionary = {}  ## Vector2i -> MeshInstance3D
var _zonas: Dictionary = {}  ## nombre -> Node3D
var _escuadrones: Node3D
var _fantasma: Node3D
var _niebla: MeshInstance3D
var _minas: Dictionary = {}  ## casilla -> Node3D (solo las tuyas: las del rival no se ven)


func _ready() -> void:
	_escuadrones = Node3D.new()
	add_child(_escuadrones)


## Pinta las casillas indicadas (casilla -> color); el resto se apagan.
func marcar(casillas: Dictionary) -> void:
	for casilla: Vector2i in _marcas:
		(_marcas[casilla] as Node3D).visible = false
	for casilla: Vector2i in casillas:
		var marca: MeshInstance3D = _marcas.get(casilla)
		if marca == null:
			marca = _losa(casilla, 0.14, 0.02)
			add_child(marca)
			_marcas[casilla] = marca
		marca.visible = true
		var color: Color = casillas[casilla]
		marca.material_override = _tramado(color, color, 0.5)


## Una zona con nombre: casillas tramadas y un contorno opaco alrededor de
## todas. Si "origen" está dentro del tablero, aparecen en onda desde él.
## Sustituye a la zona anterior con el mismo nombre.
## Con "solo_borde", sin losas: solo el contorno (para no tapar el tablero).
func zona(nombre: String, casillas: Dictionary, relleno: Color, borde: Color, fuerza: float, origen: Vector2i = Vector2i(-1, -1), altura: float = 0.025, solo_borde: bool = false) -> void:
	quitar_zona(nombre)
	if casillas.is_empty():
		return
	var raiz := Node3D.new()
	add_child(raiz)
	_zonas[nombre] = raiz
	var material := _tramado(relleno, relleno, fuerza)
	var material_borde := PiezasTablero.color_plano(borde)
	for casilla: Vector2i in casillas:
		var pieza := Node3D.new()
		pieza.position = vista.en_mundo(casilla) + Vector3.UP * altura
		raiz.add_child(pieza)
		if not solo_borde:
			var losa := _losa(Vector2i.ZERO, 0.1, 0.0)
			losa.position = Vector3.ZERO
			losa.material_override = material
			pieza.add_child(losa)
		for direccion in TableroEstrategia.DIRECCIONES:
			if casillas.has(casilla + direccion):
				continue
			pieza.add_child(_borde(direccion, material_borde))
		if TableroEstrategia.dentro(origen):
			var retraso: float = TableroEstrategia.distancia(origen, casilla) * ONDA_POR_CASILLA
			pieza.scale = Vector3(0.01, 1.0, 0.01)
			var tween := pieza.create_tween()
			tween.tween_property(pieza, "scale", Vector3.ONE, 0.16).set_delay(retraso).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func quitar_zona(nombre: String) -> void:
	if _zonas.has(nombre):
		(_zonas[nombre] as Node3D).queue_free()
		_zonas.erase(nombre)


## Barras doradas entre tanques del mismo escuadrón (parejas de casillas).
func marcar_escuadrones(parejas: Array) -> void:
	for hijo in _escuadrones.get_children():
		hijo.queue_free()
	for pareja: Array in parejas:
		var a := vista.en_mundo(pareja[0])
		var b := vista.en_mundo(pareja[1])
		var barra := MeshInstance3D.new()
		var malla := BoxMesh.new()
		malla.size = Vector3(0.1, 0.06, TableroVista.CASILLA * 0.9)
		barra.mesh = malla
		barra.material_override = PiezasTablero.color_plano(Paleta.ORO_LUZ)
		barra.position = (a + b) / 2.0 + Vector3.UP * 0.04
		barra.rotation.y = atan2(b.x - a.x, b.z - a.z)
		_escuadrones.add_child(barra)


## Un tanque tramado (medio transparente) en la casilla a la que irá,
## mirando hacia donde quedará. Flota un poco arriba y abajo.
func fantasma(tanque: TanqueEstrategia, casilla: Vector2i, mira: Vector2i) -> void:
	quitar_fantasma()
	_fantasma = Node3D.new()
	_fantasma.scale = Vector3.ONE * TableroVista.ESCALA_FICHA
	var modelo := TarjetaTanque.modelo(tanque, 0)
	_fantasma.add_child(modelo)
	add_child(_fantasma)
	# después de entrar en el árbol: el modelo se monta en su _ready
	var material := _tramado(Paleta.AZUL_LUZ, Paleta.BLANCO, 0.55)
	for malla in modelo.find_children("*", "GeometryInstance3D", true, false):
		var geometria := malla as GeometryInstance3D
		geometria.material_override = material
		geometria.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fantasma.position = vista.en_mundo(casilla)
	_fantasma.rotation.y = atan2(-float(mira.x), float(mira.y))
	var vaiven := _fantasma.create_tween().set_loops()
	vaiven.tween_property(_fantasma, "position:y", 0.12, 0.45).set_trans(Tween.TRANS_SINE)
	vaiven.tween_property(_fantasma, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_SINE)


func quitar_fantasma() -> void:
	if _fantasma != null:
		_fantasma.queue_free()
		_fantasma = null


## Niebla tramada sobre las filas del rival (mientras colocas).
func poner_niebla() -> void:
	var filas: int = Constantes.ESTRATEGIA_FILAS_PROPIAS
	_niebla = MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(Constantes.ESTRATEGIA_TABLERO * TableroVista.CASILLA + 0.3, 1.6, filas * TableroVista.CASILLA + 0.15)
	_niebla.mesh = caja
	var material := ShaderMaterial.new()
	material.shader = TRAMADO
	material.set_shader_parameter("color", Paleta.ACERO_SOMBRA)
	material.set_shader_parameter("color_borde", Paleta.ACERO_MEDIO)
	material.set_shader_parameter("fuerza", 0.8)
	_niebla.material_override = material
	_niebla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fila_media := Constantes.ESTRATEGIA_TABLERO - filas / 2.0
	_niebla.position = Vector3(0.0, 0.8, Constantes.ESTRATEGIA_TABLERO * TableroVista.CASILLA / 2.0 - fila_media * TableroVista.CASILLA)
	add_child(_niebla)


## La niebla se retira de golpe con un barrido hacia arriba. Devuelve el tween.
func levantar_niebla() -> Tween:
	var tween := create_tween()
	if _niebla == null:
		tween.tween_interval(0.01)
		return tween
	var material := _niebla.material_override as ShaderMaterial
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter("fuerza", v), 0.8, 0.0, 0.6)
	tween.parallel().tween_property(_niebla, "position:y", 3.0, 0.6).set_ease(Tween.EASE_IN)
	tween.tween_callback(_niebla.queue_free)
	_niebla = null
	return tween


## Quita todo lo del mando (no las barras de escuadrón).
func limpiar() -> void:
	marcar({})
	for nombre: String in _zonas.keys():
		quitar_zona(nombre)
	quitar_fantasma()


func _losa(casilla: Vector2i, hueco: float, altura: float) -> MeshInstance3D:
	var losa := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2.ONE * (TableroVista.CASILLA - hueco)
	losa.mesh = plano
	losa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	losa.position = vista.en_mundo(casilla) + Vector3.UP * altura
	return losa


## Un trozo de contorno en el lado "direccion" de la casilla (coordenadas
## locales de la casilla: +y del tablero es -z del mundo).
func _borde(direccion: Vector2i, material: Material) -> MeshInstance3D:
	var lado: float = TableroVista.CASILLA - 0.08
	var tira := MeshInstance3D.new()
	var malla := BoxMesh.new()
	var vertical: bool = direccion.x != 0
	malla.size = Vector3(GROSOR_BORDE, 0.04, lado + GROSOR_BORDE) if vertical else Vector3(lado + GROSOR_BORDE, 0.04, GROSOR_BORDE)
	tira.mesh = malla
	tira.material_override = material
	tira.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tira.position = Vector3(direccion.x * lado / 2.0, 0.02, -direccion.y * lado / 2.0)
	return tira


static func _tramado(color: Color, borde: Color, fuerza: float) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = TRAMADO
	material.set_shader_parameter("color", color)
	material.set_shader_parameter("color_borde", borde)
	material.set_shader_parameter("fuerza", fuerza)
	return material


## Una mina tuya: un disco azul con una luz que parpadea encima. No se
## quita con limpiar(): dura hasta que alguien la pisa.
func poner_mina(casilla: Vector2i) -> void:
	quitar_mina(casilla)
	var mina := Node3D.new()
	mina.position = vista.en_mundo(casilla) + Vector3.UP * 0.03
	add_child(mina)
	_minas[casilla] = mina
	var base := MeshInstance3D.new()
	var anillo := CylinderMesh.new()
	anillo.top_radius = 0.3
	anillo.bottom_radius = 0.3
	anillo.height = 0.02
	anillo.radial_segments = 8
	base.mesh = anillo
	base.material_override = PiezasTablero.color_plano(Paleta.CONTORNO)
	mina.add_child(base)
	var disco := MeshInstance3D.new()
	var malla := CylinderMesh.new()
	malla.top_radius = 0.2
	malla.bottom_radius = 0.25
	malla.height = 0.1
	malla.radial_segments = 8
	disco.mesh = malla
	var acero := StandardMaterial3D.new()
	acero.albedo_color = Paleta.AZUL_MEDIO
	disco.material_override = acero
	mina.add_child(disco)
	var luz := MeshInstance3D.new()
	var piloto := BoxMesh.new()
	piloto.size = Vector3(0.1, 0.08, 0.1)
	luz.mesh = piloto
	var apagada := PiezasTablero.color_plano(Paleta.AZUL_LUZ)
	var encendida := PiezasTablero.color_plano(Paleta.BLANCO)
	luz.material_override = apagada
	luz.position = Vector3.UP * 0.09
	mina.add_child(luz)
	var latido := luz.create_tween().set_loops()
	latido.tween_callback(func() -> void: luz.material_override = encendida).set_delay(0.6)
	latido.tween_callback(func() -> void: luz.material_override = apagada).set_delay(0.15)


func quitar_mina(casilla: Vector2i) -> void:
	if _minas.has(casilla):
		(_minas[casilla] as Node3D).queue_free()
		_minas.erase(casilla)


func quitar_minas() -> void:
	for casilla: Vector2i in _minas.keys():
		quitar_mina(casilla)
