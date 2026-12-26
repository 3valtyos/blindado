class_name BatallaEstrategia
extends RefCounted
# La batalla por turnos del Modo Estrategia (docs/modo_estrategia.md). Cada
# turno tiene dos fases: en la suya, cada lado usa sus tanques en el orden
# que quiera, y cada tanque puede MOVER una vez y DISPARAR una vez (en
# cualquier orden) o TERMINAR antes. Mientras no dispare, puede deshacer su
# movimiento (salvo si pisó una mina). Sin azar: el daño se ve antes de
# disparar (FuegoEstrategia). No usa nodos: la escena llama a mover(),
# disparar()... y anima el "registro"; el bot y el simulador también la usan.

const EMPATE: int = 2
const EN_JUEGO: int = -1


class Unidad:
	extends RefCounted
	var id: int
	var lado: int
	var tanque: TanqueEstrategia
	var casilla: Vector2i
	var mira: Vector2i
	var vida: int
	var vida_maxima: int
	var bonus_dano: float = 0.0
	var recarga: int = 0  ## Francotirador: fases que le faltan para volver a disparar
	var movido: bool = false
	var disparado: bool = false
	var terminado: bool = false
	var recargando: bool = false  ## esta fase no puede disparar (Francotirador)

	func viva() -> bool:
		return vida > 0

	func dato(nombre: String) -> int:
		return tanque.datos()[nombre]

	func es(tipo: String) -> bool:
		return tanque.tipo == tipo

	## Casillas que puede recorrer en un turno.
	func movimiento() -> int:
		return dato("velocidad") + Constantes.ESTRATEGIA_MOVIMIENTO_EXTRA

	## ¿Le queda algo por hacer en esta fase?
	func activa() -> bool:
		return viva() and not terminado and not (movido and disparado)


var mapa: MapaEstrategia
var unidades: Array[Unidad] = []
## Lo que pasó, en orden: {turno, tipo: "fase"|"mover"|"disparo"|"destruido"|
## "mina_puesta"|"mina"|"reparar"|"objeto"|"roto"|"bidon"|"deshacer"|
## "empujar", ...}.
var registro: Array[Dictionary] = []
var turno: int = 1
var fase: int = 0  ## el lado que juega ahora
var primero: int = 0  ## el lado que juega primero en cada turno
var ganador: int = EN_JUEGO
var minas: Dictionary = {}  ## casilla -> lado que la puso
var _antes: Dictionary = {}  ## id -> {casilla, mira}: para deshacer su movimiento


## "empieza": qué lado juega primero si los dos ejércitos tienen la misma
## iniciativa. Si no, elige el de más (ligero > 31 > pesado, y Duples suma;
## ver quien_elige): empieza él, o el otro si "cede".
func _init(lado_0: Array[ColocacionEstrategia], lado_1: Array[ColocacionEstrategia], p_mapa: MapaEstrategia = null, empieza: int = 0, cede: bool = false) -> void:
	mapa = p_mapa.copia() if p_mapa != null else MapaEstrategia.new()
	_crear_unidades(lado_0, 0)
	_crear_unidades(lado_1, 1)
	var elige := quien_elige(lado_0, lado_1)
	primero = empieza if elige == -1 else (1 - elige if cede else elige)
	_sembrar_minas()
	_comprobar_fin()
	if ganador == EN_JUEGO:
		_empezar_fase(primero)


# --- consultas ---------------------------------------------------------------

## El lado con más iniciativa, que elige si empieza o cede; -1 si empatan.
static func quien_elige(lado_0: Array[ColocacionEstrategia], lado_1: Array[ColocacionEstrategia]) -> int:
	var iniciativa_0 := iniciativa(lado_0)
	var iniciativa_1 := iniciativa(lado_1)
	if iniciativa_0 == iniciativa_1:
		return -1
	return 0 if iniciativa_0 > iniciativa_1 else 1


## Iniciativa de un ejército: la de su peso, y Duples suma.
static func iniciativa(colocaciones: Array[ColocacionEstrategia]) -> int:
	var tanques: Array[TanqueEstrategia] = []
	for colocacion in colocaciones:
		tanques.append(colocacion.tanque)
	var valor: int = EjercitoEstrategia.iniciativa(EjercitoEstrategia.peso(tanques))
	if EscuadronesEstrategia.calcular(colocaciones)[-1]:
		valor += Constantes.ESTRATEGIA_INICIATIVA_DUPLES
	return valor


func vida_total(lado: int) -> int:
	var total: int = 0
	for unidad in vivas(lado):
		total += unidad.vida
	return total


## Los tanques vivos de un lado (o de los dos con -1).
func vivas(lado: int) -> Array[Unidad]:
	var lista: Array[Unidad] = []
	for unidad in unidades:
		if unidad.viva() and (lado < 0 or unidad.lado == lado):
			lista.append(unidad)
	return lista


## Los aliados pegados (en horizontal o vertical).
func vecinos(unidad: Unidad) -> Array[Unidad]:
	var lista: Array[Unidad] = []
	for otra in vivas(unidad.lado):
		if otra != unidad and TableroEstrategia.distancia(otra.casilla, unidad.casilla) == 1:
			lista.append(otra)
	return lista


## Los tanques del lado que juega que aún pueden hacer algo.
func activas() -> Array[Unidad]:
	return vivas(fase).filter(func(u: Unidad) -> bool: return u.activa())


func puede_mover(id: int) -> bool:
	var unidad := unidades[id]
	return ganador == EN_JUEGO and unidad.lado == fase and unidad.activa() and not unidad.movido


func puede_disparar(id: int) -> bool:
	var unidad := unidades[id]
	return ganador == EN_JUEGO and unidad.lado == fase and unidad.activa() and not unidad.disparado


## A dónde puede ir: casilla -> lo que cuesta. Pasa entre sus aliados, pero
## no entre enemigos; no puede parar en una casilla ocupada.
func alcance(id: int) -> Dictionary:
	if not puede_mover(id):
		return {}
	return busqueda(unidades[id])["coste"]


## Las casillas que recorrería hasta "destino" (sin la suya).
func camino(id: int, destino: Vector2i) -> Array[Vector2i]:
	return CaminosEstrategia.recorrido(busqueda(unidades[id])["previa"], unidades[id].casilla, destino)


func objetivos(id: int) -> Array[Unidad]:
	if not puede_disparar(id):
		return []
	var unidad := unidades[id]
	return FuegoEstrategia.objetivos(self, unidad, unidad.casilla, unidad.mira)


func objetos(id: int) -> Array[Vector2i]:
	if not puede_disparar(id):
		return []
	var unidad := unidades[id]
	return FuegoEstrategia.objetos(self, unidad, unidad.casilla, unidad.mira)


## Lo que haría disparar a ese enemigo: id -> daño.
func prever(id: int, objetivo: int) -> Dictionary:
	var danos: Dictionary = {}
	for impacto in FuegoEstrategia.impactos(self, unidades[id], unidades[id].casilla, unidades[objetivo]):
		danos[impacto["a"]] = impacto["dano"]
	return danos


## Lo que haría disparar a un muro, bidón o bloque: id -> daño a los
## tanques, "muro" -> daño al muro y, si es un bloque, "bloque" -> a dónde va.
func prever_objeto(id: int, casilla: Vector2i) -> Dictionary:
	if mapa.tipo(casilla) == "bidon":
		return FuegoEstrategia.impactos_bidon(self, casilla)
	if mapa.tipo(casilla) == "bloque":
		var danos := FuegoEstrategia.impactos_bloque(self, unidades[id].casilla, casilla)
		danos["bloque"] = FuegoEstrategia.efecto_bloque(self, unidades[id].casilla, casilla)["hasta"]
		return danos
	return {"muro": FuegoEstrategia.dano_a_muro(unidades[id])}


# --- acciones ----------------------------------------------------------------

## Va hasta "destino" paso a paso. Al pisar una mina enemiga, explota y se
## para ahí. Después mira hacia donde dio el último paso.
func mover(id: int, destino: Vector2i) -> bool:
	if not alcance(id).has(destino):
		return false
	var unidad := unidades[id]
	var recorrido := camino(id, destino)
	unidad.movido = true
	_antes[id] = {"casilla": unidad.casilla, "mira": unidad.mira}
	for casilla in recorrido:
		registro.append({"turno": turno, "tipo": "mover", "unidad": id, "desde": unidad.casilla, "hasta": casilla})
		var paso := casilla - unidad.casilla
		unidad.mira = Vector2i(signi(paso.x), signi(paso.y))  # tras una rampa, el paso es de 2
		unidad.casilla = casilla
		if minas.has(casilla) and minas[casilla] != unidad.lado:
			minas.erase(casilla)
			registro.append({"turno": turno, "tipo": "mina", "casilla": casilla, "unidad": id})
			_herir(null, unidad, Constantes.ESTRATEGIA_MINA_DANO, "mina")
			_antes.erase(id)  # la mina ya se ha visto: no se deshace
			break
	_despues_de_actuar()
	return true


## ¿Puede volver a donde estaba antes de moverse? Solo si aún no ha disparado
## ni terminado, no pisó una mina y su casilla sigue libre.
func puede_deshacer(id: int) -> bool:
	if not _antes.has(id) or not puede_disparar(id):
		return false
	var casilla: Vector2i = _antes[id]["casilla"]
	return not _ocupada(casilla) or unidades[id].casilla == casilla


func deshacer(id: int) -> bool:
	if not puede_deshacer(id):
		return false
	var unidad := unidades[id]
	var antes: Dictionary = _antes[id]
	registro.append({"turno": turno, "tipo": "deshacer", "unidad": id, "desde": unidad.casilla, "hasta": antes["casilla"], "mira": antes["mira"]})
	unidad.casilla = antes["casilla"]
	unidad.mira = antes["mira"]
	unidad.movido = false
	_antes.erase(id)
	return true


func disparar(id: int, objetivo: int) -> bool:
	var unidad := unidades[id]
	if not objetivos(id).has(unidades[objetivo]):
		return false
	for impacto in FuegoEstrategia.impactos(self, unidad, unidad.casilla, unidades[objetivo]):
		if unidades[impacto["a"]].viva():
			_herir(unidad, unidades[impacto["a"]], impacto["dano"], impacto["lado"])
	_ha_disparado(unidad)
	return true


## Dispara a un muro (le quita vida) o a un bidón (explota en cadena y hiere
## a todo lo que haya alrededor, sea de quien sea, y rompe los muros).
func disparar_objeto(id: int, casilla: Vector2i) -> bool:
	var unidad := unidades[id]
	if not objetos(id).has(casilla):
		return false
	if mapa.tipo(casilla) == "muro":
		var dano := FuegoEstrategia.dano_a_muro(unidad)
		registro.append({"turno": turno, "tipo": "objeto", "de": id, "casilla": casilla, "dano": dano})
		if mapa.danar_muro(casilla, dano):
			registro.append({"turno": turno, "tipo": "roto", "casilla": casilla})
	elif mapa.tipo(casilla) == "bloque":
		_empujar(unidad, casilla)
	else:
		registro.append({"turno": turno, "tipo": "objeto", "de": id, "casilla": casilla, "dano": 0})
		_explotar(unidad, casilla)
	_ha_disparado(unidad)
	return true


## El tanque no hace nada más en esta fase.
func terminar(id: int) -> void:
	var unidad := unidades[id]
	if unidad.lado != fase or not unidad.activa():
		return
	unidad.terminado = true
	_antes.erase(id)
	_despues_de_actuar()


## Termina a todos los que quedan y pasa la fase.
func terminar_fase() -> void:
	if ganador != EN_JUEGO:
		return
	var lado := fase
	for unidad in vivas(lado):
		unidad.terminado = true
	if fase == lado and ganador == EN_JUEGO:
		_pasar_fase()


# --- desarrollo --------------------------------------------------------------

func _despues_de_actuar() -> void:
	_comprobar_fin()
	if ganador == EN_JUEGO and activas().is_empty():
		_pasar_fase()


func _ha_disparado(unidad: Unidad) -> void:
	unidad.disparado = true
	_antes.erase(unidad.id)
	if unidad.es("francotirador"):
		unidad.recarga = Constantes.ESTRATEGIA_FRANCOTIRADOR_CADA - 1
	_despues_de_actuar()


func _pasar_fase() -> void:
	if fase == primero:
		_empezar_fase(1 - primero)
		return
	if turno >= Constantes.ESTRATEGIA_TURNOS_MAXIMOS:
		var vida_0 := vida_total(0)
		var vida_1 := vida_total(1)
		ganador = EMPATE if vida_0 == vida_1 else (0 if vida_0 > vida_1 else 1)
		return
	turno += 1
	_empezar_fase(primero)


## Al empezar su fase: el Francotirador que disparó la anterior recarga y el
## Ingeniero se repara a sí mismo y a los aliados pegados.
func _empezar_fase(lado: int) -> void:
	fase = lado
	registro.append({"turno": turno, "tipo": "fase", "lado": lado})
	_antes.clear()
	for unidad in vivas(lado):
		unidad.movido = false
		unidad.terminado = false
		unidad.recargando = unidad.recarga > 0
		unidad.disparado = unidad.recargando
		if unidad.recarga > 0:
			unidad.recarga -= 1
	for unidad in vivas(lado):
		if not unidad.es("ingeniero"):
			continue
		var reparados: Array[Unidad] = [unidad]
		reparados.append_array(vecinos(unidad))
		for aliado in reparados:
			var reparada: int = mini(Constantes.ESTRATEGIA_INGENIERO_REPARA, aliado.vida_maxima - aliado.vida)
			if reparada > 0:
				aliado.vida += reparada
				registro.append({"turno": turno, "tipo": "reparar", "de": unidad.id, "a": aliado.id, "cantidad": reparada})


func _explotar(atacante: Unidad, casilla: Vector2i) -> void:
	var danos := FuegoEstrategia.impactos_bidon(self, casilla)
	var cadena := FuegoEstrategia.cadena_bidones(mapa, casilla)
	for bidon in cadena:
		mapa.quitar(bidon)
		registro.append({"turno": turno, "tipo": "bidon", "casilla": bidon})
	for bidon in cadena:
		for d in FuegoEstrategia.ALREDEDOR:
			if mapa.danar_muro(bidon + d, Constantes.ESTRATEGIA_BIDON_DANO):
				registro.append({"turno": turno, "tipo": "roto", "casilla": bidon + d})
	for id: int in danos:
		if unidades[id].viva():
			_herir(atacante, unidades[id], danos[id], "area")


## Empuja un bloque una casilla, alejándolo del que dispara. Si choca con un
## tanque le hace daño (y no se mueve); si choca con un bidón, lo revienta.
func _empujar(atacante: Unidad, bloque: Vector2i) -> void:
	var efecto := FuegoEstrategia.efecto_bloque(self, atacante.casilla, bloque)
	var hasta: Vector2i = efecto["hasta"]
	registro.append({"turno": turno, "tipo": "empujar", "de": atacante.id, "casilla": bloque, "hasta": hasta, "hacia": FuegoEstrategia.empuje(atacante.casilla, bloque)})
	if hasta != bloque:
		mapa.trasladar(bloque, hasta)
	if efecto["choque"] >= 0:
		_herir(atacante, unidades[efecto["choque"]], Constantes.ESTRATEGIA_BLOQUE_CHOQUE, "choque")
	elif efecto["bidon"] != Vector2i(-1, -1):
		_explotar(atacante, efecto["bidon"])


func _herir(atacante: Unidad, herido: Unidad, dano: int, lado: String) -> void:
	herido.vida = maxi(0, herido.vida - dano)
	var de: int = atacante.id if atacante != null else -1
	registro.append({"turno": turno, "tipo": "disparo", "de": de, "a": herido.id, "dano": dano, "lado": lado})
	if not herido.viva():
		registro.append({"turno": turno, "tipo": "destruido", "unidad": herido.id})


func _comprobar_fin() -> void:
	var quedan_0 := not vivas(0).is_empty()
	var quedan_1 := not vivas(1).is_empty()
	if quedan_0 and quedan_1:
		return
	ganador = 0 if quedan_0 else (1 if quedan_1 else EMPATE)


## La búsqueda de caminos de ese tanque: {"coste", "previa"} (ver CaminosEstrategia.alcance).
func busqueda(unidad: Unidad) -> Dictionary:
	var enemigos: Dictionary = {}
	var aliados: Dictionary = {}
	for otra in vivas(-1):
		if otra != unidad:
			(aliados if otra.lado == unidad.lado else enemigos)[otra.casilla] = true
	return CaminosEstrategia.alcance(mapa, unidad.casilla, unidad.movimiento(), enemigos, aliados)


# --- montaje -----------------------------------------------------------------

## Crea las unidades de un lado.
func _crear_unidades(colocaciones: Array[ColocacionEstrategia], lado: int) -> void:
	var tanques: Array[TanqueEstrategia] = []
	for colocacion in colocaciones:
		tanques.append(colocacion.tanque)
	var peso := EjercitoEstrategia.peso(tanques)
	var escuadrones := EscuadronesEstrategia.calcular(colocaciones)
	for i in colocaciones.size():
		var unidad := Unidad.new()
		unidad.id = unidades.size()
		unidad.lado = lado
		unidad.tanque = colocaciones[i].tanque
		unidad.casilla = colocaciones[i].casilla
		unidad.mira = colocaciones[i].mira
		unidad.bonus_dano = escuadrones[i]["dano"]
		var multiplicador: float = EjercitoEstrategia.multiplicador_vida(peso) * (1.0 + escuadrones[i]["vida"])
		unidad.vida_maxima = roundi(unidad.dato("vida") * multiplicador)
		unidad.vida = unidad.vida_maxima
		unidades.append(unidad)


## Lanzaminas: al empezar, 2 minas en las casillas de delante (si se puede).
func _sembrar_minas() -> void:
	for unidad in unidades:
		if not unidad.es("lanzaminas"):
			continue
		for k in range(1, Constantes.ESTRATEGIA_MINAS + 1):
			var casilla := unidad.casilla + unidad.mira * k
			if mapa.se_puede_pisar(casilla) and not _ocupada(casilla) and not minas.has(casilla):
				minas[casilla] = unidad.lado
				registro.append({"turno": 0, "tipo": "mina_puesta", "casilla": casilla, "lado": unidad.lado})


func _ocupada(casilla: Vector2i) -> bool:
	for unidad in vivas(-1):
		if unidad.casilla == casilla:
			return true
	return false
