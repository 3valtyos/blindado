extends GutTest


func test_disparar_sube_el_calor() -> void:
	var calor := Calor.new()
	calor.disparar()
	assert_eq(calor.calor_actual, Constantes.CALOR_POR_DISPARO)


func test_disparar_devuelve_true_si_no_esta_bloqueado() -> void:
	var calor := Calor.new()
	assert_true(calor.disparar())


func test_llegar_al_calor_maximo_bloquea_y_emite_sobrecalentado() -> void:
	var calor := Calor.new()
	watch_signals(calor)
	var disparos := ceili(Constantes.CALOR_MAXIMO / Constantes.CALOR_POR_DISPARO)
	for i in disparos:
		calor.disparar()
	assert_true(calor.bloqueado)
	assert_eq(calor.calor_actual, Constantes.CALOR_MAXIMO)
	assert_signal_emitted(calor, "sobrecalentado")


func test_disparar_mientras_esta_bloqueado_no_hace_nada() -> void:
	var calor := Calor.new()
	calor.bloqueado = true
	calor.calor_actual = Constantes.CALOR_MAXIMO
	assert_false(calor.disparar())
	assert_eq(calor.calor_actual, Constantes.CALOR_MAXIMO)


func test_procesar_cuenta_el_bloqueo_y_luego_enfria_y_emite_enfriado() -> void:
	var calor := Calor.new()
	var disparos := ceili(Constantes.CALOR_MAXIMO / Constantes.CALOR_POR_DISPARO)
	for i in disparos:
		calor.disparar()
	watch_signals(calor)
	calor.procesar(Constantes.SOBRECALENTAMIENTO_DURACION_SEGUNDOS - 0.01)
	assert_true(calor.bloqueado, "todavía debe estar bloqueado justo antes de cumplirse el tiempo")
	calor.procesar(0.02)
	assert_false(calor.bloqueado)
	assert_eq(calor.calor_actual, 0.0)
	assert_signal_emitted(calor, "enfriado")


func test_procesar_enfria_con_el_tiempo_sin_bajar_de_cero() -> void:
	var calor := Calor.new()
	calor.calor_actual = 10.0
	calor.procesar(100.0)
	assert_eq(calor.calor_actual, 0.0)


func test_fraccion_es_el_calor_sobre_el_maximo() -> void:
	var calor := Calor.new()
	calor.calor_actual = Constantes.CALOR_MAXIMO / 2.0
	assert_eq(calor.fraccion(), 0.5)


func test_la_refrigeracion_enfria_el_doble_de_rapido() -> void:
	var normal := Calor.new()
	var refrigerado := Calor.new()
	refrigerado.factor_enfriamiento = Constantes.REFRIGERACION_FACTOR_ENFRIAMIENTO
	normal.calor_actual = Constantes.CALOR_MAXIMO / 2.0
	refrigerado.calor_actual = Constantes.CALOR_MAXIMO / 2.0
	normal.procesar(0.5)
	refrigerado.procesar(0.5)
	var bajada_normal := Constantes.CALOR_MAXIMO / 2.0 - normal.calor_actual
	var bajada_refrigerado := Constantes.CALOR_MAXIMO / 2.0 - refrigerado.calor_actual
	assert_almost_eq(bajada_refrigerado, bajada_normal * 2.0, 0.001)


func test_anadir_calor_desde_fuera_sube_y_puede_bloquear() -> void:
	var calor := Calor.new()
	calor.anadir(10.0)
	assert_eq(calor.calor_actual, 10.0)
	watch_signals(calor)
	calor.anadir(Constantes.CALOR_MAXIMO)
	assert_true(calor.bloqueado)
	assert_eq(calor.calor_actual, Constantes.CALOR_MAXIMO)
	assert_signal_emitted(calor, "sobrecalentado")


func test_anadir_calor_bloqueado_no_hace_nada() -> void:
	var calor := Calor.new()
	calor.anadir(Constantes.CALOR_MAXIMO)
	watch_signals(calor)
	calor.anadir(10.0)
	assert_signal_not_emitted(calor, "sobrecalentado")
