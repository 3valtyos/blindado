extends GutTest


func _mano(niveles: Array, aleaciones: Array = []) -> Array[Pieza]:
	var mano: Array[Pieza] = []
	for i in niveles.size():
		var nivel: int = niveles[i]
		var pieza := Pieza.new(nivel, Constantes.NIVELES_PESOS[nivel - 1], Constantes.NIVELES_NOMBRES[nivel - 1])
		pieza.aleacion = aleaciones[i] if i < aleaciones.size() else ""
		mano.append(pieza)
	return mano


func test_contar_acumula_por_nombre() -> void:
	var mano := _mano([1, 2, 3, 4], ["hielo", "hielo", "", "plomo"])
	assert_eq(Aleaciones.contar(mano), {"hielo": 2, "plomo": 1})


func test_con_tres_distintas_solo_actuan_las_dos_con_mas_piezas() -> void:
	var mano := _mano([1, 2, 3, 4], ["radar", "hielo", "hielo", "plomo"])
	var activas := Aleaciones.activas(mano)
	assert_eq(activas.size(), Constantes.ALEACIONES_MAXIMO_DISTINTAS)
	assert_eq(activas.get("hielo"), 2)
	assert_true(activas.has("radar"), "a igualdad, gana la que aparece antes")


func test_no_se_puede_poner_una_tercera_distinta() -> void:
	var mano := _mano([1, 2, 3, 4], ["hielo", "plomo", "", ""])
	assert_false(Aleaciones.puede_recibir(mano, 2, "voltio"))
	assert_true(Aleaciones.puede_recibir(mano, 2, "hielo"))
	assert_false(Aleaciones.puede_recibir(mano, 1, "voltio"), "ni sustituyendo una")


func test_solo_se_sustituye_si_no_quedan_piezas_libres() -> void:
	var con_libre := _mano([1, 2, 3, 4], ["hielo", "plomo", "", ""])
	assert_false(Aleaciones.puede_recibir(con_libre, 1, "hielo"))
	var llena := _mano([1, 2, 3, 4], ["hielo", "plomo", "plomo", "hielo"])
	assert_true(Aleaciones.puede_recibir(llena, 1, "hielo"))


func test_no_se_pone_la_misma_aleacion_que_ya_tiene_la_pieza() -> void:
	var mano := _mano([1, 2, 3, 4], ["hielo"])
	assert_false(Aleaciones.puede_recibir(mano, 0, "hielo"))


func test_aleacion_desconocida_no_vale() -> void:
	assert_false(Aleaciones.puede_recibir(_mano([1, 2, 3, 4]), 0, "inventada"))


func test_ofertas_validas_sin_repetir_y_reproducibles() -> void:
	var mano := _mano([1, 2, 3, 4], ["hielo", "plomo"])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var ofertas := Aleaciones.ofertas(mano, rng)
	assert_eq(ofertas.size(), 2, "solo hay 2 candidatas")
	for nombre in ofertas:
		assert_true(nombre == "hielo" or nombre == "plomo", "con 2 distintas solo se ofrecen esas")
	assert_ne(ofertas[0], ofertas[1])
	var libre := _mano([1, 2, 3, 4])
	assert_eq(Aleaciones.ofertas(libre, rng).size(), Constantes.FORJA_OFERTAS)
	var otra := RandomNumberGenerator.new()
	otra.seed = 3
	assert_eq(Aleaciones.ofertas(mano, otra), ofertas)


func test_radar_no_se_ofrece_si_ya_lo_tienes() -> void:
	var mano := _mano([1, 2, 3, 4], ["radar"])
	var rng := RandomNumberGenerator.new()
	for semilla in 20:
		rng.seed = semilla
		assert_false(Aleaciones.ofertas(mano, rng, 20).has("radar"))


func test_las_aleaciones_no_cambian_nivel_ni_peso() -> void:
	var mano := _mano([1, 8, 8, 1])
	var partida := EstadoPartida.new(1)
	partida.repartir()
	partida.jugadores[0].piezas = mano
	partida.forjar(0, 1, "plomo")
	assert_eq(mano[1].nivel, 8)
	assert_eq(mano[1].peso, 10)
	assert_eq(mano[1].aleacion, "plomo")


func test_plomo_acumula_vida_y_frena() -> void:
	var base := CalculoTanque.calcular(_mano([1, 2, 3, 4]))
	var con := CalculoTanque.calcular(_mano([1, 2, 3, 4], ["plomo", "plomo"]))
	assert_eq(con.vida, base.vida + 2 * Constantes.PLOMO_VIDA_POR_PIEZA)
	assert_eq(con.blindaje, base.blindaje, "el Blindaje sale del Nivel: no cambia")
	assert_almost_eq(con.velocidad, base.velocidad * (1.0 - 2 * Constantes.PLOMO_LENTITUD_POR_PIEZA), 0.001)


func test_plomo_nunca_paraliza() -> void:
	var con := CalculoTanque.calcular(_mano([1, 2, 3, 4], ["plomo", "plomo", "plomo", "plomo"]))
	var base := CalculoTanque.calcular(_mano([1, 2, 3, 4]))
	assert_gte(con.velocidad, base.velocidad * Constantes.VELOCIDAD_FACTOR_MINIMO - 0.001)


func test_polvora_sube_el_dano() -> void:
	var base := CalculoTanque.calcular(_mano([1, 2, 3, 4]))
	var con := CalculoTanque.calcular(_mano([1, 2, 3, 4], ["polvora"]))
	assert_gt(con.dano_por_disparo, base.dano_por_disparo)


func test_la_bolsa_saca_alguna_pieza_con_aleacion() -> void:
	var con_aleacion: int = 0
	for semilla in 5:
		var bolsa := Bolsa.new(semilla)
		for pieza in bolsa.repartir(Constantes.TOTAL_PIEZAS_BOLSA):
			if pieza.aleacion != "":
				con_aleacion += 1
	# 200 piezas a 1 de cada 5: unas 40 (margen amplio)
	assert_between(con_aleacion, 15, 70)
