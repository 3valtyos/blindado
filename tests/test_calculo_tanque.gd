extends GutTest


func _piezas(niveles_y_pesos: Array) -> Array[Pieza]:
	var piezas: Array[Pieza] = []
	for par in niveles_y_pesos:
		piezas.append(Pieza.new(par[0], par[1], ""))
	return piezas


func test_blindaje_minimo_con_cuatro_remaches() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[1, 1], [1, 1], [1, 1], [1, 1]]))
	assert_eq(cualidades.blindaje, 20)


func test_blindaje_maximo_con_cuatro_reactores() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[8, 10], [8, 10], [8, 10], [8, 10]]))
	assert_eq(cualidades.blindaje, 160)


func test_punteria_maxima_con_cuatro_remaches() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[1, 1], [1, 1], [1, 1], [1, 1]]))
	assert_eq(cualidades.punteria, Constantes.PUNTERIA_MAXIMA)


func test_punteria_minima_con_cuatro_reactores() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[8, 10], [8, 10], [8, 10], [8, 10]]))
	assert_eq(cualidades.punteria, Constantes.PUNTERIA_MINIMA)


func test_peso_perfecto_31_toneladas() -> void:
	# 10 + 10 + 10 + 1 = 31
	var cualidades := CalculoTanque.calcular(_piezas([[6, 10], [7, 10], [8, 10], [1, 1]]))
	assert_eq(cualidades.peso, 31)
	assert_eq(cualidades.dano_por_disparo, Constantes.PESO_DANO_PERFECTO)
	assert_eq(cualidades.velocidad, Constantes.VELOCIDAD_MEDIA)


func test_peso_32_toneladas_dano_alto_y_lenta() -> void:
	# 10 + 10 + 7 + 5 = 32
	var cualidades := CalculoTanque.calcular(_piezas([[6, 10], [7, 10], [5, 7], [3, 5]]))
	assert_eq(cualidades.peso, 32)
	assert_eq(cualidades.dano_por_disparo, Constantes.PESO_DANO_ALTO)
	assert_eq(cualidades.velocidad, Constantes.VELOCIDAD_LENTA)


func test_peso_40_toneladas_dano_alto_y_lenta() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[8, 10], [8, 10], [8, 10], [8, 10]]))
	assert_eq(cualidades.peso, 40)
	assert_eq(cualidades.dano_por_disparo, Constantes.PESO_DANO_ALTO)
	assert_eq(cualidades.velocidad, Constantes.VELOCIDAD_LENTA)


func test_peso_entre_33_y_37_dano_medio_y_lenta() -> void:
	# 10 + 10 + 10 + 5 = 35
	var cualidades := CalculoTanque.calcular(_piezas([[6, 10], [7, 10], [8, 10], [3, 5]]))
	assert_eq(cualidades.peso, 35)
	assert_eq(cualidades.dano_por_disparo, Constantes.PESO_DANO_MEDIO)
	assert_eq(cualidades.velocidad, Constantes.VELOCIDAD_LENTA)


func test_peso_menor_de_31_dano_bajo() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[1, 1], [1, 1], [1, 1], [1, 1]]))
	assert_eq(cualidades.peso, 4)
	assert_eq(cualidades.dano_por_disparo, Constantes.PESO_DANO_BAJO)


func test_a_30_toneladas_exactas_la_velocidad_es_la_rapida_maxima() -> void:
	# 10 + 10 + 6 + 4 = 30
	var cualidades := CalculoTanque.calcular(_piezas([[6, 10], [7, 10], [4, 6], [2, 4]]))
	assert_eq(cualidades.peso, 30)
	assert_eq(cualidades.velocidad, Constantes.VELOCIDAD_RAPIDA_MAXIMA)


func test_en_el_peso_minimo_posible_la_velocidad_es_la_rapida_minima() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[1, 1], [1, 1], [1, 1], [1, 1]]))
	assert_eq(cualidades.peso, Constantes.PESO_MINIMO_POSIBLE)
	assert_eq(cualidades.velocidad, Constantes.VELOCIDAD_RAPIDA_MINIMA)


func test_cuanto_mas_cerca_de_30_mas_rapida() -> void:
	# 29 t está más cerca de 30 que 16 t: debe ir más rápida.
	var cerca_de_30 := CalculoTanque.calcular(_piezas([[6, 10], [5, 7], [5, 7], [3, 5]]))
	var lejos_de_30 := CalculoTanque.calcular(_piezas([[2, 4], [2, 4], [2, 4], [2, 4]]))
	assert_eq(cerca_de_30.peso, 29)
	assert_eq(lejos_de_30.peso, 16)
	assert_gt(cerca_de_30.velocidad, lejos_de_30.velocidad)


func test_delega_los_acoples() -> void:
	var cualidades := CalculoTanque.calcular(_piezas([[8, 10], [8, 10], [8, 10], [8, 10]]))
	assert_true(cualidades.acoples.tiene_turbo)
	assert_eq(cualidades.acoples.escudo_cantidad, Constantes.ESCUDO_MAESTRA)


func test_con_punteria_maxima_la_bala_va_recta() -> void:
	assert_eq(CalculoTanque.dispersion_grados(Constantes.PUNTERIA_MAXIMA), 0.0)


func test_menos_punteria_abre_el_cono() -> void:
	assert_gt(CalculoTanque.dispersion_grados(1), CalculoTanque.dispersion_grados(5))


func test_roles_de_las_piezas() -> void:
	# Placa 3, Engranaje 4, Reactor 8, Torreta 7 (como en el vídeo de referencia)
	var piezas := _piezas([[3, 5], [4, 6], [8, 10], [7, 10]])
	var roles := CalculoTanque.roles(piezas)
	assert_eq(roles, ["punteria", "relleno", "blindaje", "blindaje"] as Array[String])


func test_roles_con_piezas_bajas_arriba_son_relleno() -> void:
	var piezas := _piezas([[1, 1], [1, 1], [2, 4], [3, 5]])
	var roles := CalculoTanque.roles(piezas)
	assert_eq(roles, ["punteria", "punteria", "relleno", "relleno"] as Array[String])
