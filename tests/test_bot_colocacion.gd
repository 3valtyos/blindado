extends GutTest
# El bot que coloca ejércitos en el Modo Estrategia.


func _mano(niveles: Array[int]) -> Array[TanqueEstrategia]:
	var mano: Array[TanqueEstrategia] = []
	for nivel in niveles:
		mano.append(TanqueEstrategia.new(nivel))
	return mano


func test_elige_las_31_si_puede() -> void:
	# 10 + 10 + 10 + 1 = 31; sin el Explorador no hay forma
	var elegidos := BotColocacion.elegir(_mano([8, 7, 6, 1, 5]))
	assert_eq(elegidos.size(), 4)
	assert_eq(EjercitoEstrategia.peso(elegidos), 31)


func test_si_no_hay_31_se_queda_con_el_mas_fuerte() -> void:
	# pesos 10, 10, 10, 4, 5: ninguna combinación suma 31
	var elegidos := BotColocacion.elegir(_mano([8, 8, 7, 2, 3]))
	var niveles := elegidos.map(func(t: TanqueEstrategia) -> int: return t.nivel)
	assert_false(niveles.has(2), "deja en la reserva al Lanzaminas, el más flojo")


func test_coloca_siempre_un_despliegue_valido() -> void:
	var bot := BotColocacion.new(4)
	var bolsa := BolsaEstrategia.new(4)
	for vez in 30:
		var tanques := BotColocacion.elegir(bolsa.repartir(5))
		for lado in 2:
			for estilo: String in ["frente", "azar"]:
				var colocacion := bot.colocar(tanques, lado, estilo)
				assert_eq(colocacion.size(), 4)
				assert_true(TableroEstrategia.colocacion_valida(colocacion, lado), "%s lado %d" % [estilo, lado])
		bolsa = BolsaEstrategia.new(vez)


func test_en_frente_los_de_corto_alcance_van_delante() -> void:
	var bot := BotColocacion.new(1)
	var colocacion := bot.colocar(_mano([8, 5, 7, 1]), 0, "frente")
	for c in colocacion:
		if c.tanque.tipo == "pesado" or c.tanque.tipo == "explorador":
			assert_eq(c.casilla.y, BotColocacion.fila(0, 0))
		if c.tanque.tipo == "mortero":
			assert_eq(c.casilla.y, BotColocacion.fila(0, 2))


func test_completar_pone_los_mas_fuertes_en_casillas_libres_propias() -> void:
	var mano := _mano([1, 2, 8, 7, 3])
	var ya: Array[ColocacionEstrategia] = [ColocacionEstrategia.new(mano[0], Vector2i(3, BotColocacion.fila(0, 0)), TableroEstrategia.mira_inicial(0))]
	var nuevas := BotColocacion.completar(mano, ya, 0)
	assert_eq(nuevas.size(), 3, "hasta llegar a 4")
	var niveles := nuevas.map(func(c: ColocacionEstrategia) -> int: return c.tanque.nivel)
	assert_false(niveles.has(2), "deja fuera al más flojo")
	var casillas: Array[Vector2i] = [ya[0].casilla]
	for nueva in nuevas:
		assert_true(TableroEstrategia.es_zona_propia(nueva.casilla, 0))
		assert_false(nueva.casilla in casillas, "nunca en una casilla ocupada")
		casillas.append(nueva.casilla)
