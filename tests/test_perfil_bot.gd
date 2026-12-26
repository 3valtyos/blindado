extends GutTest


func test_los_tres_perfiles_existen() -> void:
	for nombre in ["prudente", "agresivo", "apoyo"]:
		assert_eq(PerfilBot.por_nombre(nombre).nombre, nombre)


func test_perfil_desconocido_es_prudente() -> void:
	assert_eq(PerfilBot.por_nombre("inventado").nombre, "prudente")


func test_distancias_coherentes() -> void:
	for nombre: String in Constantes.BOT_PERFILES:
		var perfil := PerfilBot.por_nombre(nombre)
		assert_lt(perfil.distancia_min, perfil.distancia_max, nombre)
		assert_between(perfil.calor_maximo, 0.0, 1.0, nombre)
		assert_between(perfil.vida_retirada, 0.0, 1.0, nombre)


func test_el_agresivo_pelea_mas_cerca_que_el_prudente() -> void:
	var agresivo := PerfilBot.por_nombre("agresivo")
	var prudente := PerfilBot.por_nombre("prudente")
	assert_lt(agresivo.distancia_max, prudente.distancia_min + 0.01)
	assert_lt(agresivo.vida_retirada, prudente.vida_retirada)
