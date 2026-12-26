class_name Integridad
extends RefCounted
# Vida y escudo de un tanque, sin nodos (se testea con GUT y la usarán los
# bots). La vida sale del Blindaje y el escudo del acople (docs/reglamento.md:
# "Escudo: absorbe los primeros 30 de daño", 50 si el acople es de Maestras).

signal escudo_roto
signal destruido

var vida: int
var vida_maxima: int
var escudo: int


func _init(p_vida: int = 0, p_escudo: int = 0) -> void:
	vida = p_vida
	vida_maxima = p_vida
	escudo = p_escudo


## Aplica un impacto y devuelve cuánta vida se ha perdido de verdad (el resto
## lo ha absorbido el escudo).
func recibir(dano: int) -> int:
	if esta_destruido() or dano <= 0:
		return 0
	var absorbido: int = mini(escudo, dano)
	if absorbido > 0:
		escudo -= absorbido
		if escudo == 0:
			escudo_roto.emit()
	var perdida: int = mini(vida, dano - absorbido)
	vida -= perdida
	if vida == 0:
		destruido.emit()
	return perdida


## Recupera vida (la Soldadura del compañero) sin pasar del máximo. Un tanque
## destruido no se repara. Devuelve cuánta vida ha recuperado.
func reparar(cantidad: int) -> int:
	if esta_destruido() or cantidad <= 0:
		return 0
	var recuperada: int = mini(cantidad, vida_maxima - vida)
	vida += recuperada
	return recuperada


func esta_destruido() -> bool:
	return vida <= 0


func fraccion() -> float:
	if vida_maxima <= 0:
		return 0.0
	return float(vida) / float(vida_maxima)
