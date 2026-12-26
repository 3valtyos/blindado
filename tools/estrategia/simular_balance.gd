extends SceneTree
# Simulador de equilibrio del Modo Estrategia (fase 3 de docs/modo_estrategia.md).
# Como la batalla no tiene azar, enfrenta miles de despliegues y cuenta qué
# tipos y formaciones ganan demasiado. Cada enfrentamiento se juega dos
# veces, cambiando de lado, para que el lado no cuente.
#
# Uso:
#   godot --headless --path . -s tools/estrategia/simular_balance.gd -- --partidas 2000
# Escribe el informe en docs/informe_equilibrio_estrategia.md.

const INFORME: String = "res://docs/informe_equilibrio_estrategia.md"
const LIMITE_ALTO: float = 0.60  ## un tipo que gana más que esto, avisa
const LIMITE_BAJO: float = 0.40

var _lineas: PackedStringArray = []
var _jugador := BotBatallaEstrategia.new()  ## juega la batalla por los dos lados


func _initialize() -> void:
	var partidas: int = 2000
	var args := OS.get_cmdline_user_args()
	var i := args.find("--partidas")
	if i >= 0 and i + 1 < args.size():
		partidas = args[i + 1].to_int()
	var inicio := Time.get_ticks_msec()
	_escribir("# Informe de equilibrio — Modo Estrategia")
	_escribir("")
	_escribir("Generado por `tools/estrategia/simular_balance.gd` con %d partidas (cada una jugada desde los dos lados, en un mapa al azar). Los bots colocan «listo» (en frente) y juegan la batalla por turnos con `BotBatallaEstrategia`." % partidas)
	_partidas_normales(partidas)
	_importa_colocar(floori(partidas / 2.0))
	_duelos()
	_escribir("")
	_escribir("_Tardó %.1f s._" % ((Time.get_ticks_msec() - inicio) / 1000.0))
	var archivo := FileAccess.open(INFORME, FileAccess.WRITE)
	archivo.store_string("\n".join(_lineas) + "\n")
	print("\n".join(_lineas))
	quit()


func _escribir(linea: String) -> void:
	_lineas.append(linea)


## Juega a contra b y después b contra a. Devuelve cuántas gana a (0, 0.5 por
## empate, 1 o 2) y los turnos totales.
func _ida_y_vuelta(a: Array[TanqueEstrategia], b: Array[TanqueEstrategia], estilo_a: String, estilo_b: String, bot: BotColocacion, stats: Dictionary) -> float:
	var puntos: float = 0.0
	for vuelta in 2:
		var lado_a: int = vuelta
		var col_a := bot.colocar(a, lado_a, estilo_a)
		var col_b := bot.colocar(b, 1 - lado_a, estilo_b)
		var mapa := MapaEstrategia.new(stats.get("mapa", ""))
		var batalla := BatallaEstrategia.new(col_a if lado_a == 0 else col_b, col_b if lado_a == 0 else col_a, mapa, 0, _jugador.ceder_iniciativa())
		var ganador := _jugador.simular(batalla)
		stats["batallas"] = stats.get("batallas", 0) + 1
		stats["turnos"] = stats.get("turnos", 0) + batalla.turno
		if batalla.turno >= Constantes.ESTRATEGIA_TURNOS_MAXIMOS:
			stats["por_tiempo"] = stats.get("por_tiempo", 0) + 1
		if ganador == BatallaEstrategia.EMPATE:
			stats["empates"] = stats.get("empates", 0) + 1
			puntos += 0.5
		else:
			stats["gana_lado_%d" % ganador] = stats.get("gana_lado_%d" % ganador, 0) + 1
			if ganador == lado_a:
				puntos += 1.0
	return puntos


func _partidas_normales(partidas: int) -> void:
	var bot := BotColocacion.new(1)
	var stats: Dictionary = {}
	var por_tipo: Dictionary = {}  # tipo -> [puntos, jugadas]
	var por_peso: Dictionary = {}  # categoría -> [puntos, jugadas]
	for k in partidas:
		var bolsa := BolsaEstrategia.new(k)
		var a := BotColocacion.elegir(bolsa.repartir(Constantes.ESTRATEGIA_TANQUES_POR_REPARTO))
		var b := BotColocacion.elegir(bolsa.repartir(Constantes.ESTRATEGIA_TANQUES_POR_REPARTO))
		stats["mapa"] = MapaEstrategia.nombres()[k % MapaEstrategia.nombres().size()]
		var puntos_a := _ida_y_vuelta(a, b, "listo", "listo", bot, stats)
		for par: Array in [[a, puntos_a], [b, 2.0 - puntos_a]]:
			var ejercito: Array[TanqueEstrategia] = par[0]
			var puntos: float = par[1]
			for tanque in ejercito:
				var cuenta: Array = por_tipo.get(tanque.tipo, [0.0, 0])
				por_tipo[tanque.tipo] = [cuenta[0] + puntos, cuenta[1] + 2]
			var categoria: String = EjercitoEstrategia.Categoria.keys()[EjercitoEstrategia.categoria(EjercitoEstrategia.peso(ejercito))]
			var c: Array = por_peso.get(categoria, [0.0, 0])
			por_peso[categoria] = [c[0] + puntos, c[1] + 2]
	var batallas: int = stats["batallas"]
	_escribir("")
	_escribir("## 1. Partidas normales (los dos colocan «listo»)")
	_escribir("")
	_escribir("- Batallas: %d · turnos de media: %.1f · acaban por tiempo: %.1f %% · empates: %.1f %%" % [
		batallas, float(stats["turnos"]) / batallas, 100.0 * stats.get("por_tiempo", 0) / batallas, 100.0 * stats.get("empates", 0) / batallas])
	_escribir("- Gana el lado 0: %.1f %% · el lado 1: %.1f %% (debería rondar el 50 %%)" % [
		100.0 * stats.get("gana_lado_0", 0) / batallas, 100.0 * stats.get("gana_lado_1", 0) / batallas])
	_escribir("")
	_escribir("| Tanque | Victorias cuando juega | Veces | Aviso |")
	_escribir("|---|---|---|---|")
	for nivel in range(1, 9):
		var tipo: String = Constantes.ESTRATEGIA_TIPOS[nivel - 1]["id"]
		var cuenta: Array = por_tipo.get(tipo, [0.0, 0])
		var tasa: float = cuenta[0] / maxf(cuenta[1], 1.0)
		_escribir("| %s | %.1f %% | %d | %s |" % [Constantes.ESTRATEGIA_TIPOS[nivel - 1]["nombre"], 100.0 * tasa, cuenta[1], _aviso(tasa)])
	_escribir("")
	_escribir("| Peso del ejército | Victorias | Veces |")
	_escribir("|---|---|---|")
	for categoria: String in ["PERFECTO", "PESADO", "LIGERO"]:
		var c: Array = por_peso.get(categoria, [0.0, 0])
		_escribir("| %s | %.1f %% | %d |" % [{"PERFECTO": "31 exactas", "PESADO": "32 a 40 (pesado)", "LIGERO": "menos de 31 (ligero)"}[categoria], 100.0 * c[0] / maxf(c[1], 1.0), c[1]])


## Con las mismas manos, ¿gana más quien coloca con cabeza que quien coloca
## al azar? Si no, colocar no importa y el modo no tiene gracia.
func _importa_colocar(partidas: int) -> void:
	var bot := BotColocacion.new(2)
	var stats: Dictionary = {}
	var puntos: float = 0.0
	for k in partidas:
		var bolsa := BolsaEstrategia.new(100000 + k)
		var mano := BotColocacion.elegir(bolsa.repartir(Constantes.ESTRATEGIA_TANQUES_POR_REPARTO))
		var otra := BotColocacion.elegir(bolsa.repartir(Constantes.ESTRATEGIA_TANQUES_POR_REPARTO))
		stats["mapa"] = MapaEstrategia.nombres()[k % MapaEstrategia.nombres().size()]
		puntos += _ida_y_vuelta(mano, otra, "listo", "azar", bot, stats)
	_escribir("")
	_escribir("## 2. ¿Importa cómo colocas?")
	_escribir("")
	_escribir("Colocar «listo» contra colocar al azar, con manos al azar: gana «listo» el **%.1f %%**. (Por encima del 50 %% quiere decir que colocar bien cuenta.)" % (100.0 * puntos / (2.0 * partidas)))


## 4 de un tipo contra 4 de otro, «en frente». Busca tipos que ganan a todos
## (malo: nadie debería) y comprueba las contras del documento.
func _duelos() -> void:
	var bot := BotColocacion.new(3)
	var tipos := Constantes.ESTRATEGIA_TIPOS.size()
	_escribir("")
	_escribir("## 3. Duelos: 4 de un tipo contra 4 de otro (tablero vacío)")
	_escribir("")
	_escribir("Cada casilla: victorias de la fila contra la columna (100 = gana desde los dos lados).")
	_escribir("")
	var cabecera := "| |"
	var raya := "|---|"
	for j in tipos:
		cabecera += " %s |" % Constantes.ESTRATEGIA_TIPOS[j]["nombre"].substr(0, 5)
		raya += "---|"
	_escribir(cabecera)
	_escribir(raya)
	var gana_a: Dictionary = {}
	for i in tipos:
		var fila := "| %s |" % Constantes.ESTRATEGIA_TIPOS[i]["nombre"]
		var ganadas: int = 0
		for j in tipos:
			if i == j:
				fila += " — |"
				continue
			var a := _cuatro(i + 1)
			var b := _cuatro(j + 1)
			var puntos := _ida_y_vuelta(a, b, "listo", "listo", bot, {})
			fila += " %d |" % roundi(50.0 * puntos)
			if puntos > 1.0:
				ganadas += 1
		gana_a[i] = ganadas
		_escribir(fila)
	_escribir("")
	for i in tipos:
		if gana_a[i] == tipos - 1:
			_escribir("- ⚠ **%s gana a todos** los demás tipos: le falta una contra." % Constantes.ESTRATEGIA_TIPOS[i]["nombre"])
		elif gana_a[i] == 0:
			_escribir("- ⚠ **%s no gana a nadie**: le falta un papel." % Constantes.ESTRATEGIA_TIPOS[i]["nombre"])


func _cuatro(nivel: int) -> Array[TanqueEstrategia]:
	var lista: Array[TanqueEstrategia] = []
	for _k in Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS:
		lista.append(TanqueEstrategia.new(nivel))
	return lista


func _aviso(tasa: float) -> String:
	if tasa > LIMITE_ALTO:
		return "⚠ gana demasiado"
	if tasa < LIMITE_BAJO:
		return "⚠ gana poco"
	return ""
