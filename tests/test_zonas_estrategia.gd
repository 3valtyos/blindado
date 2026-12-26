extends GutTest
# Zonas que enseña el mando: alcance de tiro y peligro enemigo.

const ARRIBA := Vector2i(0, 1)
const ABAJO := Vector2i(0, -1)


func _c(nivel: int, casilla: Vector2i, mira: Vector2i) -> ColocacionEstrategia:
	return ColocacionEstrategia.new(TanqueEstrategia.new(nivel), casilla, mira)


func test_la_zona_de_tiro_llega_hasta_su_alcance() -> void:
	# un Medio (alcance 3) en el centro del tablero vacío
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(4, 4), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia])
	var zona := ZonasEstrategia.de_tiro(batalla, 0)
	assert_true(zona.has(Vector2i(4, 7)))
	assert_false(zona.has(Vector2i(4, 8)), "a 4 no llega")
	assert_false(zona.has(Vector2i(4, 4)), "su casilla no cuenta")
	assert_true(zona[Vector2i(4, 7)], "sin nada en medio, la línea está libre")


func test_una_roca_tapa_lo_que_hay_detras() -> void:
	var mapa := MapaEstrategia.new()
	mapa.poner(Vector2i(4, 5), "roca")
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(4, 4), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia], mapa)
	var zona := ZonasEstrategia.de_tiro(batalla, 0)
	assert_true(zona.has(Vector2i(4, 6)))
	assert_false(zona[Vector2i(4, 6)], "en alcance pero tapada")


func test_el_cazacarros_solo_tiene_zona_delante() -> void:
	var batalla := BatallaEstrategia.new([_c(6, Vector2i(4, 4), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(0, 9), ABAJO)] as Array[ColocacionEstrategia])
	var zona := ZonasEstrategia.de_tiro(batalla, 0)
	assert_true(zona.has(Vector2i(4, 6)))
	assert_false(zona.has(Vector2i(4, 2)), "detrás no")


func test_el_peligro_cuenta_lo_que_el_enemigo_puede_andar() -> void:
	# Pesado rival en (4,9): se mueve 3 y dispara a 2 → llega hasta la fila 4
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(0, 0), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(4, 9), ABAJO)] as Array[ColocacionEstrategia])
	var zona := ZonasEstrategia.peligro(batalla, 0)
	assert_true(zona.has(Vector2i(4, 4)))
	assert_false(zona.has(Vector2i(4, 3)), "más lejos no llega")
	assert_false(zona.has(Vector2i(0, 0)))


func test_el_peligro_de_un_solo_enemigo() -> void:
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(0, 0), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(4, 9), ABAJO), _c(8, Vector2i(9, 9), ABAJO)] as Array[ColocacionEstrategia])
	var zona := ZonasEstrategia.peligro(batalla, 0, 1)
	assert_true(zona.has(Vector2i(4, 4)))
	assert_false(zona.has(Vector2i(9, 4)), "la del otro Pesado no cuenta")


func test_desde_donde_tendria_a_alguien_a_tiro() -> void:
	# Medio en (4,1) se mueve 4 y dispara a 3; Pesado rival en (4,8)
	var batalla := BatallaEstrategia.new([_c(7, Vector2i(4, 1), ARRIBA)] as Array[ColocacionEstrategia], [_c(8, Vector2i(4, 8), ABAJO)] as Array[ColocacionEstrategia])
	var zona := ZonasEstrategia.desde_donde(batalla, 0)
	assert_true(zona.has(Vector2i(4, 5)))
	assert_false(zona.has(Vector2i(4, 2)), "desde ahí no llega")
	assert_eq(ZonasEstrategia.objetivos_desde(batalla, 0, Vector2i(4, 5)).size(), 1)
