class_name BasculaPeso
extends Control
# Báscula del peso de tus 4 mejores tanques: una regla de MINIMO a MAXIMO
# toneladas con tres zonas (ligero, 31 exactas y pesado) y una aguja que se
# mueve al peso. Debajo dice qué te da esa zona (docs/modo_estrategia.md,
# "Peso del ejército"). Solo es interfaz.

const MINIMO: int = 16
const MAXIMO: int = 40
const ANCHO: float = 260.0
const ALTO_REGLA: float = 8.0

var _aguja: Control
var _cifra: Label
var _efecto: Label
var _peso: int = -1


func _ready() -> void:
	custom_minimum_size = Vector2(ANCHO, 34)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var perfecto: int = Constantes.PESO_PERFECTO
	_zona(MINIMO, perfecto - 0.5, Paleta.ACERO_SOMBRA)
	_zona(perfecto - 0.5, perfecto + 0.5, Paleta.ORO_MEDIO)
	_zona(perfecto + 0.5, MAXIMO, Paleta.MADERA_SOMBRA)
	for t in range(MINIMO, MAXIMO + 1, 4):
		var raya := ColorRect.new()
		raya.color = Paleta.CONTORNO
		raya.position = Vector2(_x(t), ALTO_REGLA - 3)
		raya.size = Vector2(1, 3)
		add_child(raya)
	var marca := Estilo.etiqueta_sombra("31", Estilo.LETRA, Paleta.ORO_LUZ)
	marca.position = Vector2(_x(perfecto) - 6, ALTO_REGLA)
	add_child(marca)
	for pareja: Array in [["LIGERO", MINIMO, Paleta.ACERO_LUZ], ["PESADO", MAXIMO - 7, Paleta.MADERA_LUZ]]:
		var nombre := Estilo.etiqueta_sombra(pareja[0], Estilo.LETRA, pareja[2])
		nombre.position = Vector2(_x(pareja[1]), ALTO_REGLA)
		add_child(nombre)

	_aguja = Control.new()
	_aguja.position = Vector2(_x(MINIMO), -10)
	add_child(_aguja)
	var punta := Polygon2D.new()
	punta.polygon = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(0, 8)])
	punta.color = Paleta.BLANCO
	_aguja.add_child(punta)
	var borde := Line2D.new()
	borde.points = PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(0, 8), Vector2(-5, 0)])
	borde.width = 1.0
	borde.default_color = Paleta.CONTORNO
	_aguja.add_child(borde)
	_cifra = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.BLANCO)
	_cifra.position = Vector2(7, -3)
	_cifra.size = Vector2(60, 12)
	_cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_aguja.add_child(_cifra)
	_efecto = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ARENA_LUZ)
	_efecto.position = Vector2(0, 22)
	_efecto.size = Vector2(ANCHO, 12)
	_efecto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_efecto)


## Mueve la aguja al peso (con un pequeño rebote) y explica la zona.
func poner(peso: int) -> void:
	if peso == _peso:
		return
	_peso = peso
	_cifra.text = "%d t" % peso
	var destino: float = _x(clampi(peso, MINIMO, MAXIMO))
	var tween := create_tween()
	tween.tween_property(_aguja, "position:x", destino, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	match EjercitoEstrategia.categoria(peso):
		EjercitoEstrategia.Categoria.PERFECTO:
			_efecto.text = "¡31 PERFECTAS! +%d %% DE VIDA" % porcentaje(Constantes.ESTRATEGIA_BONUS_VIDA_31)
			_efecto.add_theme_color_override("font_color", Paleta.ORO_LUZ)
			_cifra.add_theme_color_override("font_color", Paleta.ORO_LUZ)
			var brillo := create_tween()
			brillo.tween_property(_efecto, "scale", Vector2(1.15, 1.15), 0.12)
			brillo.tween_property(_efecto, "scale", Vector2.ONE, 0.2)
		EjercitoEstrategia.Categoria.LIGERO:
			_efecto.text = "LIGERO: +%d %% DE VIDA Y ACTÚAS ANTES EN EMPATES" % porcentaje(Constantes.ESTRATEGIA_VIDA_LIGERO)
			_efecto.add_theme_color_override("font_color", Paleta.ACERO_LUZ)
			_cifra.add_theme_color_override("font_color", Paleta.BLANCO)
		_:
			_efecto.text = "PESADO: %d %% DE VIDA Y EL RIVAL ACTÚA ANTES" % porcentaje(Constantes.ESTRATEGIA_VIDA_PESADO)
			_efecto.add_theme_color_override("font_color", Paleta.MADERA_LUZ)
			_cifra.add_theme_color_override("font_color", Paleta.BLANCO)
	_efecto.pivot_offset = _efecto.size / 2.0


func _x(toneladas: float) -> float:
	return roundf((toneladas - MINIMO) / float(MAXIMO - MINIMO) * ANCHO)


func _zona(desde: float, hasta: float, color: Color) -> void:
	var zona := ColorRect.new()
	zona.color = color
	zona.position = Vector2(_x(desde), 0)
	zona.size = Vector2(_x(hasta) - _x(desde), ALTO_REGLA)
	zona.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(zona)


static func porcentaje(multiplicador: float) -> int:
	return roundi((multiplicador - 1.0) * 100.0)
