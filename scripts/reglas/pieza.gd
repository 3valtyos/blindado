class_name Pieza
extends RefCounted
# Una pieza de taller: Nivel y Peso, los dos datos que nunca cambian
# (el "camuflaje del Mus" es sagrado, ver CLAUDE.md). El resto de
# cualidades del tanque se calculan a partir de estos dos valores
# en calculo_tanque.gd.

var nivel: int
var peso: int
var nombre: String
## Clave de Constantes.ALEACIONES, o vacío. Es un efecto para la guerra: no
## toca ni el Nivel ni el Peso.
var aleacion: String = ""


func _init(p_nivel: int = 0, p_peso: int = 0, p_nombre: String = "") -> void:
	nivel = p_nivel
	peso = p_peso
	nombre = p_nombre


func es_maestra() -> bool:
	return nivel == 1 or nivel == 8


func _to_string() -> String:
	var texto := "%s (Nivel %d, %d t)" % [nombre, nivel, peso]
	return texto + (" [%s]" % aleacion if aleacion != "" else "")
