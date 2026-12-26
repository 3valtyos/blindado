class_name MandoTanque
extends RefCounted
# Lo que quiere hacer el tanque en este instante. Lo rellena quien lo pilota
# (ControlJugador con teclado y ratón, o BotCombate) y el Tanque solo lo lee:
# así el tanque no sabe si lo lleva una persona o un bot.

## Hacia dónde moverse, en el mundo (y = 0). Largo entre 0 y 1.
var direccion: Vector3 = Vector3.ZERO
## Punto del mundo al que apunta la torreta. Si apuntando es false, la torreta
## mira hacia donde va el casco.
var apuntar_a: Vector3 = Vector3.ZERO
var apuntando: bool = false
var disparar: bool = false
var turbo: bool = false


func soltar() -> void:
	direccion = Vector3.ZERO
	apuntando = false
	disparar = false
	turbo = false
