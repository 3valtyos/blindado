class_name Acoples
extends RefCounted
# Detecta los acoples de un tanque (piezas del mismo Nivel) y sus ventajas
# en combate. Ver docs/reglamento.md: "Acoples: si tienes piezas iguales...".


class Resultado:
	var tiene_escudo: bool = false
	var escudo_cantidad: int = 0
	var tiene_refrigeracion: bool = false
	var tiene_turbo: bool = false


static func calcular(piezas: Array[Pieza]) -> Resultado:
	var cantidad_por_nivel: Dictionary = {}
	for pieza in piezas:
		cantidad_por_nivel[pieza.nivel] = cantidad_por_nivel.get(pieza.nivel, 0) + 1

	var mayor_grupo: int = 0
	var parejas_totales: int = 0
	var algun_grupo_es_maestra: bool = false
	for nivel in cantidad_por_nivel:
		var cantidad: int = cantidad_por_nivel[nivel]
		mayor_grupo = max(mayor_grupo, cantidad)
		parejas_totales += floori(cantidad / 2.0)
		if cantidad >= 2 and (nivel == 1 or nivel == 8):
			algun_grupo_es_maestra = true

	var resultado := Resultado.new()
	if mayor_grupo >= 2:
		resultado.tiene_escudo = true
		resultado.escudo_cantidad = (
			Constantes.ESCUDO_MAESTRA if algun_grupo_es_maestra else Constantes.ESCUDO_NORMAL
		)
	if mayor_grupo >= 3 or parejas_totales >= 2:
		resultado.tiene_refrigeracion = true
	if parejas_totales >= 2:
		resultado.tiene_turbo = true
	return resultado
