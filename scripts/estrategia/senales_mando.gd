class_name SenalesMando
extends Control
# Las señales 2D del mando de la batalla, sobre el tablero: miras que laten
# sobre los enemigos a los que puedes disparar, la trayectoria hasta el que
# tiene el ratón (en arco si es el Mortero) y los cuatro lados de su casilla
# coloreados (gris el frente ×0,5, blanco los lados, dorada la espalda ×2;
# el número va en la previsión de daño, PistasMando), miras pequeñas en las
# casillas desde las que llegarías a alguien y escuditos en los lados de una
# casilla que tapan los sacos de cobertura. Sigue a la cámara: guarda casillas y las
# pasa a la pantalla en cada dibujo.

const ESCUDO: Array[String] = [
	"#######",
	"#aaaaa#",
	"#abbba#",
	"#abbba#",
	".#aba#.",
	"..#a#..",
	"...#...",
]

var tablero: TableroVista
var _miras: Array[Vector2i] = []
var _tiro: Dictionary = {}  ## {desde, hasta, arco: bool, mira: Vector2i}
var _puntos_tiro: Array[Vector2i] = []  ## casillas desde las que llegarías a alguien
var _escudos: Dictionary = {}  ## {casilla, lados: Array[Vector2i]}


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func poner_miras(casillas: Array[Vector2i]) -> void:
	_miras = casillas.duplicate()


## La trayectoria del disparo y, con "mira", los lados del objetivo.
func poner_tiro(desde: Vector2i, hasta: Vector2i, arco: bool, mira: Vector2i = Vector2i.ZERO) -> void:
	_tiro = {"desde": desde, "hasta": hasta, "arco": arco, "mira": mira}


func quitar_tiro() -> void:
	_tiro = {}


## Miras pequeñas en las casillas desde las que llegarías a alguien.
func poner_puntos_tiro(casillas: Array[Vector2i]) -> void:
	_puntos_tiro = casillas.duplicate()


## Escuditos en los lados de "casilla" que dan a unos sacos.
func poner_escudos(casilla: Vector2i, lados: Array[Vector2i]) -> void:
	_escudos = {"casilla": casilla, "lados": lados} if not lados.is_empty() else {}


func limpiar() -> void:
	_miras.clear()
	_puntos_tiro.clear()
	_escudos = {}
	quitar_tiro()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var latido: int = roundi(1.5 + 1.5 * sin(Time.get_ticks_msec() / 110.0))
	for casilla in _miras:
		_mira(tablero.en_pantalla(casilla, 0.35).round(), 7 + latido, casilla == _tiro.get("hasta", Vector2i(-1, -1)))
	for casilla in _puntos_tiro:
		_mira_pequena(tablero.en_pantalla(casilla, 0.05).round())
	if not _tiro.is_empty():
		if _tiro["mira"] != Vector2i.ZERO:
			_lados(_tiro["hasta"], _tiro["mira"])
		_trayectoria()
	if not _escudos.is_empty():
		var casilla: Vector2i = _escudos["casilla"]
		for lado: Vector2i in _escudos["lados"]:
			var punto := (tablero.en_pantalla(casilla, 0.3) + tablero.en_pantalla(casilla + lado, 0.3)) / 2.0
			_escudo(punto.round() - Vector2(0, latido))


## Los cuatro lados de la casilla del objetivo, según cuánto daño entra.
func _lados(casilla: Vector2i, mira: Vector2i) -> void:
	var centro := tablero.en_mundo(casilla) + Vector3.UP * 0.04
	for d in TableroEstrategia.DIRECCIONES:
		var color: Color = Paleta.ORO_LUZ if d == -mira else (Paleta.ACERO_MEDIO if d == mira else Paleta.BLANCO)
		var fuera := Vector3(d.x, 0, -d.y) * 0.47
		var largo := Vector3(-d.y, 0, -d.x) * 0.47
		var a := tablero.camara.unproject_position(centro + fuera + largo).round()
		var b := tablero.camara.unproject_position(centro + fuera - largo).round()
		draw_line(a, b, Paleta.CONTORNO, 4.0)
		draw_line(a, b, color, 2.0)


func _mira_pequena(centro: Vector2) -> void:
	# cuatro brazos de 3 px con hueco en el centro y un punto: una mira de 9 px
	var brazos: Array[Rect2] = [Rect2(-4, 0, 3, 1), Rect2(2, 0, 3, 1), Rect2(0, -4, 1, 3), Rect2(0, 2, 1, 3), Rect2(0, 0, 1, 1)]
	for brazo in brazos:
		draw_rect(Rect2(centro + brazo.position - Vector2.ONE, brazo.size + Vector2(2, 2)), Paleta.CONTORNO)
	for brazo in brazos:
		draw_rect(Rect2(centro + brazo.position, brazo.size), Paleta.ROJO_LUZ)


## Cuatro esquinas que se abren y cierran, con un punto en medio.
func _mira(centro: Vector2, radio: int, elegida: bool) -> void:
	var color: Color = Paleta.ORO_LUZ if elegida else Paleta.ROJO_LUZ
	for sx: int in [-1, 1]:
		for sy: int in [-1, 1]:
			var esquina := centro + Vector2(sx * radio, sy * radio)
			for paso in 2:
				var grueso: float = 3.0 if paso == 0 else 1.0
				var tinta: Color = Paleta.CONTORNO if paso == 0 else color
				draw_line(esquina, esquina - Vector2(sx * 4, 0), tinta, grueso)
				draw_line(esquina, esquina - Vector2(0, sy * 4), tinta, grueso)
	if elegida:
		draw_rect(Rect2(centro - Vector2(1, 1), Vector2(3, 3)), Paleta.CONTORNO)
		draw_rect(Rect2(centro, Vector2(1, 1)), color)


## Puntos del tirador al objetivo; el del Mortero sube en arco.
func _trayectoria() -> void:
	var a := tablero.en_pantalla(_tiro["desde"], 0.5)
	var b := tablero.en_pantalla(_tiro["hasta"], 0.35)
	var alto: float = a.distance_to(b) * 0.45 if _tiro["arco"] else 0.0
	var control := (a + b) / 2.0 + Vector2(0, -alto)
	var pasos: int = maxi(4, roundi(a.distance_to(b) / 5.0))
	var avance: float = fmod(Time.get_ticks_msec() / 1000.0 * 3.0, 1.0)
	for paso in 2:
		for i in pasos:
			var t: float = (i + avance) / pasos
			var punto := a.lerp(control, t).lerp(control.lerp(b, t), t).round()
			if paso == 0:
				draw_rect(Rect2(punto - Vector2(2, 2), Vector2(4, 4)), Paleta.CONTORNO)
			else:
				draw_rect(Rect2(punto - Vector2(1, 1), Vector2(2, 2)), Paleta.ORO_LUZ)


func _escudo(centro: Vector2) -> void:
	var origen := centro - Vector2(3, 3)
	var colores: Dictionary = {"#": Paleta.CONTORNO, "a": Paleta.ACERO_LUZ, "b": Paleta.SOLDADURA}
	for y in ESCUDO.size():
		for x in ESCUDO[y].length():
			var letra := ESCUDO[y][x]
			if letra != ".":
				draw_rect(Rect2(origen + Vector2(x, y), Vector2.ONE), colores[letra])
