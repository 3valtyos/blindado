extends GutTest
# Habilidades, escuadrones y obstáculos del Modo Estrategia.

const ARRIBA := Vector2i(0, 1)
const ABAJO := Vector2i(0, -1)


func _c(nivel: int, casilla: Vector2i, mira: Vector2i) -> ColocacionEstrategia:
	return ColocacionEstrategia.new(TanqueEstrategia.new(nivel), casilla, mira)


func _eventos(batalla: BatallaEstrategia, tipo: String) -> Array:
	return batalla.registro.filter(func(e: Dictionary) -> bool: return e["tipo"] == tipo)


func test_los_mapas_son_simetricos_y_solo_en_tierra_de_nadie() -> void:
	var ultima: int = Constantes.ESTRATEGIA_TABLERO - 1
	for nombre: String in MapaEstrategia.nombres():
		var mapa := MapaEstrategia.new(nombre)
		var casillas := mapa.casillas()
		assert_gt(casillas.size(), 0)
		for casilla: Vector2i in casillas:
			assert_false(TableroEstrategia.es_zona_propia(casilla, 0) or TableroEstrategia.es_zona_propia(casilla, 1), "%s: %s fuera de la tierra de nadie" % [nombre, casilla])
			assert_eq(mapa.tipo(Vector2i(ultima - casilla.x, ultima - casilla.y)), casillas[casilla], "%s: %s sin gemela" % [nombre, casilla])


func test_rocas_y_muros_tapan_los_disparos_y_las_coberturas_no() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(2, 4), "roca")
	mapa.poner(Vector2i(4, 4), "muro")
	mapa.poner(Vector2i(6, 4), "cobertura")
	assert_false(mapa.linea_libre(Vector2i(2, 2), Vector2i(2, 6)))
	assert_false(mapa.linea_libre(Vector2i(4, 2), Vector2i(4, 6)))
	assert_true(mapa.linea_libre(Vector2i(6, 2), Vector2i(6, 6)))
	assert_false(mapa.se_puede_pisar(Vector2i(6, 4)), "la cobertura no se pisa")


func test_la_batalla_no_cambia_el_mapa_original() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(4, 4), "muro")
	var batalla := BatallaEstrategia.new([_c(8, Vector2i(4, 2), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia], mapa)
	batalla.mapa.danar_muro(Vector2i(4, 4), 999)
	assert_eq(mapa.tipo(Vector2i(4, 4)), "muro")


func test_los_muros_se_rompen_a_tiros() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(4, 4), "muro")
	var batalla := BatallaEstrategia.new([_c(8, Vector2i(4, 3), ARRIBA)] as Array[ColocacionEstrategia], [_c(7, Vector2i(4, 5), ABAJO)] as Array[ColocacionEstrategia], mapa)
	assert_true(batalla.objetivos(0).is_empty(), "el muro tapa")
	assert_true(batalla.objetos(0).has(Vector2i(4, 4)))
	var golpes: int = ceili(float(Constantes.ESTRATEGIA_MURO_VIDA) / Constantes.ESTRATEGIA_TIPOS[7]["dano"])
	for _i in golpes:
		batalla.disparar_objeto(0, Vector2i(4, 4))
		batalla.terminar_fase()
		batalla.terminar_fase()
	assert_eq(batalla.mapa.tipo(Vector2i(4, 4)), "")
	assert_eq(_eventos(batalla, "roto").size(), 1)


func test_un_bidon_explota_en_cadena_y_hiere_a_todos_alrededor() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(4, 4), "bidon")
	mapa.poner(Vector2i(5, 5), "bidon")
	# un aliado pegado al primero y un enemigo pegado al segundo (en diagonal)
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(4, 1), ARRIBA), _c(8, Vector2i(3, 4), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(6, 6), ABAJO)] as Array[ColocacionEstrategia], mapa)
	var previsto := batalla.prever_objeto(0, Vector2i(4, 4))
	assert_eq(previsto[1], Constantes.ESTRATEGIA_BIDON_DANO, "también a los tuyos")
	assert_eq(previsto[2], Constantes.ESTRATEGIA_BIDON_DANO)
	var vida := batalla.unidades[2].vida
	assert_true(batalla.disparar_objeto(0, Vector2i(4, 4)))
	assert_eq(_eventos(batalla, "bidon").size(), 2, "en cadena")
	assert_eq(batalla.unidades[2].vida, vida - Constantes.ESTRATEGIA_BIDON_DANO)
	assert_eq(batalla.mapa.tipo(Vector2i(5, 5)), "")


func test_el_lanzaminas_siembra_y_las_minas_paran_y_hieren() -> void:
	var batalla := BatallaEstrategia.new([_c(2, Vector2i(3, 2), ARRIBA)] as Array[ColocacionEstrategia], [_c(1, Vector2i(3, 7), ABAJO)] as Array[ColocacionEstrategia], null, 1)
	assert_eq(batalla.minas.size(), Constantes.ESTRATEGIA_MINAS)
	assert_true(batalla.minas.has(Vector2i(3, 4)))
	var vida := batalla.unidades[1].vida
	assert_true(batalla.mover(1, Vector2i(3, 3)), "el rival no ve las minas")
	assert_eq(batalla.unidades[1].casilla, Vector2i(3, 4), "se para en la mina")
	assert_eq(batalla.unidades[1].vida, maxi(0, vida - Constantes.ESTRATEGIA_MINA_DANO))


func test_el_francotirador_dispara_en_linea_y_una_fase_si_y_otra_no() -> void:
	var batalla := BatallaEstrategia.new([_c(3, Vector2i(3, 2), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(3, 7), ABAJO), _c(7, Vector2i(5, 6), ABAJO)] as Array[ColocacionEstrategia])
	var ids := batalla.objetivos(0).map(func(u: BatallaEstrategia.Unidad) -> int: return u.id)
	assert_eq(ids, [1], "solo en línea recta")
	batalla.disparar(0, 1)
	batalla.terminar_fase()
	batalla.terminar_fase()
	assert_false(batalla.puede_disparar(0), "recargando")
	assert_true(batalla.unidades[0].recargando)
	batalla.terminar_fase()
	batalla.terminar_fase()
	assert_true(batalla.puede_disparar(0))


func test_el_francotirador_no_dispara_a_un_pegado() -> void:
	var batalla := BatallaEstrategia.new([_c(3, Vector2i(3, 4), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(3, 5), ABAJO)] as Array[ColocacionEstrategia])
	assert_true(batalla.objetivos(0).is_empty())


func test_el_ingeniero_repara_a_los_pegados_al_empezar_su_fase() -> void:
	var batalla := BatallaEstrategia.new([_c(4, Vector2i(3, 1), ARRIBA), _c(7, Vector2i(4, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia])
	batalla.unidades[1].vida -= 30
	batalla.terminar_fase()
	batalla.terminar_fase()
	assert_eq(batalla.unidades[1].vida, batalla.unidades[1].vida_maxima - 30 + Constantes.ESTRATEGIA_INGENIERO_REPARA)
	assert_eq(_eventos(batalla, "reparar").size(), 1)


func test_el_cazacarros_solo_dispara_hacia_delante() -> void:
	var batalla := BatallaEstrategia.new([_c(6, Vector2i(3, 4), Vector2i(1, 0))] as Array[ColocacionEstrategia], [_c(8, Vector2i(3, 6), ABAJO), _c(7, Vector2i(6, 4), ABAJO)] as Array[ColocacionEstrategia])
	var ids := batalla.objetivos(0).map(func(u: BatallaEstrategia.Unidad) -> int: return u.id)
	assert_eq(ids, [2])


func test_el_mortero_no_dispara_de_cerca_y_salpica_a_los_vecinos() -> void:
	var batalla := BatallaEstrategia.new([_c(5, Vector2i(3, 2), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(3, 3), ABAJO), _c(7, Vector2i(3, 6), ABAJO), _c(7, Vector2i(4, 6), ABAJO)] as Array[ColocacionEstrategia])
	var ids := batalla.objetivos(0).map(func(u: BatallaEstrategia.Unidad) -> int: return u.id)
	assert_false(ids.has(1), "demasiado cerca")
	var previsto := batalla.prever(0, 2)
	assert_eq(previsto.size(), 2, "salpica al vecino")
	assert_eq(previsto[3], roundi(Constantes.ESTRATEGIA_TIPOS[4]["dano"] * Constantes.ESTRATEGIA_MORTERO_VECINAS))


func test_en_una_ruina_se_recibe_la_mitad() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(3, 5), "ruina")
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(3, 2), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(3, 5), ABAJO)] as Array[ColocacionEstrategia], mapa)
	assert_eq(batalla.prever(0, 1)[1], roundi(15 * Constantes.ESTRATEGIA_DANO_FRENTE * Constantes.ESTRATEGIA_RUINA_DANO))


func test_escuadrones() -> void:
	# pareja de Medios, trío de Morteros: mismos tipos vecinos
	var pareja: Array[ColocacionEstrategia] = [_c(7, Vector2i(0, 0), ARRIBA), _c(7, Vector2i(1, 0), ARRIBA), _c(5, Vector2i(5, 0), ARRIBA), _c(5, Vector2i(7, 0), ARRIBA)]
	var bonus := EscuadronesEstrategia.calcular(pareja)
	assert_almost_eq(bonus[0]["dano"], Constantes.ESTRATEGIA_PAREJA_DANO, 0.001)
	assert_almost_eq(bonus[2]["dano"], 0.0, 0.001, "los Morteros no son vecinos")
	assert_false(bonus[-1])
	var trio: Array[ColocacionEstrategia] = [_c(5, Vector2i(0, 0), ARRIBA), _c(5, Vector2i(1, 0), ARRIBA), _c(5, Vector2i(1, 1), ARRIBA)]
	bonus = EscuadronesEstrategia.calcular(trio)
	assert_almost_eq(bonus[2]["vida"], Constantes.ESTRATEGIA_TRIO_VIDA, 0.001, "en L también vale")
	var maestros: Array[ColocacionEstrategia] = [_c(8, Vector2i(0, 0), ARRIBA), _c(8, Vector2i(0, 1), ARRIBA), _c(7, Vector2i(4, 0), ARRIBA), _c(7, Vector2i(5, 0), ARRIBA)]
	bonus = EscuadronesEstrategia.calcular(maestros)
	assert_almost_eq(bonus[0]["dano"], Constantes.ESTRATEGIA_PAREJA_DANO * Constantes.ESTRATEGIA_MAESTROS_MULTIPLICA, 0.001)
	assert_true(bonus[-1], "dos parejas: Duples")
	# con Duples su fase va primero aunque el rival sea más ligero
	var batalla := BatallaEstrategia.new(maestros, [_c(1, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia], null, 1)
	assert_eq(batalla.primero, 0)


func test_el_ingeniero_tambien_se_repara_a_si_mismo() -> void:
	var batalla := BatallaEstrategia.new([_c(4, Vector2i(3, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia])
	batalla.unidades[0].vida -= 30
	batalla.terminar_fase()
	batalla.terminar_fase()
	assert_eq(batalla.unidades[0].vida, batalla.unidades[0].vida_maxima - 30 + Constantes.ESTRATEGIA_INGENIERO_REPARA)


func test_se_puede_deshacer_el_movimiento_antes_de_disparar() -> void:
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(3, 1), ARRIBA), _c(7, Vector2i(6, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia])
	assert_false(batalla.puede_deshacer(0), "sin moverse no hay nada que deshacer")
	assert_true(batalla.mover(0, Vector2i(3, 3)))
	assert_true(batalla.puede_deshacer(0))
	assert_true(batalla.deshacer(0))
	assert_eq(batalla.unidades[0].casilla, Vector2i(3, 1))
	assert_eq(batalla.unidades[0].mira, ARRIBA)
	assert_true(batalla.puede_mover(0), "vuelve a poder moverse")
	assert_eq(_eventos(batalla, "deshacer").size(), 1)


func test_no_se_deshace_tras_terminar_ni_si_otro_ocupa_la_casilla() -> void:
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(3, 1), ARRIBA), _c(7, Vector2i(6, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia])
	batalla.mover(0, Vector2i(3, 3))
	batalla.mover(1, Vector2i(3, 1))
	assert_false(batalla.puede_deshacer(0), "su casilla ya está ocupada")
	var otra := BatallaEstrategia.new([_c(7, Vector2i(3, 1), ARRIBA), _c(7, Vector2i(6, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia])
	otra.mover(0, Vector2i(3, 3))
	otra.terminar(0)
	assert_false(otra.puede_deshacer(0))


func test_la_rampa_se_salta_sin_gastar_mas() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(3, 2), "rampa")
	# un Pesado se mueve 3: con la rampa delante llega 1 casilla más lejos
	var batalla := BatallaEstrategia.new([_c(8, Vector2i(3, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia], mapa)
	var alcance := batalla.alcance(0)
	assert_false(alcance.has(Vector2i(3, 2)), "no se para en la rampa")
	assert_eq(alcance[Vector2i(3, 3)], 1, "cae detrás gastando solo 1")
	assert_true(alcance.has(Vector2i(3, 5)))
	assert_true(batalla.mover(0, Vector2i(3, 3)))
	assert_eq(batalla.unidades[0].mira, ARRIBA, "mira hacia donde saltó")


func test_un_bloque_empujado_se_mueve_y_tapa() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(3, 3), "bloque")
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(3, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia], mapa)
	assert_true(batalla.objetos(0).has(Vector2i(3, 3)))
	assert_eq(batalla.prever_objeto(0, Vector2i(3, 3))["bloque"], Vector2i(3, 4))
	assert_true(batalla.disparar_objeto(0, Vector2i(3, 3)))
	assert_eq(batalla.mapa.tipo(Vector2i(3, 4)), "bloque")
	assert_eq(batalla.mapa.tipo(Vector2i(3, 3)), "")
	assert_false(batalla.mapa.linea_libre(Vector2i(3, 3), Vector2i(3, 6)), "el bloque tapa los disparos")


func test_un_bloque_contra_un_tanque_le_hace_dano() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(3, 3), "bloque")
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(3, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(3, 4), ABAJO)] as Array[ColocacionEstrategia], mapa)
	var vida: int = batalla.unidades[1].vida
	assert_eq(batalla.prever_objeto(0, Vector2i(3, 3))[1], Constantes.ESTRATEGIA_BLOQUE_CHOQUE)
	batalla.disparar_objeto(0, Vector2i(3, 3))
	assert_eq(batalla.unidades[1].vida, vida - Constantes.ESTRATEGIA_BLOQUE_CHOQUE)
	assert_eq(batalla.mapa.tipo(Vector2i(3, 3)), "bloque", "choca y no se mueve")


func test_el_mortero_no_empuja_bloques() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(3, 5), "bloque")
	var batalla := BatallaEstrategia.new([_c(5, Vector2i(3, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia], mapa)
	assert_false(batalla.objetos(0).has(Vector2i(3, 5)))
