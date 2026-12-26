extends GutTest


func _mano(niveles: Array) -> Array[Pieza]:
	var mano: Array[Pieza] = []
	for nivel: int in niveles:
		mano.append(Pieza.new(nivel, Constantes.NIVELES_PESOS[nivel - 1], Constantes.NIVELES_NOMBRES[nivel - 1]))
	return mano


func _bot(perfil: String = "prudente", semilla: int = 5) -> BotTaller:
	return BotTaller.new(PerfilBot.por_nombre(perfil), semilla)


func test_valorar_queda_entre_0_y_1() -> void:
	for perfil in ["prudente", "agresivo", "apoyo"]:
		var bot := _bot(perfil)
		for niveles in [[1, 1, 1, 1], [8, 8, 8, 8], [8, 8, 1, 1], [2, 4, 5, 6]]:
			assert_between(bot.valorar(_mano(niveles)), 0.0, 1.0, "%s %s" % [perfil, niveles])


func test_con_la_mejor_mano_no_cambia_nada() -> void:
	# dos 8 y dos 1: Blindaje y Puntería máximos, 31 t y dos parejas maestras
	for perfil in ["prudente", "agresivo", "apoyo"]:
		assert_eq(_bot(perfil).decidir(_mano([8, 8, 1, 1])), [] as Array[int], perfil)


func test_con_una_mano_mala_cambia() -> void:
	assert_false(_bot().decidir(_mano([3, 5, 6, 7])).is_empty())


func test_posiciones_validas_y_ordenadas() -> void:
	var bot := _bot("agresivo", 11)
	for niveles in [[2, 4, 5, 6], [8, 7, 1, 4], [1, 1, 1, 1], [3, 3, 6, 2]]:
		var posiciones := bot.decidir(_mano(niveles))
		var ordenadas := posiciones.duplicate()
		ordenadas.sort()
		assert_eq(posiciones, ordenadas)
		for posicion in posiciones:
			assert_between(posicion, 0, 3)
		assert_eq(posiciones.size(), _sin_repetir(posiciones).size())


func test_misma_semilla_misma_decision() -> void:
	var mano := _mano([8, 7, 1, 4])
	assert_eq(_bot("apoyo", 21).decidir(mano), _bot("apoyo", 21).decidir(mano))


func test_solo_cambia_si_espera_mejorar() -> void:
	var bot := _bot("prudente", 3)
	var mano := _mano([8, 7, 1, 4])
	var posiciones := bot.decidir(mano)
	assert_false(posiciones.is_empty())
	assert_gt(bot.valor_esperado(mano, posiciones), bot.valorar(mano))


func test_no_toca_la_mano_al_decidir() -> void:
	var mano := _mano([2, 4, 5, 6])
	_bot().decidir(mano)
	var niveles: Array[int] = []
	for pieza in mano:
		niveles.append(pieza.nivel)
	assert_eq(niveles, [2, 4, 5, 6] as Array[int])


func _sin_repetir(lista: Array[int]) -> Array[int]:
	var resultado: Array[int] = []
	for valor in lista:
		if not resultado.has(valor):
			resultado.append(valor)
	return resultado
