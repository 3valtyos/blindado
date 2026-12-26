extends GutTest


func _piezas(niveles: Array) -> Array[Pieza]:
	var piezas: Array[Pieza] = []
	for nivel in niveles:
		piezas.append(Pieza.new(nivel, 0, ""))
	return piezas


func test_sin_piezas_iguales_no_da_ninguna_ventaja() -> void:
	var resultado := Acoples.calcular(_piezas([2, 3, 4, 5]))
	assert_false(resultado.tiene_escudo)
	assert_false(resultado.tiene_refrigeracion)
	assert_false(resultado.tiene_turbo)


func test_acople_simple_da_escudo_normal() -> void:
	var resultado := Acoples.calcular(_piezas([3, 3, 5, 6]))
	assert_true(resultado.tiene_escudo)
	assert_eq(resultado.escudo_cantidad, Constantes.ESCUDO_NORMAL)
	assert_false(resultado.tiene_refrigeracion)
	assert_false(resultado.tiene_turbo)


func test_acople_de_piezas_maestras_da_escudo_grande() -> void:
	var resultado := Acoples.calcular(_piezas([1, 1, 4, 5]))
	assert_eq(resultado.escudo_cantidad, Constantes.ESCUDO_MAESTRA)
	resultado = Acoples.calcular(_piezas([8, 8, 4, 5]))
	assert_eq(resultado.escudo_cantidad, Constantes.ESCUDO_MAESTRA)


func test_tripode_da_escudo_y_refrigeracion_pero_no_turbo() -> void:
	var resultado := Acoples.calcular(_piezas([4, 4, 4, 6]))
	assert_true(resultado.tiene_escudo)
	assert_true(resultado.tiene_refrigeracion)
	assert_false(resultado.tiene_turbo)


func test_doble_acople_con_dos_parejas_distintas_da_las_tres_ventajas() -> void:
	var resultado := Acoples.calcular(_piezas([2, 2, 6, 6]))
	assert_true(resultado.tiene_escudo)
	assert_true(resultado.tiene_refrigeracion)
	assert_true(resultado.tiene_turbo)


func test_cuatro_piezas_iguales_cuentan_como_doble_acople() -> void:
	var resultado := Acoples.calcular(_piezas([5, 5, 5, 5]))
	assert_true(resultado.tiene_escudo)
	assert_true(resultado.tiene_refrigeracion)
	assert_true(resultado.tiene_turbo)
	assert_eq(resultado.escudo_cantidad, Constantes.ESCUDO_NORMAL)


func test_doble_acople_con_una_pareja_maestra_da_escudo_grande() -> void:
	var resultado := Acoples.calcular(_piezas([1, 1, 6, 6]))
	assert_eq(resultado.escudo_cantidad, Constantes.ESCUDO_MAESTRA)
