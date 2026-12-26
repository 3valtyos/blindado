extends GutTest
# La batalla por turnos del Modo Estrategia: fases, mover, disparar, terminar.
# Niveles: 1 Explorador, 2 Lanzaminas, 3 Francotirador, 4 Ingeniero,
# 5 Mortero, 6 Cazacarros, 7 Medio, 8 Pesado.

const ARRIBA := Vector2i(0, 1)  ## hacia el lado 1
const ABAJO := Vector2i(0, -1)  ## hacia el lado 0


func _c(nivel: int, casilla: Vector2i, mira: Vector2i) -> ColocacionEstrategia:
	return ColocacionEstrategia.new(TanqueEstrategia.new(nivel), casilla, mira)


func _batalla(a: Array[ColocacionEstrategia], b: Array[ColocacionEstrategia], mapa: MapaEstrategia = null) -> BatallaEstrategia:
	return BatallaEstrategia.new(a, b, mapa)


func test_lado_del_impacto() -> void:
	# herido en (3,3) mirando hacia +y
	assert_eq(FuegoEstrategia.lado_del_impacto(Vector2i(3, 3), ARRIBA, Vector2i(3, 6)), "frente")
	assert_eq(FuegoEstrategia.lado_del_impacto(Vector2i(3, 3), ARRIBA, Vector2i(3, 1)), "espalda")
	assert_eq(FuegoEstrategia.lado_del_impacto(Vector2i(3, 3), ARRIBA, Vector2i(5, 3)), "lado")
	# diagonal exacta: el más favorable para el herido
	assert_eq(FuegoEstrategia.lado_del_impacto(Vector2i(3, 3), ARRIBA, Vector2i(4, 4)), "frente")
	assert_eq(FuegoEstrategia.lado_del_impacto(Vector2i(3, 3), ARRIBA, Vector2i(4, 2)), "lado")


func test_por_fases_primero_un_lado_y_luego_el_otro() -> void:
	var batalla := _batalla([_c(7, Vector2i(2, 1), ARRIBA), _c(7, Vector2i(5, 1), ARRIBA)], [_c(7, Vector2i(2, 8), ABAJO)])
	assert_eq(batalla.fase, 0)
	assert_eq(batalla.turno, 1)
	assert_false(batalla.puede_mover(2), "el rival espera su fase")
	batalla.terminar(0)
	assert_eq(batalla.fase, 0, "aún queda un tanque")
	batalla.terminar(1)
	assert_eq(batalla.fase, 1, "todos terminados: le toca al rival")
	assert_true(batalla.puede_mover(2))
	batalla.terminar_fase()
	assert_eq(batalla.fase, 0)
	assert_eq(batalla.turno, 2)


func test_empieza_el_ejercito_con_mas_iniciativa_y_si_no_el_que_toca() -> void:
	# ligero (un Explorador) contra 31 exactas: empieza el ligero
	var exactas: Array[ColocacionEstrategia] = [_c(8, Vector2i(0, 9), ABAJO), _c(7, Vector2i(1, 9), ABAJO), _c(6, Vector2i(2, 9), ABAJO), _c(1, Vector2i(3, 9), ABAJO)]
	assert_eq(_batalla([_c(1, Vector2i(0, 0), ARRIBA)], exactas).primero, 0)
	var iguales := BatallaEstrategia.new([_c(7, Vector2i(0, 0), ARRIBA)] as Array[ColocacionEstrategia], [_c(7, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia], null, 1)
	assert_eq(iguales.primero, 1, "misma iniciativa: empieza el que diga la ronda")
	assert_eq(iguales.fase, 1)


func test_quien_tiene_mas_iniciativa_elige_empezar_o_ceder() -> void:
	var ligero: Array[ColocacionEstrategia] = [_c(1, Vector2i(0, 0), ARRIBA)]
	var exactas: Array[ColocacionEstrategia] = [_c(8, Vector2i(0, 9), ABAJO), _c(7, Vector2i(1, 9), ABAJO), _c(6, Vector2i(2, 9), ABAJO), _c(1, Vector2i(3, 9), ABAJO)]
	assert_eq(BatallaEstrategia.quien_elige(ligero, exactas), 0)
	assert_eq(BatallaEstrategia.quien_elige(exactas, ligero), 1)
	var iguales: Array[ColocacionEstrategia] = [_c(7, Vector2i(0, 9), ABAJO)]
	assert_eq(BatallaEstrategia.quien_elige([_c(7, Vector2i(0, 0), ARRIBA)] as Array[ColocacionEstrategia], iguales), -1)
	var cede := BatallaEstrategia.new(ligero, exactas, null, 0, true)
	assert_eq(cede.primero, 1, "el ligero cede: empieza el otro")
	assert_eq(cede.fase, 1)
	var empata := BatallaEstrategia.new([_c(7, Vector2i(0, 0), ARRIBA)] as Array[ColocacionEstrategia], iguales, null, 0, true)
	assert_eq(empata.primero, 0, "si empatan nadie elige: ceder no cuenta")


func test_mover_llega_hasta_velocidad_mas_dos_y_mira_al_ultimo_paso() -> void:
	var batalla := _batalla([_c(7, Vector2i(4, 1), ARRIBA)], [_c(7, Vector2i(4, 9), ABAJO)])
	var movimiento: int = Constantes.ESTRATEGIA_TIPOS[6]["velocidad"] + Constantes.ESTRATEGIA_MOVIMIENTO_EXTRA
	var alcance := batalla.alcance(0)
	assert_true(alcance.has(Vector2i(4 + movimiento, 1)) or movimiento + 4 > 9)
	assert_true(alcance.has(Vector2i(4, 1 + movimiento)))
	assert_false(alcance.has(Vector2i(4, 2 + movimiento)))
	assert_false(alcance.has(Vector2i(4, 1)), "no es moverse")
	assert_true(batalla.mover(0, Vector2i(5, 2)))
	var mira := batalla.unidades[0].mira
	assert_true(mira == Vector2i(1, 0) or mira == Vector2i(0, 1))
	assert_eq(batalla.unidades[0].casilla, Vector2i(5, 2))
	assert_false(batalla.puede_mover(0), "una vez por turno")
	assert_true(batalla.puede_disparar(0), "pero aún puede disparar")


func test_se_pasa_entre_aliados_pero_no_entre_enemigos() -> void:
	# pasillo de una casilla: el Explorador (5 casillas) entre dos aliados
	var batalla := _batalla([_c(1, Vector2i(0, 0), ARRIBA), _c(7, Vector2i(0, 1), ARRIBA)], [_c(7, Vector2i(0, 4), ABAJO)])
	var alcance := batalla.alcance(0)
	assert_false(alcance.has(Vector2i(0, 1)), "no para encima de un aliado")
	assert_true(alcance.has(Vector2i(0, 2)), "pero pasa a través")
	assert_false(alcance.has(Vector2i(0, 4)))
	assert_eq(batalla.camino(0, Vector2i(0, 3)), [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3)] as Array[Vector2i])


func test_el_barro_cuesta_el_doble() -> void:
	var mapa := MapaEstrategia.new()
	for x in 10:
		mapa.poner(Vector2i(x, 3), "barro")
	# Pesado: velocidad 1 + 2 = 3; al barro (2) y una más (1) = 3
	var batalla := _batalla([_c(8, Vector2i(4, 2), ARRIBA)], [_c(7, Vector2i(4, 9), ABAJO)], mapa)
	var alcance := batalla.alcance(0)
	assert_eq(alcance.get(Vector2i(4, 3)), 2)
	assert_true(alcance.has(Vector2i(4, 4)))
	assert_false(alcance.has(Vector2i(4, 5)))


func test_un_disparo_de_frente_hace_la_mitad_y_se_preve_exacto() -> void:
	var batalla := _batalla([_c(7, Vector2i(3, 2), ARRIBA)], [_c(7, Vector2i(3, 5), ABAJO)])
	var previsto := batalla.prever(0, 1)
	assert_eq(previsto[1], roundi(15 * Constantes.ESTRATEGIA_DANO_FRENTE))
	var vida := batalla.unidades[1].vida
	assert_true(batalla.disparar(0, 1))
	assert_eq(batalla.unidades[1].vida, vida - previsto[1])
	assert_false(batalla.puede_disparar(0), "una vez por turno")


func test_por_la_espalda_hace_el_doble_y_el_explorador_mas() -> void:
	# el Pesado rival mira hacia arriba (le dan por detrás desde abajo)
	var batalla := _batalla([_c(7, Vector2i(3, 4), ARRIBA), _c(1, Vector2i(4, 4), ARRIBA)], [_c(8, Vector2i(4, 6), ARRIBA)])
	assert_eq(batalla.prever(0, 2)[2], roundi(15 * Constantes.ESTRATEGIA_DANO_ESPALDA))
	var esperado := roundi(TanqueEstrategia.new(1).datos()["dano"] * Constantes.ESTRATEGIA_DANO_ESPALDA * Constantes.ESTRATEGIA_EXPLORADOR_ESPALDA)
	assert_eq(batalla.prever(1, 2)[2], esperado)


func test_la_cobertura_protege_solo_desde_su_lado() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(4, 5), "cobertura")
	# rival en (4,6) con la cobertura delante (hacia abajo); le miran de lado
	var batalla := _batalla([_c(7, Vector2i(4, 3), ARRIBA), _c(7, Vector2i(1, 6), ARRIBA)], [_c(8, Vector2i(4, 6), Vector2i(1, 0))], mapa)
	assert_eq(batalla.prever(0, 2)[2], roundi(15 * Constantes.ESTRATEGIA_DANO_LADO * Constantes.ESTRATEGIA_COBERTURA_DANO), "desde abajo, tapado")
	assert_eq(batalla.prever(1, 2)[2], roundi(15 * Constantes.ESTRATEGIA_DANO_ESPALDA), "desde el lado contrario, no")


func test_el_pesado_provoca() -> void:
	var batalla := _batalla([_c(7, Vector2i(3, 4), ARRIBA)], [_c(1, Vector2i(3, 6), ABAJO), _c(8, Vector2i(4, 5), ABAJO)])
	var objetivos := batalla.objetivos(0)
	assert_eq(objetivos.size(), 1)
	assert_eq(objetivos[0].id, 2)
	assert_false(batalla.disparar(0, 1), "no deja disparar al Explorador")


func test_gana_quien_deja_al_rival_sin_tanques() -> void:
	var batalla := _batalla([_c(8, Vector2i(3, 4), ARRIBA)], [_c(1, Vector2i(3, 5), Vector2i(1, 0))])
	batalla.unidades[1].vida = 5
	batalla.disparar(0, 1)
	assert_eq(batalla.ganador, 0)
	assert_false(batalla.puede_mover(0), "acabada, ya no se juega")


func test_por_tiempo_gana_quien_tiene_mas_vida() -> void:
	var batalla := _batalla([_c(8, Vector2i(0, 0), ARRIBA)], [_c(1, Vector2i(9, 9), ABAJO)])
	for _i in Constantes.ESTRATEGIA_TURNOS_MAXIMOS * 2:
		batalla.terminar_fase()
	assert_eq(batalla.turno, Constantes.ESTRATEGIA_TURNOS_MAXIMOS)
	assert_eq(batalla.ganador, 0)


func test_el_peso_del_ejercito_cambia_la_vida() -> void:
	var a: Array[ColocacionEstrategia] = [_c(8, Vector2i(0, 0), ARRIBA), _c(7, Vector2i(1, 0), ARRIBA), _c(6, Vector2i(2, 0), ARRIBA), _c(1, Vector2i(3, 0), ARRIBA)]
	var batalla := _batalla(a, [_c(8, Vector2i(0, 9), ABAJO)])
	var vida_pesado: int = Constantes.ESTRATEGIA_TIPOS[7]["vida"]
	assert_eq(batalla.unidades[0].vida, roundi(vida_pesado * Constantes.ESTRATEGIA_BONUS_VIDA_31), "31 exactas")
	assert_eq(batalla.unidades[4].vida, roundi(vida_pesado * Constantes.ESTRATEGIA_VIDA_LIGERO), "un Pesado solo pesa 10: ligero")


func test_el_bot_sin_azar_y_siempre_termina() -> void:
	var bolsa := BolsaEstrategia.new(11)
	var bot := BotBatallaEstrategia.new()
	for partida in 12:
		var mano_a := bolsa.repartir(4)
		var mano_b := bolsa.repartir(4)
		var a: Array[ColocacionEstrategia] = []
		var b: Array[ColocacionEstrategia] = []
		for i in 4:
			a.append(ColocacionEstrategia.new(mano_a[i], Vector2i(i * 3, i % 3), ARRIBA))
			b.append(ColocacionEstrategia.new(mano_b[i], Vector2i(9 - i * 3, 9 - (i % 2)), ABAJO))
		var mapa := MapaEstrategia.new(MapaEstrategia.nombres()[partida % MapaEstrategia.nombres().size()])
		var una := BatallaEstrategia.new(a, b, mapa)
		var otra := BatallaEstrategia.new(a, b, mapa)
		assert_eq(bot.simular(una), bot.simular(otra), "mismo resultado")
		assert_eq(una.registro, otra.registro, "misma batalla")
		assert_ne(una.ganador, BatallaEstrategia.EN_JUEGO)
		bolsa.devolver(mano_a)
		bolsa.devolver(mano_b)


func test_el_bot_remata_si_puede() -> void:
	# el bot (lado 1) tiene a tiro a un Explorador casi muerto y a un Pesado lleno
	var batalla := BatallaEstrategia.new([_c(1, Vector2i(2, 5), ARRIBA), _c(8, Vector2i(5, 5), ARRIBA)] as Array[ColocacionEstrategia], [_c(7, Vector2i(3, 7), ABAJO)] as Array[ColocacionEstrategia], null, 1)
	batalla.unidades[0].vida = 3
	BotBatallaEstrategia.new().jugar_fase(batalla)
	assert_false(batalla.unidades[0].viva(), "remata al Explorador")
	assert_eq(batalla.fase, 0, "y pasa la fase")
