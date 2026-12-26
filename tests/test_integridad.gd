extends GutTest


func test_sin_escudo_el_dano_va_a_la_vida() -> void:
	var integridad := Integridad.new(100, 0)
	assert_eq(integridad.recibir(20), 20)
	assert_eq(integridad.vida, 80)


func test_el_escudo_absorbe_los_primeros_30() -> void:
	var integridad := Integridad.new(100, Constantes.ESCUDO_NORMAL)
	assert_eq(integridad.recibir(20), 0, "los primeros 20 van al escudo")
	assert_eq(integridad.recibir(20), 10, "quedaban 10 de escudo")
	assert_eq(integridad.escudo, 0)
	assert_eq(integridad.vida, 90)


func test_romper_el_escudo_emite_la_senal() -> void:
	var integridad := Integridad.new(100, 30)
	watch_signals(integridad)
	integridad.recibir(30)
	assert_signal_emitted(integridad, "escudo_roto")


func test_la_vida_no_baja_de_cero_y_avisa_al_destruirse() -> void:
	var integridad := Integridad.new(20, 0)
	watch_signals(integridad)
	assert_eq(integridad.recibir(25), 20)
	assert_eq(integridad.vida, 0)
	assert_true(integridad.esta_destruido())
	assert_signal_emit_count(integridad, "destruido", 1)


func test_un_tanque_destruido_no_recibe_mas_dano() -> void:
	var integridad := Integridad.new(10, 0)
	integridad.recibir(10)
	assert_eq(integridad.recibir(10), 0)


func test_reparar_no_pasa_del_maximo() -> void:
	var integridad := Integridad.new(100, 0)
	integridad.recibir(30)
	assert_eq(integridad.reparar(10), 10)
	assert_eq(integridad.reparar(50), 20)
	assert_eq(integridad.vida, 100)


func test_un_tanque_destruido_no_se_repara() -> void:
	var integridad := Integridad.new(20, 0)
	integridad.recibir(20)
	assert_eq(integridad.reparar(10), 0)
	assert_true(integridad.esta_destruido())
