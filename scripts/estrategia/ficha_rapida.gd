class_name FichaRapida
extends Control
# La ficha que sale a la izquierda del tablero al pasar el ratón por un tanque
# de la batalla, tuyo o del rival: de quién es, su vida, daño, alcance,
# cuánto se mueve, su habilidad en una línea y su estado (recargando,
# a cubierto...). Siempre en el mismo sitio, en el margen, para no tapar el
# tablero.

const ANCHO: int = 108
const LETRAS_POR_LINEA: int = 16
const ALTO_LINEA: int = 10

var _lineas: Array[Label] = []
var _color: Color = Paleta.BLANCO


func _ready() -> void:
	position = Vector2(4, 46)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func mostrar(batalla: BatallaEstrategia, id: int) -> void:
	var unidad := batalla.unidades[id]
	var tanque := unidad.tanque
	_color = Paleta.AZUL_LUZ if unidad.lado == 0 else Paleta.ROJO_LUZ
	var minimo: int = unidad.dato("alcance_min")
	var alcance := str(unidad.dato("alcance")) if minimo <= 1 else "%d-%d" % [minimo, unidad.dato("alcance")]
	var dano := roundi(unidad.dato("dano") * (1.0 + unidad.bonus_dano))
	var filas: Array = [
		["%s %s" % ["TU" if unidad.lado == 0 else "SU", tanque.nombre().to_upper()], _color],
		["VIDA %d/%d" % [unidad.vida, unidad.vida_maxima], Paleta.BLANCO],
		["DAÑO %d · ALC. %s" % [dano, alcance], Paleta.ARENA_LUZ],
		["SE MUEVE %d" % unidad.movimiento(), Paleta.ARENA_LUZ],
	]
	for linea in _partir(TextosTipo.resumen(tanque.tipo)):
		filas.append([linea, Paleta.ACERO_LUZ])
	for estado in estados(batalla, id):
		for linea in _partir(estado):
			filas.append([linea, Paleta.ORO_LUZ])
	while _lineas.size() < filas.size():
		var etiqueta := Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.BLANCO)
		etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(etiqueta)
		_lineas.append(etiqueta)
	for k in _lineas.size():
		_lineas[k].visible = k < filas.size()
		if k < filas.size():
			_lineas[k].text = filas[k][0]
			_lineas[k].add_theme_color_override("font_color", filas[k][1])
			_lineas[k].position = Vector2(6, 3 + k * ALTO_LINEA)
	size = Vector2(ANCHO, 6 + filas.size() * ALTO_LINEA)
	visible = true
	queue_redraw()


func ocultar() -> void:
	visible = false


## Parte un texto en líneas que caben en la ficha.
static func _partir(texto: String) -> Array[String]:
	var lineas: Array[String] = []
	var actual := ""
	for palabra in texto.split(" ", false):
		if actual.is_empty():
			actual = palabra
		elif actual.length() + 1 + palabra.length() <= LETRAS_POR_LINEA:
			actual += " " + palabra
		else:
			lineas.append(actual)
			actual = palabra
	if not actual.is_empty():
		lineas.append(actual)
	return lineas


## Lo que le pasa ahora, en palabras.
static func estados(batalla: BatallaEstrategia, id: int) -> Array[String]:
	var unidad := batalla.unidades[id]
	var lista: Array[String] = []
	if unidad.recargando or unidad.recarga > 0:
		lista.append("RECARGANDO")
	for direccion in TableroEstrategia.DIRECCIONES:
		if batalla.mapa.tipo(unidad.casilla + direccion) == "cobertura":
			lista.append("A CUBIERTO")
			break
	if batalla.mapa.tipo(unidad.casilla) == "ruina":
		lista.append("EN RUINAS ×0,5")
	if unidad.bonus_dano > 0.0:
		lista.append("ESCUADRÓN +%d%%" % roundi(unidad.bonus_dano * 100.0))
	return lista


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Paleta.CONTORNO)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Paleta.SUELO_OSCURO)
	draw_rect(Rect2(Vector2(1, 1), Vector2(2, size.y - 2)), _color)
