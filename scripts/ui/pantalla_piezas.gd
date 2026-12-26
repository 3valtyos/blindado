class_name PantallaPiezas
extends RefCounted
# Montaje común del Reparto y el Taller: la fila de 4 cartas, el panel de
# PESO TOTAL y, en el borde de abajo, las piezas de los demás tapadas y sin
# brillo (docs/reglamento.md: "Las piezas de los rivales se ven tapadas en el
# borde de la pantalla, sin brillo").

const Y_CARTAS: int = 52
const SEPARACION: int = 8
const Y_PESO: int = 195


static func crear_cartas(raiz: Control, cartas: Array[CartaPieza]) -> void:
	var total: int = 4 * CartaPieza.ANCHO + 3 * SEPARACION
	var x0: int = floori((480 - total) / 2.0)
	for i in 4:
		var carta := CartaPieza.new()
		carta.position = Vector2(x0 + i * (CartaPieza.ANCHO + SEPARACION), Y_CARTAS)
		raiz.add_child(carta)
		cartas.append(carta)


static func crear_peso(raiz: Control) -> BarraPeso:
	var peso := BarraPeso.new()
	peso.position = Vector2(76, Y_PESO)
	raiz.add_child(peso)
	return peso


## Fila de abajo con los demás jugadores y sus piezas tapadas. Devuelve las
## piezas tapadas de cada jugador (vacío para el propio), para que el Taller
## pueda enseñar cuándo cambia piezas cada uno.
static func crear_rivales(raiz: Control, partida: EstadoPartida, indice_jugador: int) -> Array[Array]:
	var tapas_por_jugador: Array[Array] = []
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 10)
	fila.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	fila.grow_horizontal = Control.GROW_DIRECTION_BOTH
	fila.grow_vertical = Control.GROW_DIRECTION_BEGIN
	fila.offset_top = -19
	fila.offset_bottom = -7
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in partida.jugadores.size():
		var tapas: Array[ColorRect] = []
		tapas_por_jugador.append(tapas)
		if i == indice_jugador:
			continue
		var jugador: EstadoPartida.Jugador = partida.jugadores[i]
		var grupo := HBoxContainer.new()
		grupo.add_theme_constant_override("separation", 2)
		var color: Color = Paleta.AZUL_LUZ if jugador.equipo == 0 else Paleta.ROJO_LUZ
		grupo.add_child(Estilo.etiqueta(jugador.nombre, Estilo.LETRA, color))
		for _p in jugador.piezas.size():
			var tapa := ColorRect.new()
			tapa.color = Paleta.ACERO_SOMBRA
			tapa.custom_minimum_size = Vector2(6, 8)
			tapa.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			grupo.add_child(tapa)
			tapas.append(tapa)
		fila.add_child(grupo)
	raiz.add_child(fila)
	return tapas_por_jugador


static func actualizar_roles(cartas: Array[CartaPieza], piezas: Array[Pieza]) -> void:
	var roles := CalculoTanque.roles(piezas)
	for i in cartas.size():
		cartas[i].poner_rol(roles[i])


static func peso_de(piezas: Array[Pieza]) -> int:
	var total: int = 0
	for pieza in piezas:
		total += pieza.peso
	return total
