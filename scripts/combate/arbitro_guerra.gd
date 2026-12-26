class_name ArbitroGuerra
extends RefCounted
# Decide quién gana la guerra (docs/reglamento.md: "Victoria"). Sin nodos.
# - Gana la tripulación que destruye los dos tanques rivales.
# - Si se acaban los 45 s de la ronda, gana la que tenga más vida total.
# - Si hay empate exacto, muerte súbita: el primer impacto gana.

const SIN_GANADOR: int = -1
const MUERTE_SUBITA: int = -2


## vivos y vidas: un valor por tripulación (0 = azul, 1 = rojo).
static func decidir(vivos: Array[int], vidas: Array[int], tiempo_agotado: bool) -> int:
	if vivos[0] == 0 and vivos[1] == 0:
		return MUERTE_SUBITA
	if vivos[1] == 0:
		return 0
	if vivos[0] == 0:
		return 1
	if not tiempo_agotado:
		return SIN_GANADOR
	if vidas[0] > vidas[1]:
		return 0
	if vidas[1] > vidas[0]:
		return 1
	return MUERTE_SUBITA
