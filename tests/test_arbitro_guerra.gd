extends GutTest


func _vivos(azul: int, rojo: int) -> Array[int]:
	var resultado: Array[int] = [azul, rojo]
	return resultado


func test_sin_ganador_mientras_quedan_tanques_y_tiempo() -> void:
	assert_eq(ArbitroGuerra.decidir(_vivos(2, 1), _vivos(100, 40), false), ArbitroGuerra.SIN_GANADOR)


func test_gana_quien_destruye_los_dos_tanques_rivales() -> void:
	assert_eq(ArbitroGuerra.decidir(_vivos(1, 0), _vivos(30, 0), false), 0)
	assert_eq(ArbitroGuerra.decidir(_vivos(0, 2), _vivos(0, 80), false), 1)


func test_al_acabar_el_tiempo_gana_la_vida_total_mayor() -> void:
	assert_eq(ArbitroGuerra.decidir(_vivos(2, 2), _vivos(90, 120), true), 1)
	assert_eq(ArbitroGuerra.decidir(_vivos(1, 2), _vivos(150, 120), true), 0)


func test_empate_exacto_es_muerte_subita() -> void:
	assert_eq(ArbitroGuerra.decidir(_vivos(2, 2), _vivos(100, 100), true), ArbitroGuerra.MUERTE_SUBITA)
