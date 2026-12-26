class_name PiezasTablero
extends RefCounted
# Las piezas sueltas con que TableroVista monta el tablero: la mesa, las losas
# de cada casilla, el modelo de cada obstáculo y los materiales de color.
# Solo las crea; colocarlas y llevar la cuenta es cosa de TableroVista.

const VOXEL: String = "res://shaders/voxel.tres"
const MODELOS: Dictionary = {
	"roca": "roca_grande", "ruina": "roca_pequena", "barro": "hierba",
	"muro": "cobertura_muro", "cobertura": "cobertura_sacos", "bidon": "estr_bidones",
	"rampa": "estr_rampa", "bloque": "estr_bloque",
}
const ESCALAS: Dictionary = {"roca": 0.42, "ruina": 0.36, "barro": 0.45, "muro": 0.44, "cobertura": 0.44, "bidon": 0.55, "rampa": 0.68, "bloque": 0.55}


## La mesa de madera y su marco, para un tablero de n × n casillas de "lado".
static func mesa(n: int, lado: float) -> Array[MeshInstance3D]:
	return [
		_caja(Vector3(n * lado + 0.8, 0.5, n * lado + 0.8), Paleta.MADERA_SOMBRA, -0.33),
		_caja(Vector3(n * lado + 0.3, 0.1, n * lado + 0.3), Paleta.MADERA_LUZ, -0.1),
	]


## La losa de una casilla: azul o roja en las zonas de cada lado, a cuadros,
## y otro color si es barro o ruina.
static func losa(casilla: Vector2i, mapa: MapaEstrategia, lado: float) -> MeshInstance3D:
	var zona: int = 0 if TableroEstrategia.es_zona_propia(casilla, 0) else (1 if TableroEstrategia.es_zona_propia(casilla, 1) else -1)
	var tonos: Array = {0: [Paleta.AZUL_SOMBRA, Paleta.AZUL_MEDIO], 1: [Paleta.ROJO_SOMBRA, Paleta.ROJO_MEDIO], -1: [Paleta.SUELO_OSCURO, Paleta.SUELO_CLARO]}[zona]
	var par: int = (casilla.x + casilla.y) % 2
	var tono: Color = tonos[par]
	if mapa.tipo(casilla) == "barro":
		tono = Paleta.MADERA_SOMBRA if par == 0 else Paleta.EXCAVADORA
	elif mapa.tipo(casilla) == "ruina":
		tono = Paleta.ACERO_SOMBRA
	return _caja(Vector3(lado - 0.06, 0.1, lado - 0.06), tono, -0.05)


## El modelo voxel de un obstáculo, sin colocar (null si la casilla no tiene).
static func obstaculo(tipo: String, casilla: Vector2i) -> MeshInstance3D:
	var modelo: String = MODELOS.get(tipo, "")
	if modelo.is_empty():
		return null
	var deco := MeshInstance3D.new()
	deco.mesh = load("res://assets/modelos/%s.obj" % modelo)
	deco.material_override = load(VOXEL)
	deco.scale = Vector3.ONE * float(ESCALAS[tipo])
	# solo lo alto da sombra: la de lo bajo parece un agujero en la casilla de al lado
	if tipo not in ["roca", "muro", "bloque"]:
		deco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# muros y sacos, rectos (se lee mejor qué lado tapan); lo demás, girado
	deco.rotation_degrees.y = 0.0 if tipo in ["muro", "cobertura", "bidon", "rampa", "bloque"] else 37.0 * (casilla.x + casilla.y)
	return deco


## Un color liso que no recibe luz (marcas, contornos).
static func color_plano(tono: Color) -> StandardMaterial3D:
	return color(tono, true)


static func color(tono: Color, sin_luz: bool = false) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = tono
	if sin_luz:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


static func _caja(tamano: Vector3, tono: Color, altura: float) -> MeshInstance3D:
	var pieza := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = tamano
	pieza.mesh = caja
	pieza.position.y = altura
	pieza.material_override = color(tono)
	pieza.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return pieza
