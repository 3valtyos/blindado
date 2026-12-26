extends GutTest
# «La clave de la batalla»: MVP, margen y jugada clave del registro.

const ARRIBA := Vector2i(0, 1)
const ABAJO := Vector2i(0, -1)


func _c(nivel: int, casilla: Vector2i, mira: Vector2i) -> ColocacionEstrategia:
	return ColocacionEstrategia.new(TanqueEstrategia.new(nivel), casilla, mira)


func _batalla() -> BatallaEstrategia:
	# Pesado y Medio contra Explorador y Lanzaminas: gana el lado 0
	var a: Array[ColocacionEstrategia] = [_c(8, Vector2i(3, 2), ARRIBA), _c(7, Vector2i(4, 2), ARRIBA)]
	var b: Array[ColocacionEstrategia] = [_c(1, Vector2i(3, 5), ABAJO), _c(2, Vector2i(4, 5), ABAJO)]
	var batalla := BatallaEstrategia.new(a, b)
	BotBatallaEstrategia.new().simular(batalla)
	return batalla


func test_el_dano_suma_lo_del_registro() -> void:
	var batalla := _batalla()
	var resumen := ResumenBatalla.de(batalla)
	var total: int = 0
	for evento in batalla.registro:
		if evento["tipo"] == "disparo":
			total += int(evento["dano"])
	var sumado: int = 0
	for d: int in resumen["dano"]:
		sumado += d
	assert_eq(sumado, total, "todo el daño tiene autor (las minas cuentan para el Lanzaminas)")


func test_el_mvp_es_del_ganador_y_el_que_mas_dano_hizo() -> void:
	var batalla := _batalla()
	assert_eq(batalla.ganador, 0)
	var resumen := ResumenBatalla.de(batalla)
	var mvp: int = resumen["mvp"]
	assert_eq(batalla.unidades[mvp].lado, 0)
	for unidad in batalla.unidades:
		if unidad.lado == 0:
			assert_true(resumen["dano"][mvp] >= resumen["dano"][unidad.id])


func test_margen_y_jugada_clave() -> void:
	var batalla := _batalla()
	var resumen := ResumenBatalla.de(batalla)
	assert_eq(resumen["margen"], batalla.vida_total(0) - batalla.vida_total(1))
	assert_gt(resumen["margen"], 0)
	var clave: Dictionary = resumen["clave"]
	assert_false(clave.is_empty())
	assert_eq(batalla.unidades[clave["victima"]].lado, 1, "la caída clave es del perdedor")
	assert_true(batalla.unidades[clave["verdugo"]].lado == 0)
	var bajas: int = 0
	for b: int in resumen["bajas"]:
		bajas += b
	var destruidos := batalla.registro.filter(func(e: Dictionary) -> bool: return e["tipo"] == "destruido").size()
	assert_eq(bajas, destruidos, "cada baja tiene verdugo")
