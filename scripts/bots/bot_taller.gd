class_name BotTaller
extends RefCounted
# Decide qué piezas cambia un bot en el Taller (docs/reglamento.md: bots "que
# elijan piezas en el Taller"). Lógica pura: no usa nodos ni ve las piezas de
# nadie más. Para cada descarte posible (de 0 a 4 piezas) simula robos de las
# piezas que él no tiene y se queda con el que más mejora su tanque, según
# lo que le importa a su perfil (PerfilBot.taller_*).

const BLINDAJE_MAXIMO: float = 160.0  ## dos piezas de Nivel 8.

var perfil: PerfilBot
var _rng := RandomNumberGenerator.new()


func _init(p_perfil: PerfilBot, semilla: int = -1) -> void:
	perfil = p_perfil
	if semilla >= 0:
		_rng.seed = semilla
	else:
		_rng.randomize()


## Lo que vale un tanque para este perfil, entre 0 y 1.
func valorar(piezas: Array[Pieza]) -> float:
	var cualidades := CalculoTanque.calcular(piezas)
	var acoples := cualidades.acoples
	var vida: float = cualidades.blindaje / BLINDAJE_MAXIMO
	var punteria: float = (
		float(cualidades.punteria - Constantes.PUNTERIA_MINIMA)
		/ float(Constantes.PUNTERIA_MAXIMA - Constantes.PUNTERIA_MINIMA)
	)
	var dano: float = float(cualidades.dano_por_disparo) / float(Constantes.PESO_DANO_ALTO)
	var velocidad: float = (
		(cualidades.velocidad - Constantes.VELOCIDAD_LENTA)
		/ (Constantes.VELOCIDAD_RAPIDA_MAXIMA - Constantes.VELOCIDAD_LENTA)
	)
	var extras: float = 0.0
	if acoples.tiene_escudo:
		extras += 0.5 * float(acoples.escudo_cantidad) / float(Constantes.ESCUDO_MAESTRA)
	if acoples.tiene_refrigeracion:
		extras += 0.25
	if acoples.tiene_turbo:
		extras += 0.25
	var total: float = (
		vida * perfil.taller_vida
		+ punteria * perfil.taller_punteria
		+ dano * perfil.taller_dano
		+ velocidad * perfil.taller_velocidad
		+ extras * perfil.taller_acoples
	)
	var pesos: float = (
		perfil.taller_vida + perfil.taller_punteria + perfil.taller_dano
		+ perfil.taller_velocidad + perfil.taller_acoples
	)
	return total / pesos


## Valor medio esperado si descarta esas posiciones (estimado con robos al azar
## de las piezas que no tiene en la mano).
func valor_esperado(piezas: Array[Pieza], posiciones: Array[int]) -> float:
	if posiciones.is_empty():
		return valorar(piezas)
	var desconocidas := _piezas_que_no_ve(piezas)
	var suma: float = 0.0
	for _m in Constantes.BOT_TALLER_MUESTRAS:
		var mano: Array[Pieza] = piezas.duplicate()
		var usadas: Array[int] = []
		for posicion in posiciones:
			var cual: int = _rng.randi_range(0, desconocidas.size() - 1)
			while usadas.has(cual):
				cual = _rng.randi_range(0, desconocidas.size() - 1)
			usadas.append(cual)
			mano[posicion] = desconocidas[cual]
		suma += valorar(mano)
	return suma / Constantes.BOT_TALLER_MUESTRAS


## Las posiciones que cambia (ordenadas). Vacío = se queda como está y cierra.
func decidir(piezas: Array[Pieza]) -> Array[int]:
	var actual: float = valorar(piezas)
	var mejor: Array[int] = []
	var mejor_valor: float = actual + Constantes.BOT_TALLER_MEJORA_MINIMA
	for mascara in range(1, 1 << piezas.size()):
		var posiciones: Array[int] = []
		for i in piezas.size():
			if mascara & (1 << i):
				posiciones.append(i)
		var valor := valor_esperado(piezas, posiciones)
		if valor > mejor_valor:
			mejor_valor = valor
			mejor = posiciones
	return mejor


## La bolsa completa menos su mano: lo único que sabe de lo que puede salir.
func _piezas_que_no_ve(piezas: Array[Pieza]) -> Array[Pieza]:
	var faltan: Dictionary = {}
	for pieza in piezas:
		faltan[pieza.nivel] = faltan.get(pieza.nivel, 0) + 1
	var resultado: Array[Pieza] = []
	for i in Constantes.NIVELES_NOMBRES.size():
		var nivel: int = i + 1
		var cantidad: int = Constantes.NIVELES_CANTIDADES[i] - faltan.get(nivel, 0)
		for _j in cantidad:
			resultado.append(Pieza.new(nivel, Constantes.NIVELES_PESOS[i], Constantes.NIVELES_NOMBRES[i]))
	return resultado
