class_name BarraSegmentos
extends Control
# Barra hecha de segmentos separados por 1 px (calor, cualidades, peso...).
# Se dibuja a mano para que cada segmento caiga en píxeles enteros.

@export var segmentos: int = 10:
	set(valor):
		segmentos = maxi(1, valor)
		_actualizar_tamano()
		queue_redraw()
@export var llenos: float = 0.0:
	set(valor):
		llenos = valor
		queue_redraw()
@export var ancho_segmento: int = 4:
	set(valor):
		ancho_segmento = valor
		_actualizar_tamano()
@export var alto: int = 4:
	set(valor):
		alto = valor
		_actualizar_tamano()
@export var color_lleno: Color = Paleta.ARENA_LUZ:
	set(valor):
		color_lleno = valor
		queue_redraw()
@export var color_vacio: Color = Paleta.CONTORNO:
	set(valor):
		color_vacio = valor
		queue_redraw()
## Segmento (empezando en 0) que se pinta con color_marca, -1 = ninguno.
var marca: int = -1
var color_marca: Color = Paleta.ORO_MEDIO
## Colores por segmento (opcional): si el segmento i tiene color aquí, se usa.
var colores_por_segmento: Dictionary = {}


func _ready() -> void:
	_actualizar_tamano()


func _actualizar_tamano() -> void:
	custom_minimum_size = Vector2(segmentos * (ancho_segmento + 1) - 1, alto)


func _draw() -> void:
	for i in segmentos:
		var rect := Rect2(i * (ancho_segmento + 1), 0, ancho_segmento, alto)
		var color := color_vacio
		if i < floori(llenos):
			color = colores_por_segmento.get(i, color_lleno)
		if i == marca:
			color = color_marca if i >= floori(llenos) else Paleta.ORO_LUZ
		draw_rect(rect, color)
