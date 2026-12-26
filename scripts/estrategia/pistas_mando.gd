class_name PistasMando
extends RefCounted
# Lo que el mando de la batalla (MandoBatalla) enseña para ayudarte a decidir,
# sin decidir nada: las zonas de movimiento y de tiro (CapasTablero), el
# fantasma en el destino con escuditos si le tapan unos sacos, las miras, la
# trayectoria y el lado del impacto (SenalesMando), el daño exacto sobre los
# tanques y en sus barras (MarcadoresTanques), el peligro enemigo (ALT, o de
# uno solo al pasar por él), la ficha rápida del tanque que tiene el ratón
# (FichaRapida), desde dónde llegarías a alguien al moverte y los puntos de
# acción, con los tanques que ya han acabado en gris.

var batalla: BatallaEstrategia
var tablero: TableroVista
var marcadores: MarcadoresTanques
var capa: Control
const SUFIJOS: Dictionary = {"frente": " ×0,5", "espalda": " ×2", "cobertura": " ×0,5"}

var senales: SenalesMando
var ficha: FichaRapida
var _previsiones: Array[Label] = []
var _peligro: Dictionary = {}
var _peligro_de: int = -1  ## tamaño del registro con el que se calculó


func _init(p_batalla: BatallaEstrategia, p_tablero: TableroVista, p_marcadores: MarcadoresTanques, p_capa: Control) -> void:
	batalla = p_batalla
	tablero = p_tablero
	marcadores = p_marcadores
	capa = p_capa
	senales = SenalesMando.new()
	senales.tablero = tablero
	capa.add_child(senales)
	ficha = FichaRapida.new()
	capa.add_child(ficha)


## La zona azul y, si aún puede disparar, miras pequeñas en las casillas
## desde las que llegaría a alguien.
func zona_movimiento(id: int, alcance: Dictionary) -> void:
	tablero.capas.zona("mover", alcance, Paleta.AZUL_LUZ, Paleta.BLANCO, 0.45, batalla.unidades[id].casilla)
	var puntos: Array[Vector2i] = []
	if batalla.puede_disparar(id) and not batalla.unidades[id].recargando:
		for casilla: Vector2i in ZonasEstrategia.desde_donde(batalla, id):
			puntos.append(casilla)
	senales.poner_puntos_tiro(puntos)


## Hasta dónde llega el disparo: rojo si la línea está libre y gris si algo
## la tapa.
func zona_de_tiro(id: int, con_onda: bool) -> void:
	var zona := ZonasEstrategia.de_tiro(batalla, id)
	var libres: Dictionary = {}
	var tapadas: Dictionary = {}
	for casilla: Vector2i in zona:
		(libres if zona[casilla] else tapadas)[casilla] = true
	var origen: Vector2i = batalla.unidades[id].casilla if con_onda else Vector2i(-1, -1)
	tablero.capas.zona("tiro", libres, Paleta.ROJO_MEDIO, Paleta.ROJO_LUZ, 0.4, origen)
	tablero.capas.zona("tapado", tapadas, Paleta.ACERO_SOMBRA, Paleta.ACERO_MEDIO, 0.35, origen, 0.02)


func quitar_zonas() -> void:
	for nombre in ["mover", "tiro", "tapado"]:
		tablero.capas.quitar_zona(nombre)
	senales.poner_puntos_tiro([] as Array[Vector2i])


func miras(id: int) -> void:
	var casillas: Array[Vector2i] = []
	for enemigo in batalla.objetivos(id):
		casillas.append(enemigo.casilla)
	casillas.append_array(batalla.objetos(id))
	senales.poner_miras(casillas)


## El fantasma del tanque en el destino, los sacos que allí le taparían y
## los enemigos a los que llegaría desde ahí.
func destino(id: int, casilla: Vector2i, mira: Vector2i) -> void:
	tablero.capas.fantasma(batalla.unidades[id].tanque, casilla, mira)
	var objetivos: Array[Vector2i] = []
	if batalla.puede_disparar(id) and not batalla.unidades[id].recargando:
		for enemigo in ZonasEstrategia.objetivos_desde(batalla, id, casilla):
			objetivos.append(enemigo.casilla)
	senales.poner_miras(objetivos)
	var lados: Array[Vector2i] = []
	for direccion in TableroEstrategia.DIRECCIONES:
		if batalla.mapa.tipo(casilla + direccion) == "cobertura":
			lados.append(direccion)
	senales.poner_escudos(casilla, lados)


func apuntar_a_tanque(id: int, enemigo: int) -> void:
	var unidad := batalla.unidades[id]
	var lado := ""
	for impacto in FuegoEstrategia.impactos(batalla, unidad, unidad.casilla, batalla.unidades[enemigo]):
		if impacto["a"] == enemigo:
			lado = impacto["lado"]
	senales.poner_tiro(unidad.casilla, batalla.unidades[enemigo].casilla, unidad.es("mortero"), batalla.unidades[enemigo].mira)
	_prever(batalla.prever(id, enemigo), enemigo, SUFIJOS.get(lado, ""))


func apuntar_a_objeto(id: int, casilla: Vector2i) -> void:
	var unidad := batalla.unidades[id]
	senales.poner_tiro(unidad.casilla, casilla, unidad.es("mortero"))
	var danos := batalla.prever_objeto(id, casilla)
	if danos.has("muro"):
		_prevision(casilla, "-%d MURO (%d)" % [danos["muro"], batalla.mapa.vida_muro(casilla)], Paleta.ACERO_LUZ)
		return
	if danos.has("bloque"):
		var hasta: Vector2i = danos["bloque"]
		danos.erase("bloque")
		_prevision(casilla, "EMPUJA" if hasta != casilla else "¡CHOCA!", Paleta.ORO_LUZ)
		var donde := hasta if hasta != casilla else casilla + FuegoEstrategia.empuje(unidad.casilla, casilla)
		tablero.capas.zona("efecto", {donde: true}, Paleta.ORO_MEDIO, Paleta.ORO_LUZ, 0.6, Vector2i(-1, -1), 0.04)
		var bidon := FuegoEstrategia.efecto_bloque(batalla, unidad.casilla, casilla)["bidon"] as Vector2i
		if bidon != Vector2i(-1, -1):
			_zona_explosion(bidon)
		_prever(danos)
		return
	_zona_explosion(casilla)
	_prever(danos)
	_prevision(casilla, "¡BUM!", Paleta.BRASA)


## Las casillas que alcanzará la explosión del bidón (y de los de su cadena).
func _zona_explosion(bidon: Vector2i) -> void:
	var zona: Dictionary = {}
	for otro in FuegoEstrategia.cadena_bidones(batalla.mapa, bidon):
		zona[otro] = true
		for d in FuegoEstrategia.ALREDEDOR:
			if TableroEstrategia.dentro(otro + d):
				zona[otro + d] = true
	tablero.capas.zona("efecto", zona, Paleta.BRASA, Paleta.ORO_LUZ, 0.55, bidon, 0.04)


## Lo que depende de la casilla que tiene el ratón (ruta aparte).
func quitar_de_casilla() -> void:
	for etiqueta in _previsiones:
		etiqueta.queue_free()
	_previsiones.clear()
	marcadores.prever({})
	senales.quitar_tiro()
	senales.poner_escudos(Vector2i(-1, -1), [] as Array[Vector2i])
	tablero.capas.quitar_fantasma()
	for nombre in ["efecto", "uno", "aura"]:
		tablero.capas.quitar_zona(nombre)
	ficha.ocultar()


func limpiar() -> void:
	quitar_de_casilla()
	senales.limpiar()
	tablero.capas.limpiar()


## El ratón sobre un tanque: su ficha y, si es enemigo, dónde puede
## disparar en su fase; el Pesado enseña hasta dónde provoca y el Ingeniero,
## a quién repara. "con_peligro": false mientras apuntas (ya se ve el tiro).
func sobre_tanque(id: int, con_peligro: bool) -> void:
	ficha.mostrar(batalla, id)
	var unidad := batalla.unidades[id]
	if con_peligro and unidad.lado == 1:
		tablero.capas.zona("uno", ZonasEstrategia.peligro(batalla, 0, id), Paleta.BRASA, Paleta.BRASA, 0.0, unidad.casilla, 0.035, true)
	var aura: Dictionary = {}
	if unidad.es("pesado"):
		for y in Constantes.ESTRATEGIA_TABLERO:
			for x in Constantes.ESTRATEGIA_TABLERO:
				var d := TableroEstrategia.distancia(unidad.casilla, Vector2i(x, y))
				if d > 0 and d <= Constantes.ESTRATEGIA_PESADO_PROVOCA:
					aura[Vector2i(x, y)] = true
		tablero.capas.zona("aura", aura, Paleta.ROJO_SOMBRA, Paleta.ROJO_LUZ, 0.25, unidad.casilla, 0.045)
	elif unidad.es("ingeniero"):
		aura[unidad.casilla] = true
		for d in TableroEstrategia.DIRECCIONES:
			if TableroEstrategia.dentro(unidad.casilla + d):
				aura[unidad.casilla + d] = true
		tablero.capas.zona("aura", aura, Paleta.SOLDADURA, Paleta.RADAR, 0.35, unidad.casilla, 0.045)


## Iconos de estado de todos los tanques (para MarcadoresTanques). Solo
## estados que cambian; lo fijo de cada tipo se ve en su ficha.
static func estados(p_batalla: BatallaEstrategia) -> Dictionary:
	var lista: Dictionary = {}
	for unidad in p_batalla.vivas(-1):
		var iconos: Array[String] = []
		if unidad.recargando or unidad.recarga > 0:
			iconos.append("reloj")
		if FichaRapida.estados(p_batalla, unidad.id).has("A CUBIERTO"):
			iconos.append("escudo")
		lista[unidad.id] = iconos
	return lista


## Con ALT pulsado: las casillas a las que el rival podrá disparar.
func peligro(ver: bool) -> void:
	if not ver:
		tablero.capas.quitar_zona("peligro")
		return
	if _peligro_de != batalla.registro.size():
		_peligro = ZonasEstrategia.peligro(batalla, 0)
		_peligro_de = batalla.registro.size()
	tablero.capas.zona("peligro", _peligro, Paleta.BRASA, Paleta.ORO_LUZ, 0.28, Vector2i(-1, -1), 0.035)


## Puntos de acción y tanques apagados (los que ya han acabado).
func poner_acciones() -> void:
	for unidad in batalla.vivas(0):
		tablero.apagar_ficha(unidad.id, not unidad.activa())


## Enseña sobre cada tanque el daño que se llevará (y si cae), también en
## su barra de vida.
## El daño que haría, sobre cada herido; al objetivo principal, con el
## multiplicador del lado por el que le da («-8 ×0,5», «-24 ×2»).
func _prever(danos: Dictionary, principal: int = -1, sufijo: String = "") -> void:
	marcadores.prever(danos)
	for id: int in danos:
		var herido := batalla.unidades[id]
		var cae: bool = danos[id] >= herido.vida
		var texto := "-%d%s%s" % [danos[id], sufijo if id == principal else "", " ¡BAJA!" if cae else ""]
		_prevision(herido.casilla, texto, Paleta.ROJO_LUZ if herido.lado == 0 else (Paleta.ORO_LUZ if cae else Paleta.BLANCO))


func _prevision(casilla: Vector2i, texto: String, color: Color) -> void:
	var etiqueta := Estilo.etiqueta_sombra(texto, Estilo.LETRA, color)
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(etiqueta)
	etiqueta.size = etiqueta.get_minimum_size()
	etiqueta.position = (tablero.en_pantalla(casilla, 1.4) - Vector2(etiqueta.size.x / 2.0, 12)).round()
	_previsiones.append(etiqueta)
