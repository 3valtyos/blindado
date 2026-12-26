class_name BotForja
extends RefCounted
# Qué aleación elige un bot en la Forja y en qué pieza la pone. Lógica pura.
# Le gustan los tipos de su perfil (PerfilBot.forja) y, como en Balatro,
# acumular: cuantas más piezas llevan ya una aleación, más le apetece.

var perfil: PerfilBot
var _rng := RandomNumberGenerator.new()


func _init(p_perfil: PerfilBot, semilla: int = -1) -> void:
	perfil = p_perfil
	if semilla >= 0:
		_rng.seed = semilla
	else:
		_rng.randomize()


## {"aleacion": String, "posicion": int}; vacío si no puede poner ninguna.
func elegir(piezas: Array[Pieza], ofertas: Array[String]) -> Dictionary:
	var tiene := Aleaciones.contar(piezas)
	var mejor: Dictionary = {}
	var mejor_puntos: float = -INF
	for nombre in ofertas:
		var posiciones := Aleaciones.posiciones_validas(piezas, nombre)
		if posiciones.is_empty():
			continue
		var tipo: String = Constantes.ALEACIONES[nombre]["tipo"]
		var puntos: float = perfil.forja.get(tipo, 1.0)
		puntos += tiene.get(nombre, 0) * Constantes.BOT_FORJA_BONUS_ACUMULAR
		puntos += _rng.randf_range(0.0, 0.2)
		if puntos > mejor_puntos:
			mejor_puntos = puntos
			mejor = {"aleacion": nombre, "posicion": _mejor_posicion(piezas, posiciones, tiene)}
	return mejor


## Prefiere una pieza sin aleación; si no hay, sustituye la que menos acumula.
func _mejor_posicion(piezas: Array[Pieza], posiciones: Array[int], tiene: Dictionary) -> int:
	var mejor: int = posiciones[0]
	var mejor_coste: int = 99
	for posicion in posiciones:
		var actual: String = piezas[posicion].aleacion
		var coste: int = 0 if actual == "" else tiene.get(actual, 0)
		if coste < mejor_coste:
			mejor_coste = coste
			mejor = posicion
	return mejor
