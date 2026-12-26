class_name MarcadoresTanques
extends Control
# Lo que va encima de cada ficha en la batalla: su barrita de vida (con el
# trozo que va a perder parpadeando mientras apuntas), iconos de estado
# (reloj = recargando, escudo = a cubierto), una muesca en el suelo hacia
# donde mira (su frente) y el rastro de los últimos disparos. Los puntos de
# acción van solo en los retratos (RetratosEscuadra), para no cargar el
# tablero. Se dibuja todo en _draw, en píxeles enteros. Lo usa HudBatalla.

const ANCHO_BARRA: int = 18
const ICONOS: Dictionary = {
	"reloj": [".###.", "#.#.#", "#.##.", "#...#", ".###."],
	"escudo": ["#####", "#...#", "#...#", ".#.#.", "..#.."],
}
const COLOR_ICONO: Dictionary = {"reloj": Paleta.ACERO_LUZ, "escudo": Paleta.SOLDADURA}

var tablero: TableroVista
var inicio: Array[Dictionary] = []
var _vida: Array[int] = []
var _prevision: Dictionary = {}  ## id -> daño que se llevará
var _estados: Dictionary = {}  ## id -> Array de claves de ICONOS
var _rastros: Array[Dictionary] = []  ## {desde, hasta, color, hasta_ms}: disparos recientes


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func preparar(vidas: Array[int]) -> void:
	_vida = vidas.duplicate()
	_prevision.clear()


func vida(id: int) -> int:
	return _vida[id]


func poner_vida(id: int, valor: int) -> void:
	_vida[id] = valor


## Daño previsto: id -> daño (vacío para quitarlo).
func prever(danos: Dictionary) -> void:
	_prevision = danos.duplicate()


## Deja un momento en el tablero una línea del disparo (para ver qué hizo
## el rival aunque fuera rápido).
func rastro(desde: Vector2i, hasta: Vector2i, color: Color) -> void:
	_rastros.append({"desde": desde, "hasta": hasta, "color": color, "hasta_ms": Time.get_ticks_msec() + 1400})


## Iconos de estado: id -> ["reloj", "escudo", ...].
func poner_estados(estados: Dictionary) -> void:
	_estados = estados.duplicate(true)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if tablero == null:
		return
	var parpadeo: bool = posmod(floori(Time.get_ticks_msec() / 160.0), 2) == 0
	_dibujar_rastros()
	for id in _vida.size():
		var nodo := tablero.ficha(id)
		if nodo == null or _vida[id] <= 0:
			continue
		_frente(nodo, Paleta.AZUL_LUZ if inicio[id]["lado"] == 0 else Paleta.ROJO_LUZ)
		var punto := tablero.camara.unproject_position(nodo.position + Vector3.UP * 0.85)
		var esquina := (punto - Vector2(ANCHO_BARRA / 2.0 + 1, 0)).round()
		var maximo: float = maxf(1.0, inicio[id]["vida"])
		var lleno: int = roundi(ANCHO_BARRA * clampf(_vida[id] / maximo, 0.0, 1.0))
		var color: Color = Paleta.AZUL_LUZ if inicio[id]["lado"] == 0 else Paleta.ROJO_LUZ
		draw_rect(Rect2(esquina, Vector2(ANCHO_BARRA + 2, 5)), Paleta.CONTORNO)
		draw_rect(Rect2(esquina + Vector2.ONE, Vector2(lleno, 3)), color)
		if _prevision.has(id):
			var queda: int = roundi(ANCHO_BARRA * clampf((_vida[id] - int(_prevision[id])) / maximo, 0.0, 1.0))
			var cae: bool = int(_prevision[id]) >= _vida[id]
			var aviso: Color = (Paleta.ORO_LUZ if cae else Paleta.BLANCO) if parpadeo else Paleta.ROJO_SOMBRA
			draw_rect(Rect2(esquina + Vector2(1 + queda, 1), Vector2(lleno - queda, 3)), aviso)
		var x: float = ANCHO_BARRA + 4
		for clave: String in _estados.get(id, []):
			_icono(esquina + Vector2(x, -1), clave)
			x += 7


## Muesca en el suelo, delante de la ficha: hacia dónde mira (su frente).
func _frente(nodo: Node3D, color: Color) -> void:
	var angulo: float = nodo.rotation.y
	var hacia := Vector3(-sin(angulo), 0.0, -cos(angulo))
	var base := nodo.position * Vector3(1, 0, 1) + Vector3.UP * 0.03
	var punta := tablero.camara.unproject_position(base + hacia * 0.58)
	var atras := tablero.camara.unproject_position(base + hacia * 0.44)
	var eje := (punta - atras).normalized()
	var lado := Vector2(-eje.y, eje.x)
	var forma := PackedVector2Array([punta.round(), (atras + lado * 3.0).round(), (atras - lado * 3.0).round()])
	var sombra := PackedVector2Array([(punta + eje * 1.5).round(), (atras + lado * 4.5 - eje).round(), (atras - lado * 4.5 - eje).round()])
	draw_colored_polygon(sombra, Paleta.CONTORNO)
	draw_colored_polygon(forma, color)


func _icono(esquina: Vector2, clave: String) -> void:
	var dibujo: Array = ICONOS[clave]
	draw_rect(Rect2(esquina - Vector2.ONE, Vector2(7, 7)), Paleta.CONTORNO)
	for y in dibujo.size():
		var fila: String = dibujo[y]
		for x in fila.length():
			if fila[x] == "#":
				draw_rect(Rect2(esquina + Vector2(x, y), Vector2.ONE), COLOR_ICONO[clave])


func _dibujar_rastros() -> void:
	var ahora := Time.get_ticks_msec()
	_rastros = _rastros.filter(func(r: Dictionary) -> bool: return r["hasta_ms"] > ahora)
	for r in _rastros:
		var a := tablero.en_pantalla(r["desde"], 0.5)
		var b := tablero.en_pantalla(r["hasta"], 0.4)
		var pasos: int = maxi(3, roundi(a.distance_to(b) / 4.0))
		# se borra desde el tirador hacia el objetivo
		var queda: float = clampf((r["hasta_ms"] - ahora) / 1400.0, 0.0, 1.0)
		for i in range(roundi(pasos * (1.0 - queda)), pasos + 1):
			var punto := a.lerp(b, float(i) / pasos).round()
			draw_rect(Rect2(punto - Vector2(1, 1), Vector2(3, 3)), Paleta.CONTORNO)
			draw_rect(Rect2(punto, Vector2.ONE), r["color"])
