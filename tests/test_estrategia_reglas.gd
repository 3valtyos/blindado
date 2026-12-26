extends GutTest
# Bolsa, ejército y tablero del Modo Estrategia.


func test_la_bolsa_tiene_40_tanques_con_el_reparto_del_mus() -> void:
	var bolsa := BolsaEstrategia.new(3)
	assert_eq(bolsa.restantes(), Constantes.TOTAL_PIEZAS_BOLSA)
	var por_nivel: Dictionary = {}
	for tanque in bolsa.repartir(Constantes.TOTAL_PIEZAS_BOLSA):
		por_nivel[tanque.nivel] = por_nivel.get(tanque.nivel, 0) + 1
	for i in Constantes.NIVELES_CANTIDADES.size():
		assert_eq(por_nivel.get(i + 1, 0), Constantes.NIVELES_CANTIDADES[i], "nivel %d" % (i + 1))


func test_cada_tipo_tiene_el_peso_de_su_nivel() -> void:
	for nivel in range(1, 9):
		var tanque := TanqueEstrategia.new(nivel)
		assert_eq(tanque.peso, Constantes.NIVELES_PESOS[nivel - 1])
	assert_eq(TanqueEstrategia.new(1).tipo, "explorador")
	assert_eq(TanqueEstrategia.new(8).tipo, "pesado")
	assert_true(TanqueEstrategia.new(8).es_maestro())
	assert_false(TanqueEstrategia.new(5).es_maestro())


func test_la_misma_semilla_reparte_lo_mismo() -> void:
	var a := BolsaEstrategia.new(7).repartir(5).map(func(t: TanqueEstrategia) -> int: return t.nivel)
	var b := BolsaEstrategia.new(7).repartir(5).map(func(t: TanqueEstrategia) -> int: return t.nivel)
	assert_eq(a, b)


func test_el_taller_cambia_sin_perder_tanques() -> void:
	var bolsa := BolsaEstrategia.new(2)
	var mano := bolsa.repartir(Constantes.ESTRATEGIA_TANQUES_POR_REPARTO)
	var tirados: Array[TanqueEstrategia] = [mano[0], mano[1]]
	var nuevos := bolsa.descartar_y_robar(tirados)
	assert_eq(nuevos.size(), 2)
	assert_eq(bolsa.restantes(), Constantes.TOTAL_PIEZAS_BOLSA - Constantes.ESTRATEGIA_TANQUES_POR_REPARTO)
	for nuevo in nuevos:
		assert_false(tirados.has(nuevo), "no te devuelve lo que acabas de tirar")


func test_peso_y_categoria_del_ejercito() -> void:
	# 10 + 10 + 10 + 1 = 31 exactas
	var perfecto: Array[TanqueEstrategia] = [TanqueEstrategia.new(8), TanqueEstrategia.new(7), TanqueEstrategia.new(6), TanqueEstrategia.new(1)]
	assert_eq(EjercitoEstrategia.peso(perfecto), 31)
	assert_eq(EjercitoEstrategia.categoria(31), EjercitoEstrategia.Categoria.PERFECTO)
	assert_eq(EjercitoEstrategia.categoria(40), EjercitoEstrategia.Categoria.PESADO)
	assert_eq(EjercitoEstrategia.categoria(20), EjercitoEstrategia.Categoria.LIGERO)
	assert_almost_eq(EjercitoEstrategia.multiplicador_vida(31), Constantes.ESTRATEGIA_BONUS_VIDA_31, 0.001)
	assert_almost_eq(EjercitoEstrategia.multiplicador_vida(32), Constantes.ESTRATEGIA_VIDA_PESADO, 0.001)
	assert_almost_eq(EjercitoEstrategia.multiplicador_vida(20), Constantes.ESTRATEGIA_VIDA_LIGERO, 0.001)
	assert_lt(Constantes.ESTRATEGIA_VIDA_PESADO, 1.0, "pasarse de 31 penaliza")
	assert_gt(Constantes.ESTRATEGIA_VIDA_LIGERO, Constantes.ESTRATEGIA_BONUS_VIDA_31, "el ligero compensa sus tanques flojos")
	assert_gt(EjercitoEstrategia.iniciativa(20), EjercitoEstrategia.iniciativa(31))
	assert_gt(EjercitoEstrategia.iniciativa(31), EjercitoEstrategia.iniciativa(40))


func test_solo_se_coloca_en_las_3_filas_propias() -> void:
	assert_true(TableroEstrategia.es_zona_propia(Vector2i(0, 2), 0))
	assert_false(TableroEstrategia.es_zona_propia(Vector2i(0, 3), 0))
	assert_true(TableroEstrategia.es_zona_propia(Vector2i(9, 7), 1))
	assert_false(TableroEstrategia.es_zona_propia(Vector2i(9, 6), 1))
	assert_false(TableroEstrategia.es_zona_propia(Vector2i(10, 0), 0))


func test_colocacion_valida() -> void:
	var t := TanqueEstrategia.new(7)
	var bien: Array[ColocacionEstrategia] = [ColocacionEstrategia.new(t, Vector2i(1, 1), Vector2i(0, 1)), ColocacionEstrategia.new(t, Vector2i(2, 1), Vector2i(1, 0))]
	assert_true(TableroEstrategia.colocacion_valida(bien, 0))
	var repetida: Array[ColocacionEstrategia] = [ColocacionEstrategia.new(t, Vector2i(1, 1), Vector2i(0, 1)), ColocacionEstrategia.new(t, Vector2i(1, 1), Vector2i(0, 1))]
	assert_false(TableroEstrategia.colocacion_valida(repetida, 0), "dos en la misma casilla")
	var fuera: Array[ColocacionEstrategia] = [ColocacionEstrategia.new(t, Vector2i(1, 4), Vector2i(0, 1))]
	assert_false(TableroEstrategia.colocacion_valida(fuera, 0), "en tierra de nadie")
	var torcida: Array[ColocacionEstrategia] = [ColocacionEstrategia.new(t, Vector2i(1, 1), Vector2i(1, 1))]
	assert_false(TableroEstrategia.colocacion_valida(torcida, 0), "mirando en diagonal")
	var cinco: Array[ColocacionEstrategia] = []
	for x in 5:
		cinco.append(ColocacionEstrategia.new(t, Vector2i(x, 0), Vector2i(0, 1)))
	assert_false(TableroEstrategia.colocacion_valida(cinco, 0), "más de 4")
