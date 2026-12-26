extends GutTest


func test_casco_segun_blindaje() -> void:
	assert_eq(ModulosTanque.tamano_casco(20), "S")
	assert_eq(ModulosTanque.tamano_casco(Constantes.CASCO_M_BLINDAJE_MINIMO), "M")
	assert_eq(ModulosTanque.tamano_casco(160), "L")


func test_canon_segun_dano() -> void:
	assert_eq(ModulosTanque.grosor_canon(Constantes.PESO_DANO_BAJO), "fino")
	assert_eq(ModulosTanque.grosor_canon(Constantes.PESO_DANO_MEDIO), "medio")
	assert_eq(ModulosTanque.grosor_canon(Constantes.PESO_DANO_PERFECTO), "medio")
	assert_eq(ModulosTanque.grosor_canon(Constantes.PESO_DANO_ALTO), "grueso")


func test_orugas_finas_solo_si_es_rapido() -> void:
	assert_eq(ModulosTanque.tipo_orugas(Constantes.VELOCIDAD_RAPIDA_MAXIMA), "finas")
	assert_eq(ModulosTanque.tipo_orugas(Constantes.VELOCIDAD_MEDIA), "anchas")
	assert_eq(ModulosTanque.tipo_orugas(Constantes.VELOCIDAD_LENTA), "anchas")


func test_todas_las_rutas_existen() -> void:
	var piezas: Array[Pieza] = [Pieza.new(8, 10), Pieza.new(8, 10), Pieza.new(7, 10), Pieza.new(1, 1)]
	var cualidades := CalculoTanque.calcular(piezas)
	for pintura in ["oliva", "arena", "acero"]:
		for equipo in [0, 1]:
			var modulos := ModulosTanque.elegir(cualidades, pintura, equipo)
			for clave in modulos:
				assert_true(ResourceLoader.exists(modulos[clave]), modulos[clave])
