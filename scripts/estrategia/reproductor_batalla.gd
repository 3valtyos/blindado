class_name ReproductorBatalla
extends Node
# Pone en la maqueta los eventos del registro de una batalla del Modo
# Estrategia: movimientos, disparos (la torreta apunta; proyectil, retroceso
# y temblor según el daño), muros que se rompen, bidones que explotan, minas,
# reparaciones y tanques destruidos (con pausa de impacto, «¡DOBLE BAJA!» y
# cámara lenta en la última). aplicar() hace lo mismo sin animar, para
# saltar hasta la jugada clave. Los gestos del disparo están en
# EfectosDisparo y las minas en CapasTablero. Lo usa PantallaBatalla.

const PASO_MOVER: float = 0.2
const PASO_DISPARO: float = 0.32
const PAUSA_IMPACTO: float = 0.07  ## segundos reales casi congelado al destruir
const CAMARA_LENTA: float = 0.3  ## velocidad de la última baja
const CAMARA_LENTA_SEGUNDOS: float = 0.9  ## segundos reales a esa velocidad

var tablero: TableroVista
var hud: HudBatalla
var inicio: Array[Dictionary] = []
var vida: Array[int] = []
var casillas: Array[Vector2i] = []
var _bajas_turno: Dictionary = {}  ## turno -> cuántos cayeron


## Vuelve al principio: fichas en su sitio y vida llena.
func montar(solo_tuyas: bool) -> void:
	tablero.quitar_todas()
	tablero.capas.quitar_minas()
	_bajas_turno.clear()
	vida.clear()
	casillas.clear()
	for id in inicio.size():
		vida.append(inicio[id]["vida"])
		casillas.append(inicio[id]["casilla"])
		if not solo_tuyas or inicio[id]["lado"] == 0:
			poner(id, false)
	hud.preparar(vida)


func poner(id: int, con_rebote: bool) -> void:
	var datos := inicio[id]
	tablero.poner_ficha(id, datos["tanque"], datos["lado"], datos["casilla"], datos["mira"], con_rebote)


## El evento, sin animación (para avanzar rápido).
func aplicar(evento: Dictionary) -> void:
	match evento["tipo"]:
		"mina_puesta":
			if evento["lado"] == 0:
				tablero.capas.poner_mina(evento["casilla"])
		"mover":
			var id: int = evento["unidad"]
			casillas[id] = evento["hasta"]
			if tablero.ficha(id) != null:
				tablero.ficha(id).position = tablero.en_mundo(evento["hasta"])
			tablero.girar_ficha(id, evento["hasta"] - evento["desde"], 0.0)
		"girar":
			tablero.girar_ficha(evento["unidad"], evento["mira"], 0.0)
		"deshacer":
			var id: int = evento["unidad"]
			casillas[id] = evento["hasta"]
			if tablero.ficha(id) != null:
				tablero.ficha(id).position = tablero.en_mundo(evento["hasta"])
			tablero.girar_ficha(id, evento["mira"], 0.0)
		"disparo":
			_herir(evento["a"], -int(evento["dano"]))
		"mina":
			tablero.capas.quitar_mina(evento["casilla"])
		"reparar":
			_herir(evento["a"], int(evento["cantidad"]))
		"destruido":
			tablero.quitar_ficha(evento["unidad"])
			hud.poner_vida(evento["unidad"], 0)
		"roto", "bidon":
			tablero.quitar_obstaculo(evento["casilla"])
		"empujar":
			tablero.deslizar_obstaculo(evento["casilla"], evento["hasta"], 0.0)


## El evento, animado. ultima = es la baja que acaba la batalla.
func mostrar(evento: Dictionary, siguiente: Dictionary, ultima: bool) -> void:
	match evento["tipo"]:
		"mina_puesta", "girar":
			if evento["tipo"] == "girar":
				tablero.girar_ficha(evento["unidad"], evento["mira"], 0.12)
			else:
				aplicar(evento)
		"mover":
			var id: int = evento["unidad"]
			var salto: bool = TableroEstrategia.distancia(evento["desde"], evento["hasta"]) > 1
			var paso: float = PASO_MOVER * (2.0 if salto else 1.0)
			tablero.girar_ficha(id, evento["hasta"] - evento["desde"], 0.08)
			tablero.mover_ficha(id, evento["hasta"], paso)
			casillas[id] = evento["hasta"]
			Sonido.tocar("caja_golpe", -18.0, 1.2 if salto else 1.8)
			await _espera(paso)
			if salto:
				Efectos.cubitos(tablero, tablero.en_mundo(evento["hasta"]), [Paleta.MADERA_LUZ, Paleta.SUELO_CLARO] as Array[Color], 8, 1.2)
				hud.temblor(1.5)
		"deshacer":
			var id: int = evento["unidad"]
			tablero.mover_ficha(id, evento["hasta"], PASO_MOVER * 1.5)
			tablero.girar_ficha(id, evento["mira"], PASO_MOVER * 1.5)
			casillas[id] = evento["hasta"]
			Sonido.tocar("boton", -8.0, 0.8)
			await _espera(PASO_MOVER * 1.5)
		"disparo":
			if siguiente.get("tipo", "") == "girar" and siguiente["unidad"] == evento["de"]:
				tablero.girar_ficha(evento["de"], siguiente["mira"], 0.08)
				await _espera(0.08)
			await _disparo(evento)
		"mina":
			var casilla: Vector2i = evento["casilla"]
			tablero.capas.quitar_mina(casilla)
			Efectos.onda(tablero, tablero.en_mundo(casilla), 1.2, Paleta.BRASA)
			Efectos.cubitos(tablero, tablero.en_mundo(casilla), [Paleta.BRASA, Paleta.SUELO_CLARO] as Array[Color], 16, 2.0)
			Sonido.tocar("explosion", -6.0, 1.3)
			hud.flotar(casilla, "¡MINA!", Paleta.BRASA)
		"reparar":
			var a: int = evento["a"]
			_herir(a, int(evento["cantidad"]))
			hud.flotar(casillas[a], "+%d" % evento["cantidad"], Paleta.SOLDADURA)
			Sonido.tocar("boton", -10.0, 1.6)
			await _espera(0.15)
		"destruido":
			await _destruir(evento, ultima)
		"objeto":
			await _disparo_a_objeto(evento)
		"roto":
			var donde := tablero.en_mundo(evento["casilla"])
			tablero.quitar_obstaculo(evento["casilla"])
			Efectos.cubitos(tablero, donde, [Paleta.ACERO_MEDIO, Paleta.ACERO_SOMBRA, Paleta.ACERO_LUZ] as Array[Color], 20, 2.2)
			Sonido.tocar("explosion", -8.0, 1.6)
			hud.flotar(evento["casilla"], "¡ROTO!", Paleta.ACERO_LUZ)
			hud.temblor(2.0)
			await _espera(0.2)
		"empujar":
			await _empujar(evento)
		"bidon":
			var donde := tablero.en_mundo(evento["casilla"]) + Vector3.UP * 0.3
			tablero.quitar_obstaculo(evento["casilla"])
			Efectos.onda(tablero, donde, 1.6, Paleta.BRASA)
			Efectos.cubitos(tablero, donde, [Paleta.BRASA, Paleta.ORO_LUZ, Paleta.ROJO_MEDIO] as Array[Color], 26, 3.0)
			Efectos.marca_quemada(tablero, donde)
			Sonido.tocar("explosion", -2.0, 0.9)
			hud.temblor(4.5)
			await _espera(0.18)


## El bloque recibe el disparo y sale deslizando (o se queda si choca).
func _empujar(evento: Dictionary) -> void:
	var desde: Vector2i = evento["casilla"]
	var hasta: Vector2i = evento["hasta"]
	await _disparo_a_objeto({"de": evento["de"], "casilla": desde, "dano": 0})
	if hasta == desde:
		hud.flotar(desde, "¡CLONC!", Paleta.ACERO_LUZ)
		hud.temblor(2.5)
	else:
		tablero.deslizar_obstaculo(desde, hasta, 0.18)
		Sonido.tocar("caja_golpe", -6.0, 0.7)
		Efectos.cubitos(tablero, tablero.en_mundo(desde), [Paleta.ACERO_MEDIO, Paleta.SUELO_CLARO] as Array[Color], 10, 1.4)
		hud.temblor(2.0)
		await _espera(0.2)


func _disparo(evento: Dictionary) -> void:
	var de: int = evento["de"]
	var a: int = evento["a"]
	var lado: String = evento["lado"]
	var destino := tablero.en_mundo(casillas[a]) + Vector3.UP * 0.3
	if de >= 0 and lado not in ["area", "choque"]:
		hud.marcadores.rastro(casillas[de], casillas[a], Paleta.AZUL_LUZ if inicio[de]["lado"] == 0 else Paleta.ROJO_LUZ)
		var tirador := tablero.modelo_de(de)
		var desde := tablero.en_mundo(casillas[de]) + Vector3.UP * 0.3
		if tirador != null and tirador.is_inside_tree():
			await EfectosDisparo.apuntar(tirador, destino)
			desde = tirador.canon_punta.global_position
			Efectos.fogonazo(tablero, desde, (destino - desde).normalized())
		EfectosDisparo.retroceso(tablero.ficha(de), tablero.en_mundo(casillas[de]), destino)
		var es_mortero: bool = inicio[de]["tanque"].tipo == "mortero"
		Sonido.tocar("disparo", -6.0, 0.8 if es_mortero else 1.1)
		await EfectosDisparo.proyectil(tablero, desde, destino, es_mortero)
	var modelo := tablero.modelo_de(a)
	if modelo != null and modelo.is_inside_tree():
		AspectoTanque.destello(modelo, false)
	Efectos.chispa(tablero, destino)
	_herir(a, -int(evento["dano"]))
	hud.temblor(clampf(float(evento["dano"]) / 12.0, 0.5, 4.0))
	var color: Color = {"frente": Paleta.ACERO_LUZ, "lado": Paleta.BLANCO, "espalda": Paleta.ROJO_LUZ, "area": Paleta.ORO_LUZ, "mina": Paleta.BRASA, "cobertura": Paleta.ARENA_LUZ, "choque": Paleta.ORO_LUZ}.get(lado, Paleta.BLANCO)
	var texto := "-%d" % evento["dano"]
	if lado == "espalda":
		texto += " ¡ESPALDA!"
	elif lado == "frente":
		texto += " BLINDADO"
	elif lado == "cobertura":
		texto += " A CUBIERTO"
	elif lado == "choque":
		texto += " ¡CHOQUE!"
	hud.flotar(casillas[a], texto, color)
	await _espera(PASO_DISPARO * (0.4 if lado == "area" else 1.0))


## Disparo a un muro o a un bidón: la torreta apunta, sale la bala y, si es
## un muro, se ve cuánto le has quitado.
func _disparo_a_objeto(evento: Dictionary) -> void:
	var de: int = evento["de"]
	var casilla: Vector2i = evento["casilla"]
	var destino := tablero.en_mundo(casilla) + Vector3.UP * 0.3
	var tirador := tablero.modelo_de(de)
	var desde := tablero.en_mundo(casillas[de]) + Vector3.UP * 0.3
	if tirador != null and tirador.is_inside_tree():
		await EfectosDisparo.apuntar(tirador, destino)
		desde = tirador.canon_punta.global_position
		Efectos.fogonazo(tablero, desde, (destino - desde).normalized())
	EfectosDisparo.retroceso(tablero.ficha(de), tablero.en_mundo(casillas[de]), destino)
	var es_mortero: bool = inicio[de]["tanque"].tipo == "mortero"
	Sonido.tocar("disparo", -6.0, 0.8 if es_mortero else 1.1)
	await EfectosDisparo.proyectil(tablero, desde, destino, es_mortero)
	Efectos.chispa(tablero, destino)
	if int(evento["dano"]) > 0:
		hud.flotar(casilla, "-%d" % evento["dano"], Paleta.ACERO_LUZ)
		var muro := tablero.obstaculo(casilla)
		if muro != null:
			var sitio := muro.position
			var golpe := muro.create_tween()
			golpe.tween_property(muro, "position", sitio + Vector3(0.06, 0, 0), 0.04)
			golpe.tween_property(muro, "position", sitio, 0.1)
		await _espera(PASO_DISPARO * 0.6)


## Gira la torreta hacia el objetivo (el casco no se mueve al disparar).
func _destruir(evento: Dictionary, ultima: bool) -> void:
	var id: int = evento["unidad"]
	var nodo := tablero.ficha(id)
	var donde := nodo.position if nodo != null else Vector3.ZERO
	var equipo: int = inicio[id]["lado"]
	# pausa de impacto: casi congelado un instante (y más lento si es la última)
	var velocidad: float = Engine.time_scale
	Engine.time_scale = velocidad * 0.05
	await get_tree().create_timer(PAUSA_IMPACTO, true, false, true).timeout
	Engine.time_scale = velocidad * (CAMARA_LENTA if ultima else 1.0)
	Efectos.explosion_tanque(tablero, donde, AspectoTanque.colores_de_explosion(equipo, "oliva" if equipo == 0 else "arena"))
	Efectos.marca_quemada(tablero, donde)
	Sonido.tocar("explosion")
	hud.temblor(5.0 if ultima else 3.0)
	tablero.quitar_ficha(id)
	hud.poner_vida(id, 0)
	var turno: int = evento["turno"]
	_bajas_turno[turno] = _bajas_turno.get(turno, 0) + 1
	if _bajas_turno[turno] == 2:
		Estilo.anuncio(hud.raiz, "¡DOBLE BAJA!", Paleta.BRASA, 60, 0.7)
		Sonido.tocar("revelar_maestra", -6.0)
	if ultima:
		await get_tree().create_timer(CAMARA_LENTA_SEGUNDOS, true, false, true).timeout
		Engine.time_scale = velocidad
	else:
		await _espera(0.45)


func _herir(id: int, cambio: int) -> void:
	vida[id] = clampi(vida[id] + cambio, 0, inicio[id]["vida"])
	hud.poner_vida(id, vida[id])


func _espera(segundos: float) -> Signal:
	return get_tree().create_timer(segundos).timeout
