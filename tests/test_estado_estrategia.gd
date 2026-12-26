extends GutTest
# Rondas, manos y Taller de una partida del Modo Estrategia.


func test_cada_ronda_reparte_5_y_6_al_que_perdio() -> void:
	var estado := EstadoEstrategia.new(1)
	estado.nueva_ronda()
	assert_eq(estado.mano(0).size(), Constantes.ESTRATEGIA_TANQUES_POR_REPARTO)
	assert_eq(estado.mano(1).size(), Constantes.ESTRATEGIA_TANQUES_POR_REPARTO)
	assert_not_null(estado.mapa)
	estado.registrar(0)
	estado.nueva_ronda()
	assert_eq(estado.mano(1).size(), Constantes.ESTRATEGIA_TANQUES_SI_PIERDES, "el que perdió recibe 6")
	assert_eq(estado.mano(0).size(), Constantes.ESTRATEGIA_TANQUES_POR_REPARTO)


func test_al_mejor_de_3() -> void:
	var estado := EstadoEstrategia.new(2)
	estado.registrar(1)
	assert_false(estado.terminada())
	estado.registrar(EstadoEstrategia.EMPATE)
	assert_eq(estado.perdedor_ultima, -1, "en empate nadie recibe 6")
	estado.registrar(1)
	assert_true(estado.terminada())
	assert_eq(estado.ganador_partida(), 1)


func test_el_taller_cambia_en_su_sitio_y_una_vez() -> void:
	var estado := EstadoEstrategia.new(3)
	estado.nueva_ronda()
	var mano := estado.mano(0)
	var descartes: Array[TanqueEstrategia] = [mano[1], mano[3]]
	var nuevos := estado.taller(0, descartes)
	assert_eq(nuevos.size(), 2)
	assert_eq(estado.mano(0)[1], nuevos[0])
	assert_eq(estado.mano(0)[3], nuevos[1])
	assert_eq(estado.mano(0)[0], mano[0])
	assert_false(estado.puede_taller(0))
	assert_true(estado.puede_taller(1))


func test_el_bot_no_cambia_si_ya_tiene_31() -> void:
	var mano: Array[TanqueEstrategia] = [TanqueEstrategia.new(8), TanqueEstrategia.new(7), TanqueEstrategia.new(6), TanqueEstrategia.new(1), TanqueEstrategia.new(2)]
	assert_eq(BotColocacion.descartes_taller(mano).size(), 0)
	var sin_31: Array[TanqueEstrategia] = [TanqueEstrategia.new(8), TanqueEstrategia.new(8), TanqueEstrategia.new(7), TanqueEstrategia.new(2), TanqueEstrategia.new(3)]
	var descartes := BotColocacion.descartes_taller(sin_31)
	assert_eq(descartes.size(), 2)
	assert_true(descartes.has(sin_31[3]), "tira el Lanzaminas")
