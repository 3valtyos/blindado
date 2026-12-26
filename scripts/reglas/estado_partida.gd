class_name EstadoPartida
extends RefCounted
# Estado de una partida completa antes de la guerra: la bolsa, las 4 piezas
# de cada jugador y el Taller (docs/reglamento.md: "Fase 1 — Reparto y
# Taller"). Sin nodos: la UI y los bots trabajan sobre esta clase.

signal pieza_cambiada(jugador: int)
signal escotilla_cerrada(jugador: int)
signal aleacion_forjada(jugador: int, posicion: int, aleacion: String)


class Jugador:
	var nombre: String
	var equipo: int  ## 0 = tripulación azul, 1 = tripulación roja.
	var pintura: String  ## cosmético: "oliva", "arena" o "acero".
	var es_humano: bool
	## Estilo del bot ("prudente", "agresivo" o "apoyo"); vacío si es humano.
	var perfil: String = ""
	var piezas: Array[Pieza] = []
	var rondas_taller: int = 0
	var escotilla_cerrada: bool = false


## Los 4 puestos de una partida 2 contra 2. La pintura es solo estética. Tu
## compañero bot juega de apoyo; los rivales, uno agresivo y otro prudente
## (docs/reglamento.md: "luchen con estilos distintos").
const PUESTOS_2V2: Array[Dictionary] = [
	{"nombre": "TÚ", "equipo": 0, "pintura": "oliva", "humano": true, "perfil": ""},
	{"nombre": "AZUL 2", "equipo": 0, "pintura": "arena", "humano": false, "perfil": "apoyo"},
	{"nombre": "ROJO 1", "equipo": 1, "pintura": "acero", "humano": false, "perfil": "agresivo"},
	{"nombre": "ROJO 2", "equipo": 1, "pintura": "oliva", "humano": false, "perfil": "prudente"},
]

var bolsa: Bolsa
var jugadores: Array[Jugador] = []
## Rondas de guerra ganadas por cada tripulación (al mejor de 5).
var rondas_ganadas: Array[int] = [0, 0]
## Tripulación que perdió la última ronda (-1 si aún no se ha jugado ninguna).
var ultimo_perdedor: int = -1


func _init(semilla: int = -1, puestos: Array[Dictionary] = PUESTOS_2V2) -> void:
	bolsa = Bolsa.new(semilla)
	for puesto in puestos:
		var jugador := Jugador.new()
		jugador.nombre = puesto["nombre"]
		jugador.equipo = puesto["equipo"]
		jugador.pintura = puesto["pintura"]
		jugador.es_humano = puesto["humano"]
		jugador.perfil = puesto.get("perfil", "")
		jugadores.append(jugador)


func repartir() -> void:
	for jugador in jugadores:
		jugador.piezas = bolsa.repartir(Constantes.PIEZAS_POR_REPARTO)
		jugador.rondas_taller = 0
		jugador.escotilla_cerrada = false


func puede_cambiar(indice_jugador: int) -> bool:
	var jugador: Jugador = jugadores[indice_jugador]
	return (
		not jugador.escotilla_cerrada
		and jugador.rondas_taller < Constantes.RONDAS_TALLER_MAXIMO
	)


## Descarta las piezas de esas posiciones y pone en su sitio otras tantas de
## la bolsa. Gasta una ronda de Taller; al gastar la última, la escotilla se
## cierra sola. Devuelve las piezas nuevas (vacío si no se podía cambiar).
func cambiar(indice_jugador: int, posiciones: Array[int]) -> Array[Pieza]:
	var nuevas: Array[Pieza] = []
	if posiciones.is_empty() or not puede_cambiar(indice_jugador):
		return nuevas
	var jugador: Jugador = jugadores[indice_jugador]
	var descartadas: Array[Pieza] = []
	for posicion in posiciones:
		descartadas.append(jugador.piezas[posicion])
	nuevas = bolsa.descartar_y_robar(descartadas)
	for i in posiciones.size():
		jugador.piezas[posiciones[i]] = nuevas[i]
	jugador.rondas_taller += 1
	pieza_cambiada.emit(indice_jugador)
	if jugador.rondas_taller >= Constantes.RONDAS_TALLER_MAXIMO:
		cerrar_escotilla(indice_jugador)
	return nuevas


func cerrar_escotilla(indice_jugador: int) -> void:
	var jugador: Jugador = jugadores[indice_jugador]
	if jugador.escotilla_cerrada:
		return
	jugador.escotilla_cerrada = true
	escotilla_cerrada.emit(indice_jugador)


## Se acaba el tiempo del Taller: todas las piezas quedan fijas.
func cerrar_todas() -> void:
	for i in jugadores.size():
		cerrar_escotilla(i)


func todos_cerrados() -> bool:
	for jugador in jugadores:
		if not jugador.escotilla_cerrada:
			return false
	return true


func cualidades(indice_jugador: int) -> CalculoTanque.Cualidades:
	return CalculoTanque.calcular(jugadores[indice_jugador].piezas)


# --- rondas y Forja -----------------------------------------------------------

func registrar_ronda(equipo_ganador: int) -> void:
	rondas_ganadas[equipo_ganador] += 1
	ultimo_perdedor = 1 - equipo_ganador


func rondas_jugadas() -> int:
	return rondas_ganadas[0] + rondas_ganadas[1]


## La tripulación que ya ha ganado la partida, o -1 si sigue.
func ganador_partida() -> int:
	for equipo in 2:
		if rondas_ganadas[equipo] >= Constantes.RONDAS_PARA_GANAR:
			return equipo
	return -1


## Jugadores que eligen en la Forja: los de la tripulación que perdió.
func indices_en_forja() -> Array[int]:
	var indices: Array[int] = []
	for i in jugadores.size():
		if jugadores[i].equipo == ultimo_perdedor:
			indices.append(i)
	return indices


## Pone la aleación en la pieza de esa posición si se puede (máximo 2
## distintas). Nunca toca su Nivel ni su Peso.
func forjar(indice_jugador: int, posicion: int, aleacion: String) -> bool:
	var piezas: Array[Pieza] = jugadores[indice_jugador].piezas
	if not Aleaciones.puede_recibir(piezas, posicion, aleacion):
		return false
	piezas[posicion].aleacion = aleacion
	aleacion_forjada.emit(indice_jugador, posicion, aleacion)
	return true


func peso_total(indice_jugador: int) -> int:
	var total: int = 0
	for pieza in jugadores[indice_jugador].piezas:
		total += pieza.peso
	return total
