extends GutTest


func test_tiene_40_piezas_al_crearse() -> void:
	var bolsa := Bolsa.new(1)
	assert_eq(bolsa.piezas_restantes(), Constantes.TOTAL_PIEZAS_BOLSA)


func test_las_cantidades_por_nivel_son_las_del_reglamento() -> void:
	var bolsa := Bolsa.new(1)
	var repartidas: Array[Pieza] = bolsa.repartir(Constantes.TOTAL_PIEZAS_BOLSA)
	var cantidades_por_nivel: Dictionary = {}
	for pieza in repartidas:
		cantidades_por_nivel[pieza.nivel] = cantidades_por_nivel.get(pieza.nivel, 0) + 1
	for i in Constantes.NIVELES_CANTIDADES.size():
		var nivel: int = i + 1
		assert_eq(
			cantidades_por_nivel.get(nivel, 0),
			Constantes.NIVELES_CANTIDADES[i],
			"nivel %d" % nivel
		)


func test_repartir_reduce_las_piezas_restantes() -> void:
	var bolsa := Bolsa.new(1)
	var repartidas: Array[Pieza] = bolsa.repartir(Constantes.PIEZAS_POR_REPARTO)
	assert_eq(repartidas.size(), Constantes.PIEZAS_POR_REPARTO)
	assert_eq(bolsa.piezas_restantes(), Constantes.TOTAL_PIEZAS_BOLSA - Constantes.PIEZAS_POR_REPARTO)


func test_no_reparte_la_misma_pieza_dos_veces() -> void:
	var bolsa := Bolsa.new(1)
	var repartidas: Array[Pieza] = bolsa.repartir(Constantes.TOTAL_PIEZAS_BOLSA)
	assert_eq(repartidas.size(), Constantes.TOTAL_PIEZAS_BOLSA)
	for pieza in repartidas:
		var veces: int = 0
		for otra in repartidas:
			if otra == pieza:
				veces += 1
		assert_eq(veces, 1)


func test_devolver_aumenta_las_piezas_restantes() -> void:
	var bolsa := Bolsa.new(1)
	var repartidas: Array[Pieza] = bolsa.repartir(Constantes.PIEZAS_POR_REPARTO)
	bolsa.devolver(repartidas)
	assert_eq(bolsa.piezas_restantes(), Constantes.TOTAL_PIEZAS_BOLSA)


func test_la_misma_semilla_reparte_siempre_igual() -> void:
	var bolsa_a := Bolsa.new(42)
	var bolsa_b := Bolsa.new(42)
	var reparto_a: Array[Pieza] = bolsa_a.repartir(Constantes.PIEZAS_POR_REPARTO)
	var reparto_b: Array[Pieza] = bolsa_b.repartir(Constantes.PIEZAS_POR_REPARTO)
	for i in reparto_a.size():
		assert_eq(reparto_a[i].nivel, reparto_b[i].nivel)
		assert_eq(reparto_a[i].peso, reparto_b[i].peso)


func test_descartar_y_robar_devuelve_tantas_piezas_como_se_descartan() -> void:
	var bolsa := Bolsa.new(1)
	var mano: Array[Pieza] = bolsa.repartir(Constantes.PIEZAS_POR_REPARTO)
	var a_descartar: Array[Pieza] = [mano[0], mano[2]]
	var nuevas: Array[Pieza] = bolsa.descartar_y_robar(a_descartar)
	assert_eq(nuevas.size(), a_descartar.size())


func test_descartar_y_robar_no_cambia_el_total_de_la_bolsa() -> void:
	var bolsa := Bolsa.new(1)
	var mano: Array[Pieza] = bolsa.repartir(Constantes.PIEZAS_POR_REPARTO)
	var restantes_antes: int = bolsa.piezas_restantes()
	bolsa.descartar_y_robar([mano[0], mano[1]])
	assert_eq(bolsa.piezas_restantes(), restantes_antes)


func test_descartar_y_robar_no_devuelve_la_pieza_recien_descartada() -> void:
	var bolsa := Bolsa.new(1)
	var mano: Array[Pieza] = bolsa.repartir(Constantes.PIEZAS_POR_REPARTO)
	var a_descartar: Array[Pieza] = [mano[0]]
	var nuevas: Array[Pieza] = bolsa.descartar_y_robar(a_descartar)
	assert_false(nuevas.has(mano[0]))


func test_descartar_cero_piezas_no_hace_nada() -> void:
	var bolsa := Bolsa.new(1)
	bolsa.repartir(Constantes.PIEZAS_POR_REPARTO)
	var restantes_antes: int = bolsa.piezas_restantes()
	var nuevas: Array[Pieza] = bolsa.descartar_y_robar([])
	assert_eq(nuevas.size(), 0)
	assert_eq(bolsa.piezas_restantes(), restantes_antes)


func test_semillas_distintas_reparten_en_distinto_orden() -> void:
	var bolsa_a := Bolsa.new(1)
	var bolsa_b := Bolsa.new(2)
	var reparto_a: Array[Pieza] = bolsa_a.repartir(Constantes.TOTAL_PIEZAS_BOLSA)
	var reparto_b: Array[Pieza] = bolsa_b.repartir(Constantes.TOTAL_PIEZAS_BOLSA)
	var algun_nivel_distinto := false
	for i in reparto_a.size():
		if reparto_a[i].nivel != reparto_b[i].nivel:
			algun_nivel_distinto = true
			break
	assert_true(algun_nivel_distinto, "dos semillas distintas no deberían dar el mismo orden")
