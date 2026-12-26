class_name ConsultasMando
extends RefCounted
# Preguntas sobre la batalla que se hace el mando (MandoBatalla) y la
# pantalla: qué puede hacer ya un tanque tuyo, quién está en una casilla,
# a quién puede disparar y si te queda algo útil antes de acabar la fase.
# Solo leen la batalla; no cambian nada.


## ¿Puede disparar ahora a algo (un enemigo o un objeto)?
static func puede_disparar_ya(batalla: BatallaEstrategia, id: int) -> bool:
	if not batalla.puede_disparar(id) or batalla.unidades[id].recargando:
		return false
	return not (batalla.objetivos(id).is_empty() and batalla.objetos(id).is_empty())


## Qué conos del abanico se pueden usar.
static func disponibles(batalla: BatallaEstrategia, id: int) -> Dictionary:
	return {
		"mover": batalla.puede_mover(id) and not batalla.alcance(id).is_empty(),
		"deshacer": batalla.puede_deshacer(id),
		"disparar": puede_disparar_ya(batalla, id),
		"terminar": batalla.unidades[id].activa(),
	}


## ¿Puede ese tanque moverse o disparar a algo ahora?
static func util(batalla: BatallaEstrategia, id: int) -> bool:
	if not batalla.unidades[id].activa():
		return false
	if batalla.puede_mover(id) and not batalla.alcance(id).is_empty():
		return true
	return puede_disparar_ya(batalla, id)


## Lo que aún podrías hacer, en palabras («TU MEDIO AÚN PUEDE DISPARAR»), o "".
static func pendiente(batalla: BatallaEstrategia) -> String:
	if batalla.fase != 0:
		return ""
	for unidad in batalla.activas():
		if util(batalla, unidad.id):
			var accion := "DISPARAR" if puede_disparar_ya(batalla, unidad.id) else "MOVERSE"
			return "TU %s AÚN PUEDE %s" % [unidad.tanque.nombre().to_upper(), accion]
	return ""


## Los ids de los enemigos a los que puede disparar "id".
static func ids_objetivo(batalla: BatallaEstrategia, id: int) -> Array[int]:
	var ids: Array[int] = []
	for enemigo in batalla.objetivos(id):
		ids.append(enemigo.id)
	return ids


## El tanque vivo de "lado" en esa casilla (-1 si no hay; lado -1 = cualquiera).
static func tanque_en(batalla: BatallaEstrategia, casilla: Vector2i, lado: int) -> int:
	for unidad in batalla.vivas(lado):
		if unidad.casilla == casilla:
			return unidad.id
	return -1
