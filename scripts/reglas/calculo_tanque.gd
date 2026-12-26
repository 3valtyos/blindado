class_name CalculoTanque
extends RefCounted
# A partir de las 4 piezas de un jugador, calcula las cualidades del tanque
# para el Despliegue y la Guerra. Ver docs/reglamento.md: "Despliegue".


class Cualidades:
	var blindaje: int
	var punteria: int
	var peso: int
	var dano_por_disparo: int
	var velocidad: float
	var acoples: Acoples.Resultado
	## Vida de verdad en la guerra: el Blindaje más lo que den las aleaciones.
	var vida: int
	## Aleaciones activas: nombre -> piezas que la llevan (Aleaciones.activas).
	var aleaciones: Dictionary = {}

	## Cuántas piezas llevan esa aleación activa (0 si no la tiene).
	func aleacion(nombre: String) -> int:
		return aleaciones.get(nombre, 0)


static func calcular(piezas: Array[Pieza]) -> Cualidades:
	assert(piezas.size() == Constantes.PIEZAS_POR_REPARTO, "un tanque se monta con 4 piezas")

	var niveles: Array[int] = []
	var peso_total: int = 0
	for pieza in piezas:
		niveles.append(pieza.nivel)
		peso_total += pieza.peso
	niveles.sort()

	var cualidades := Cualidades.new()
	# Blindaje y Puntería van por Nivel, como el Grande/Chica del Mus: las 2
	# piezas de Nivel más alto / más bajo, no las de más o menos Peso.
	cualidades.blindaje = (niveles[2] + niveles[3]) * Constantes.BLINDAJE_MULTIPLICADOR
	cualidades.punteria = clampi(
		Constantes.PUNTERIA_BASE - (niveles[0] + niveles[1]),
		Constantes.PUNTERIA_MINIMA,
		Constantes.PUNTERIA_MAXIMA
	)
	cualidades.peso = peso_total
	cualidades.dano_por_disparo = _dano_para_peso(peso_total)
	cualidades.velocidad = _velocidad_para_peso(peso_total)
	cualidades.acoples = Acoples.calcular(piezas)
	_aplicar_aleaciones(cualidades, piezas)
	return cualidades


## Lo que las aleaciones cambian en las cualidades (Nivel y Peso, nunca).
static func _aplicar_aleaciones(cualidades: Cualidades, piezas: Array[Pieza]) -> void:
	cualidades.aleaciones = Aleaciones.activas(piezas)
	var plomo: int = cualidades.aleacion("plomo")
	var turbina: int = cualidades.aleacion("turbina")
	var polvora: int = cualidades.aleacion("polvora")
	cualidades.vida = cualidades.blindaje + plomo * Constantes.PLOMO_VIDA_POR_PIEZA
	var factor: float = (1.0 - plomo * Constantes.PLOMO_LENTITUD_POR_PIEZA) * (
		1.0 + turbina * Constantes.TURBINA_VELOCIDAD_POR_PIEZA
	)
	cualidades.velocidad *= maxf(factor, Constantes.VELOCIDAD_FACTOR_MINIMO)
	cualidades.dano_por_disparo = roundi(
		cualidades.dano_por_disparo * (1.0 + polvora * Constantes.POLVORA_DANO_POR_PIEZA)
	)


static func _dano_para_peso(peso: int) -> int:
	if peso == Constantes.PESO_PERFECTO:
		return Constantes.PESO_DANO_PERFECTO
	if Constantes.PESO_VALORES_DANO_ALTO.has(peso):
		return Constantes.PESO_DANO_ALTO
	if peso >= Constantes.PESO_RANGO_DANO_MEDIO_MIN and peso <= Constantes.PESO_RANGO_DANO_MEDIO_MAX:
		return Constantes.PESO_DANO_MEDIO
	return Constantes.PESO_DANO_BAJO


static func _velocidad_para_peso(peso: int) -> float:
	if peso == Constantes.PESO_PERFECTO:
		return Constantes.VELOCIDAD_MEDIA
	if Constantes.PESO_VALORES_DANO_ALTO.has(peso):
		return Constantes.VELOCIDAD_LENTA
	if peso >= Constantes.PESO_RANGO_DANO_MEDIO_MIN and peso <= Constantes.PESO_RANGO_DANO_MEDIO_MAX:
		return Constantes.VELOCIDAD_LENTA
	# Peso < 31: cuanto más cerca de 30 t, más rápida (como el Punto del Mus).
	var distancia: float = absf(Constantes.PESO_REFERENCIA_RAPIDA - peso)
	var distancia_maxima: float = absf(
		Constantes.PESO_REFERENCIA_RAPIDA - Constantes.PESO_MINIMO_POSIBLE
	)
	var cercania: float = clampf(1.0 - distancia / distancia_maxima, 0.0, 1.0)
	return lerpf(Constantes.VELOCIDAD_RAPIDA_MINIMA, Constantes.VELOCIDAD_RAPIDA_MAXIMA, cercania)


## Medio ángulo del cono de dispersión de las balas, en grados. Con la
## puntería máxima la bala va recta (reglamento: "Puntería — Dispersión").
static func dispersion_grados(punteria: int) -> float:
	var puntos_perdidos: int = Constantes.PUNTERIA_MAXIMA - clampi(
		punteria, Constantes.PUNTERIA_MINIMA, Constantes.PUNTERIA_MAXIMA
	)
	return puntos_perdidos * Constantes.DISPERSION_GRADOS_POR_PUNTO


## Para las cartas: qué aporta cada pieza ("punteria", "blindaje" o
## "relleno"), en el mismo orden que el array recibido. Las 2 de Nivel más
## bajo van a la Puntería y las 2 más altas al Blindaje; si su Nivel no ayuda
## a esa cualidad, son relleno.
static func roles(piezas: Array[Pieza]) -> Array[String]:
	var orden: Array[int] = []
	for i in piezas.size():
		orden.append(i)
	orden.sort_custom(func(a: int, b: int) -> bool: return piezas[a].nivel < piezas[b].nivel)
	var resultado: Array[String] = []
	resultado.resize(piezas.size())
	for posicion in orden.size():
		var i: int = orden[posicion]
		var nivel: int = piezas[i].nivel
		if posicion < 2:
			resultado[i] = "punteria" if nivel <= Constantes.ROL_PUNTERIA_NIVEL_MAXIMO else "relleno"
		else:
			resultado[i] = "blindaje" if nivel >= Constantes.ROL_BLINDAJE_NIVEL_MINIMO else "relleno"
	return resultado
