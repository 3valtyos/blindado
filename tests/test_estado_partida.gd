extends GutTest


func _partida() -> EstadoPartida:
	var partida := EstadoPartida.new(7)
	partida.repartir()
	return partida


func test_repartir_da_4_piezas_a_cada_uno_de_los_4_jugadores() -> void:
	var partida := _partida()
	assert_eq(partida.jugadores.size(), 4)
	for jugador in partida.jugadores:
		assert_eq(jugador.piezas.size(), Constantes.PIEZAS_POR_REPARTO)
	assert_eq(partida.bolsa.piezas_restantes(), Constantes.TOTAL_PIEZAS_BOLSA - 16)


func test_dos_tripulaciones_de_dos() -> void:
	var partida := _partida()
	var por_equipo := [0, 0]
	for jugador in partida.jugadores:
		por_equipo[jugador.equipo] += 1
	assert_eq(por_equipo, [2, 2])


func test_los_bots_tienen_perfil_y_tu_no() -> void:
	var partida := _partida()
	var perfiles: Array[String] = []
	for jugador in partida.jugadores:
		perfiles.append(jugador.perfil)
	assert_eq(perfiles[0], "", "el jugador humano no lleva perfil de bot")
	for perfil in perfiles.slice(1):
		assert_true(Constantes.BOT_PERFILES.has(perfil), "perfil conocido: %s" % perfil)


func test_cambiar_sustituye_solo_las_posiciones_pedidas() -> void:
	var partida := _partida()
	var antes: Array[Pieza] = partida.jugadores[0].piezas.duplicate()
	var posiciones: Array[int] = [1, 3]
	var nuevas := partida.cambiar(0, posiciones)
	var despues: Array[Pieza] = partida.jugadores[0].piezas
	assert_eq(nuevas.size(), 2)
	assert_same(despues[0], antes[0])
	assert_same(despues[2], antes[2])
	assert_same(despues[1], nuevas[0])
	assert_same(despues[3], nuevas[1])
	assert_eq(partida.bolsa.piezas_restantes(), Constantes.TOTAL_PIEZAS_BOLSA - 16)


func test_como_maximo_dos_rondas_y_luego_la_escotilla_se_cierra_sola() -> void:
	var partida := _partida()
	var posiciones: Array[int] = [0]
	assert_eq(partida.cambiar(0, posiciones).size(), 1)
	assert_false(partida.jugadores[0].escotilla_cerrada)
	assert_eq(partida.cambiar(0, posiciones).size(), 1)
	assert_true(partida.jugadores[0].escotilla_cerrada)
	assert_eq(partida.cambiar(0, posiciones).size(), 0, "no hay tercera ronda")


func test_cambiar_cero_piezas_no_gasta_ronda() -> void:
	var partida := _partida()
	var ninguna: Array[int] = []
	partida.cambiar(0, ninguna)
	assert_eq(partida.jugadores[0].rondas_taller, 0)


func test_con_la_escotilla_cerrada_no_se_cambia() -> void:
	var partida := _partida()
	partida.cerrar_escotilla(0)
	var posiciones: Array[int] = [0]
	assert_eq(partida.cambiar(0, posiciones).size(), 0)


func test_cerrar_todas_al_acabar_el_tiempo() -> void:
	var partida := _partida()
	assert_false(partida.todos_cerrados())
	partida.cerrar_todas()
	assert_true(partida.todos_cerrados())


func test_peso_total_es_la_suma_de_toneladas() -> void:
	var partida := _partida()
	var suma := 0
	for pieza in partida.jugadores[2].piezas:
		suma += pieza.peso
	assert_eq(partida.peso_total(2), suma)
	assert_eq(partida.cualidades(2).peso, suma)


func test_al_mejor_de_5() -> void:
	var partida := _partida()
	for _i in Constantes.RONDAS_PARA_GANAR - 1:
		partida.registrar_ronda(1)
	assert_eq(partida.ganador_partida(), -1)
	partida.registrar_ronda(0)
	assert_eq(partida.ultimo_perdedor, 1)
	partida.registrar_ronda(1)
	assert_eq(partida.ganador_partida(), 1)
	assert_eq(partida.rondas_jugadas(), Constantes.RONDAS_PARA_GANAR + 1)


func test_en_la_forja_eligen_los_que_pierden() -> void:
	var partida := _partida()
	partida.registrar_ronda(0)
	for i in partida.indices_en_forja():
		assert_eq(partida.jugadores[i].equipo, 1)
	assert_eq(partida.indices_en_forja().size(), 2)


func test_forjar_respeta_el_maximo_de_dos_distintas() -> void:
	var partida := _partida()
	for pieza in partida.jugadores[0].piezas:
		pieza.aleacion = ""
	assert_true(partida.forjar(0, 0, "hielo"))
	assert_true(partida.forjar(0, 1, "plomo"))
	assert_false(partida.forjar(0, 2, "voltio"))
	assert_true(partida.forjar(0, 2, "hielo"))
