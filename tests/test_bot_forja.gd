extends GutTest


func _mano(aleaciones: Array) -> Array[Pieza]:
	var mano: Array[Pieza] = []
	for i in 4:
		var pieza := Pieza.new(i + 1, Constantes.NIVELES_PESOS[i], Constantes.NIVELES_NOMBRES[i])
		pieza.aleacion = aleaciones[i] if i < aleaciones.size() else ""
		mano.append(pieza)
	return mano


func test_elige_una_de_las_ofertas_y_una_posicion_valida() -> void:
	var bot := BotForja.new(PerfilBot.por_nombre("agresivo"), 1)
	var mano := _mano([])
	var ofertas: Array[String] = ["hielo", "plomo", "soldadura"]
	var eleccion := bot.elegir(mano, ofertas)
	assert_true(ofertas.has(eleccion["aleacion"]))
	assert_true(Aleaciones.puede_recibir(mano, eleccion["posicion"], eleccion["aleacion"]))


func test_el_agresivo_prefiere_disparo_y_el_apoyo_equipo() -> void:
	var ofertas: Array[String] = ["polvora", "soldadura"]
	assert_eq(BotForja.new(PerfilBot.por_nombre("agresivo"), 2).elegir(_mano([]), ofertas)["aleacion"], "polvora")
	assert_eq(BotForja.new(PerfilBot.por_nombre("apoyo"), 2).elegir(_mano([]), ofertas)["aleacion"], "soldadura")


func test_le_gusta_acumular() -> void:
	# el prudente prefiere defensa, pero ya lleva dos de Voltio
	var mano := _mano(["voltio", "voltio"])
	var ofertas: Array[String] = ["voltio", "espejo"]
	var eleccion := BotForja.new(PerfilBot.por_nombre("prudente"), 4).elegir(mano, ofertas)
	assert_eq(eleccion["aleacion"], "voltio")


func test_pone_la_aleacion_en_una_pieza_libre() -> void:
	var mano := _mano(["hielo"])
	var eleccion := BotForja.new(PerfilBot.por_nombre("prudente"), 5).elegir(mano, ["hielo"] as Array[String])
	assert_ne(eleccion["posicion"], 0)


func test_sin_opciones_validas_no_elige() -> void:
	var mano := _mano(["hielo", "plomo"])
	assert_eq(BotForja.new(PerfilBot.por_nombre("apoyo"), 6).elegir(mano, ["voltio"] as Array[String]), {})
