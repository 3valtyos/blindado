class_name AbanicoConos
extends RefCounted
# La geometría del abanico de MenuConos: tres sectores de anillo casi pegados
# que se reparten ABANICO grados según su tamaño, abiertos hacia la derecha o
# (si no caben) hacia la izquierda. Solo calcula formas y puntos; dibujar y
# animar es cosa de MenuConos.

const RADIO_DENTRO: float = 15.0
const RADIO_FUERA: float = 78.0
const ABANICO: float = 116.0  ## grados que ocupan los tres juntos
const HUECO: float = 2.5  ## grados entre cono y cono
const SEGMENTOS: int = 7  ## por arco

var centro := Vector2.ZERO
var izquierda: bool = false  ## se abre hacia la izquierda (no cabe a la derecha)
var tam: Array[float] = [1.0, 1.0, 1.0]  ## tamaño de cada cono (1 = normal)
var apertura: Array[float] = [0.0, 0.0, 0.0]  ## 0 cerrado, 1 desplegado


## Los ángulos de cada cono: se reparten el abanico según su tamaño, así
## siempre están casi pegados.
func angulos(i: int) -> Vector2:
	var total: float = tam[0] + tam[1] + tam[2]
	var util: float = ABANICO - 2.0 * HUECO
	var desde: float = -ABANICO / 2.0
	for k in i:
		desde += util * tam[k] / total + HUECO
	var hasta: float = desde + util * tam[i] / total
	return Vector2(desde, hasta)


## La dirección del centro del cono i.
func eje(i: int) -> Vector2:
	var limites := angulos(i)
	var medio: float = deg_to_rad((limites.x + limites.y) / 2.0)
	var direccion := Vector2.RIGHT.rotated(medio)
	return Vector2(-direccion.x, direccion.y) if izquierda else direccion


func radio_fuera(i: int) -> float:
	return RADIO_DENTRO + (RADIO_FUERA - RADIO_DENTRO) * tam[i] * apertura[i]


## El contorno del cono i (un sector de anillo), "mas" píxeles más grande.
func forma(i: int, mas: float) -> PackedVector2Array:
	var puntos := arco(i, radio_fuera(i) + mas)
	var dentro := arco(i, maxf(1.0, RADIO_DENTRO - mas))
	dentro.reverse()
	puntos.append_array(dentro)
	return puntos


func arco(i: int, radio: float) -> PackedVector2Array:
	var limites := angulos(i)
	var puntos := PackedVector2Array()
	for s in SEGMENTOS + 1:
		var angulo := deg_to_rad(lerpf(limites.x, limites.y, float(s) / SEGMENTOS))
		var direccion := Vector2.RIGHT.rotated(angulo)
		if izquierda:
			direccion.x = -direccion.x
		puntos.append((centro + direccion * radio).round())
	return puntos


## El cono bajo "punto", o -1.
func opcion_en(punto: Vector2) -> int:
	for i in 3:
		if Geometry2D.is_point_in_polygon(punto, forma(i, 0.0)):
			return i
	return -1


static func desplazar(puntos: PackedVector2Array, desvio: Vector2) -> PackedVector2Array:
	var otra := PackedVector2Array()
	for punto in puntos:
		otra.append(punto + desvio)
	return otra
