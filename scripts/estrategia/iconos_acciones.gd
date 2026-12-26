class_name IconosAcciones
extends RefCounted
# Los dibujitos pixel art de las acciones del abanico de conos (MenuConos):
# un tanque que avanza con rayas de velocidad (MOVER), un tanque que dispara
# con fogonazo y retroceso (DISPARAR), una marca de hecho que se traza
# (TERMINAR) y una flecha que vuelve (DESHACER). Cada uno tiene fotogramas
# para animarlo cuando el ratón está encima. Se dibujan píxel a píxel a
# escala entera, mirando a la derecha (o a la izquierda con "espejo").

const FOTOGRAMAS: int = 8

## Tanque de lado: # contorno, a luz, b medio, c sombra, d ruedas.
const TANQUE: Array[String] = [
	"......#####.......",
	".....#aaaaa#######",
	".....#abbbbaaaaaa#",
	"..####bbbbb#######",
	".#aaaaaaaaaaaa#...",
	".#abbbbbbbbbbb#...",
	"#ccccccccccccccc#.",
	"#c#d#d#d#d#d#d#c#.",
	".#ccccccccccccc#..",
	"..#############...",
]
const CADENA_B: String = "#cd#d#d#d#d#d#dc#."  ## la fila de las ruedas, un paso después
const ANCHO_TANQUE: int = 18
const ALTO_TANQUE: int = 10


## Dibuja el icono de "accion" centrado en "centro".
static func dibujar(lienzo: CanvasItem, accion: String, centro: Vector2, escala: int, fotograma: int, apagado: bool, espejo: bool) -> void:
	match accion:
		"mover":
			_mover(lienzo, centro, escala, fotograma, apagado, espejo)
		"disparar":
			_disparar(lienzo, centro, escala, fotograma, apagado, espejo)
		"terminar":
			_trazo(lienzo, _puntos_hecho(), centro, escala, fotograma, apagado, Paleta.OLIVA_LUZ, espejo)
		"deshacer":
			_trazo(lienzo, _puntos_flecha(), centro, escala, fotograma, apagado, Paleta.ORO_LUZ, not espejo)


# --- MOVER y DISPARAR: el tanque ----------------------------------------------

static func _mover(lienzo: CanvasItem, centro: Vector2, escala: int, fotograma: int, apagado: bool, espejo: bool) -> void:
	var bote: int = -1 if fotograma % 2 == 1 else 0
	var origen := _origen(centro, escala, ANCHO_TANQUE + 6, ALTO_TANQUE)
	# rayas de velocidad detrás (se mueven hacia atrás)
	var raya := Paleta.ACERO_MEDIO if apagado else Paleta.BLANCO
	for k in 3:
		var fila: int = [2, 5, 8][k]
		var desde: int = (fotograma * 2 + k * 3) % 6
		for x in 3:
			_pixel(lienzo, origen, Vector2i(5 - desde - x, fila), escala, raya, espejo, ANCHO_TANQUE + 6)
	_tanque(lienzo, origen + Vector2(0, bote * escala), escala, fotograma % 2 == 1, apagado, espejo, 6, ANCHO_TANQUE + 6)


static func _disparar(lienzo: CanvasItem, centro: Vector2, escala: int, fotograma: int, apagado: bool, espejo: bool) -> void:
	var ancho: int = ANCHO_TANQUE + 8
	var origen := _origen(centro, escala, ancho, ALTO_TANQUE)
	var fase: int = fotograma % 4
	var retroceso: int = -1 if fase == 1 else 0
	_tanque(lienzo, origen, escala, false, apagado, espejo, retroceso, ancho)
	if apagado:
		return
	var boca := Vector2i(ANCHO_TANQUE + retroceso, 2)
	match fase:
		1:  # fogonazo grande
			for p: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(1, -1), Vector2i(1, 1), Vector2i(3, 0)]:
				_pixel(lienzo, origen, boca + p, escala, Paleta.ORO_LUZ, espejo, ancho)
			for p: Vector2i in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(2, -1), Vector2i(2, 1)]:
				_pixel(lienzo, origen, boca + p, escala, Paleta.BRASA, espejo, ancho)
		2:  # fogonazo pequeño y la bala sale
			_pixel(lienzo, origen, boca, escala, Paleta.BRASA, espejo, ancho)
			_pixel(lienzo, origen, boca + Vector2i(4, 0), escala, Paleta.BLANCO, espejo, ancho)
			_pixel(lienzo, origen, boca + Vector2i(5, 0), escala, Paleta.ORO_LUZ, espejo, ancho)
		3:  # humo
			_pixel(lienzo, origen, boca + Vector2i(1, -1), escala, Paleta.ACERO_LUZ, espejo, ancho)
			_pixel(lienzo, origen, boca + Vector2i(2, -2), escala, Paleta.ACERO_MEDIO, espejo, ancho)
			_pixel(lienzo, origen, boca + Vector2i(7, 0), escala, Paleta.BLANCO, espejo, ancho)


static func _tanque(lienzo: CanvasItem, origen: Vector2, escala: int, paso: bool, apagado: bool, espejo: bool, desvio: int, ancho: int) -> void:
	var colores: Dictionary = {
		"#": Paleta.CONTORNO,
		"a": Paleta.ACERO_LUZ if apagado else Paleta.OLIVA_LUZ,
		"b": Paleta.ACERO_MEDIO if apagado else Paleta.OLIVA_MEDIO,
		"c": Paleta.ACERO_SOMBRA if apagado else Paleta.OLIVA_SOMBRA,
		"d": Paleta.ACERO_MEDIO if apagado else Paleta.ACERO_LUZ,
	}
	for y in ALTO_TANQUE:
		var fila: String = CADENA_B if paso and y == 7 else TANQUE[y]
		for x in ANCHO_TANQUE:
			var letra := fila[x]
			if letra != ".":
				_pixel(lienzo, origen, Vector2i(x + desvio, y), escala, colores[letra], espejo, ancho)


# --- TERMINAR y DESHACER: un trazo grueso que se dibuja ------------------------

## Marca de «hecho» (✓) en una caja de 12 × 10.
static func _puntos_hecho() -> Array[Vector2i]:
	var puntos: Array[Vector2i] = []
	for i in 4:
		puntos.append(Vector2i(1 + i, 4 + i))
	for i in 7:
		puntos.append(Vector2i(5 + i, 6 - i))
	return puntos


## Flecha que vuelve (↶) en una caja de 12 × 10: un arco y la punta.
static func _puntos_flecha() -> Array[Vector2i]:
	var puntos: Array[Vector2i] = []
	for i in 9:
		var angulo: float = deg_to_rad(-90.0 + i * 22.5)
		var p := Vector2i(roundi(6.0 + 4.0 * cos(angulo)), roundi(5.0 + 4.0 * sin(angulo)))
		if puntos.is_empty() or puntos[-1] != p:
			puntos.append(p)
	for p: Vector2i in [Vector2i(5, 1), Vector2i(4, 1), Vector2i(3, 1), Vector2i(4, 0), Vector2i(4, 2), Vector2i(3, 1)]:
		puntos.append(p)
	return puntos


## Pinta los puntos con contorno; con el ratón encima, se va trazando.
static func _trazo(lienzo: CanvasItem, puntos: Array[Vector2i], centro: Vector2, escala: int, fotograma: int, apagado: bool, color: Color, espejo: bool) -> void:
	var origen := _origen(centro, escala, 13, 11)
	var cuantos: int = puntos.size() if fotograma < 0 else clampi(roundi(puntos.size() * float(fotograma + 1) / (FOTOGRAMAS - 2)), 1, puntos.size())
	var tinta := Paleta.ACERO_MEDIO if apagado else color
	for paso in 2:
		for i in cuantos:
			var p := puntos[i]
			if paso == 0:
				for dx in range(-1, 3):
					for dy in range(-1, 3):
						_pixel(lienzo, origen, p + Vector2i(dx, dy), escala, Paleta.CONTORNO, espejo, 13)
			else:
				for dx in 2:
					for dy in 2:
						_pixel(lienzo, origen, p + Vector2i(dx, dy), escala, tinta, espejo, 13)


# --- píxeles ---------------------------------------------------------------------

static func _origen(centro: Vector2, escala: int, ancho: int, alto: int) -> Vector2:
	return (centro - Vector2(ancho, alto) * escala / 2.0).round()


static func _pixel(lienzo: CanvasItem, origen: Vector2, p: Vector2i, escala: int, color: Color, espejo: bool, ancho: int) -> void:
	var x: int = (ancho - 1 - p.x) if espejo else p.x
	lienzo.draw_rect(Rect2(origen + Vector2(x, p.y) * escala, Vector2(escala, escala)), color)
