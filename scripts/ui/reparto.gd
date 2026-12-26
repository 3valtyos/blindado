class_name Reparto
extends Control
# Fase 1 — El reparto (docs/reglamento.md), con calma:
# 1. La caja de suministros baja en paracaídas, cae, tiembla y salta la tapa.
# 2. Salen 4 piezas tapadas y se convierten en las cartas.
# 3. Cada pieza se descubre al TOCARLA (o con ESPACIO): pista dorada si es
#    Maestra, giro con su nombre en grande y recuento del peso con
#    "¡ACOPLE!" / "¡TRÍPODE!".
# 4. Antes de la última sale una pregunta según lo que te falta.
# Al terminar, el botón AL TALLER (o ESPACIO) pasa a la fase siguiente.

signal terminado

const ALTURA_INICIAL: float = 7.0
const ALTURA_SUELTA: float = 1.4  ## aquí la caja suelta el paracaídas.
const ALTO_CAJA: float = 10.0 / 8.0

var partida: EstadoPartida
var indice_jugador: int = 0

var cartas: Array[CartaPieza] = []
var _cabecera: PanelContainer
var _peso: BarraPeso
var _visor: VisorModelo
var _piezas: Array[Pieza] = []
var _roles: Array[String] = []
var _reveladas: Array[Pieza] = []
var _peso_actual: int = 0
var _puede_tocar: bool = false
var _revelando: bool = false
var _latido: Tween
var _boton_seguir: Button
var _terminado: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if partida == null:
		# Escena suelta (para probar): partida nueva.
		partida = EstadoPartida.new()
		partida.repartir()
	_piezas = partida.jugadores[indice_jugador].piezas
	_roles = CalculoTanque.roles(_piezas)
	_cabecera = Estilo.montar_pantalla(self, "LLEGA EL SUMINISTRO", "REPARTO")
	# la cabecera por encima del visor 3D
	move_child(_cabecera, get_child_count() - 1)

	_visor = VisorModelo.new()
	_visor.girar = false
	_visor.tamano_camara = 9.0
	_visor.altura_mirada = 0.6
	_visor.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_visor)
	move_child(_visor, 1)
	_montar_zona_de_aterrizaje()

	PantallaPiezas.crear_cartas(self, cartas)
	for carta in cartas:
		carta.visible = false
		carta.pulsada.connect(_al_tocar)
		carta.mouse_entered.connect(_al_pasar.bind(carta, true))
		carta.mouse_exited.connect(_al_pasar.bind(carta, false))
	_peso = PantallaPiezas.crear_peso(self)
	_peso.modulate.a = 0.0
	PantallaPiezas.crear_rivales(self, partida, indice_jugador)

	_boton_seguir = Estilo.boton("AL TALLER >", Paleta.OLIVA_SOMBRA)
	_boton_seguir.visible = false
	_boton_seguir.pressed.connect(_terminar)
	add_child(_boton_seguir)
	_boton_seguir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	_secuencia.call_deferred()


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	if tecla.physical_keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		if _boton_seguir.visible:
			_terminar()
			return
		for carta in cartas:
			if not carta.revelada:
				_al_tocar(carta)
				return


func _esperar(segundos: float) -> void:
	await get_tree().create_timer(segundos, false).timeout


func _secuencia() -> void:
	await _llegada_de_la_caja()
	await _mostrar_cartas()
	Estilo.cambiar_cabecera(_cabecera, "TOCA UNA PIEZA PARA DESCUBRIRLA", "TUS PIEZAS")
	_puede_tocar = true


# --- la caja -------------------------------------------------------------------

func _malla(ruta: String) -> MeshInstance3D:
	var malla := MeshInstance3D.new()
	malla.mesh = load(ruta)
	malla.material_override = load("res://shaders/voxel.tres")
	_visor.pivote.add_child(malla)
	return malla


func _montar_zona_de_aterrizaje() -> void:
	var losa := MeshInstance3D.new()
	var caja := BoxMesh.new()
	caja.size = Vector3(12, 0.3, 12)
	losa.mesh = caja
	losa.position.y = -0.15
	losa.material_override = load("res://scenes/guerra/suelo_material.tres")
	_visor.pivote.add_child(losa)
	# una cruz pintada en el suelo marca dónde cae la caja
	for giro in [45.0, -45.0]:
		var franja := MeshInstance3D.new()
		var plano := BoxMesh.new()
		plano.size = Vector3(3.2, 0.01, 0.35)
		var pintura := StandardMaterial3D.new()
		pintura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pintura.albedo_color = Paleta.ORO_SOMBRA
		plano.material = pintura
		franja.mesh = plano
		franja.position.y = 0.006
		franja.rotation_degrees.y = giro
		_visor.pivote.add_child(franja)


func _llegada_de_la_caja() -> void:
	var sombra := MeshInstance3D.new()
	var disco := CylinderMesh.new()
	disco.top_radius = 1.0
	disco.bottom_radius = 1.0
	disco.height = 0.01
	disco.radial_segments = 16
	var material_sombra := StandardMaterial3D.new()
	material_sombra.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_sombra.albedo_color = Paleta.CONTORNO
	disco.material = material_sombra
	sombra.mesh = disco
	sombra.position.y = 0.012
	sombra.scale = Vector3(0.2, 1.0, 0.2)
	_visor.pivote.add_child(sombra)

	var bulto := Node3D.new()  # la caja con su tapa
	_visor.pivote.add_child(bulto)
	bulto.position.y = ALTURA_INICIAL
	var cuerpo := _malla("res://assets/modelos/caja_cuerpo.obj")
	cuerpo.reparent(bulto, false)
	var tapa := _malla("res://assets/modelos/caja_tapa.obj")
	tapa.reparent(bulto, false)
	tapa.position.y = ALTO_CAJA
	var paracaidas := _malla("res://assets/modelos/paracaidas.obj")
	paracaidas.position.y = ALTURA_INICIAL + ALTO_CAJA + 0.125

	# 1. baja en paracaídas, balanceándose (la cámara la sigue y se acerca)
	var descenso: float = Constantes.REPARTO_DESCENSO_CAJA_SEGUNDOS
	_visor.camara.v_offset = 2.6
	var acercar := create_tween().set_parallel()
	acercar.tween_property(_visor.camara, "v_offset", 0.0, descenso + 0.6).set_trans(Tween.TRANS_SINE)
	acercar.tween_property(_visor.camara, "size", 6.0, descenso + 0.6).set_trans(Tween.TRANS_SINE)
	var bajar := create_tween().set_parallel()
	bajar.tween_property(bulto, "position:y", ALTURA_SUELTA, descenso).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_OUT
	)
	bajar.tween_property(paracaidas, "position:y", ALTURA_SUELTA + ALTO_CAJA + 0.125, descenso).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_OUT)
	bajar.tween_property(sombra, "scale", Vector3(0.75, 1.0, 0.75), descenso)
	var vaiven := create_tween()
	for i in 4:
		var lado: float = 7.0 if i % 2 == 0 else -7.0
		vaiven.tween_property(bulto, "rotation_degrees:z", lado * (1.0 - i * 0.2), descenso / 4.0).set_trans(
			Tween.TRANS_SINE
		)
		vaiven.parallel().tween_property(paracaidas, "rotation_degrees:z", lado * 0.6, descenso / 4.0).set_trans(
			Tween.TRANS_SINE
		)
	vaiven.tween_property(bulto, "rotation_degrees:z", 0.0, 0.15)
	await bajar.finished

	# 2. suelta el paracaídas y cae el último tramo
	var vuelo := create_tween().set_parallel()
	vuelo.tween_property(paracaidas, "position", paracaidas.position + Vector3(-2.5, 4.0, -2.5), 1.6).set_ease(
		Tween.EASE_IN
	)
	vuelo.tween_property(paracaidas, "scale", Vector3.ONE * 0.2, 1.6).set_ease(Tween.EASE_IN)
	vuelo.chain().tween_callback(paracaidas.queue_free)
	var caer := create_tween().set_parallel()
	caer.tween_property(bulto, "position:y", 0.0, Constantes.REPARTO_CAIDA_CAJA_SEGUNDOS).set_trans(
		Tween.TRANS_QUAD
	).set_ease(Tween.EASE_IN)
	caer.tween_property(sombra, "scale", Vector3(0.95, 1.0, 0.95), Constantes.REPARTO_CAIDA_CAJA_SEGUNDOS)
	await caer.finished

	# 3. golpe contra el suelo: aplastamiento, polvo y temblor
	Sonido.tocar("caja_golpe")
	_temblor_camara(0.18, 0.35)
	var polvo: Array[Color] = [Paleta.ARENA_SOMBRA, Paleta.ARENA_MEDIO, Paleta.MADERA_LUZ]
	Efectos.cubitos(_visor.pivote, Vector3(0, 0.1, 0), polvo, 26, 2.6)
	bulto.scale = Vector3(1.18, 0.78, 1.18)
	var rebote := create_tween()
	rebote.tween_property(bulto, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await _esperar(0.8)

	# 4. tiembla cada vez más fuerte...
	var tiempo_sacudida: float = Constantes.REPARTO_SACUDIDAS_SEGUNDOS
	for golpe in 3:
		Sonido.tocar("caja_crujido", -6.0 + golpe * 2.0)
		var fuerza: float = 4.0 + golpe * 4.0
		var sacudida := create_tween()
		for paso in 4:
			sacudida.tween_property(
				bulto, "rotation_degrees:z", fuerza * (1.0 if paso % 2 == 0 else -1.0), tiempo_sacudida / 20.0
			)
		sacudida.tween_property(bulto, "rotation_degrees:z", 0.0, tiempo_sacudida / 20.0)
		await sacudida.finished
		await _esperar(tiempo_sacudida / 5.0)

	# 5. ¡salta la tapa! con un destello de cubitos dorados
	Sonido.tocar("caja_abre")
	_temblor_camara(0.12, 0.25)
	var brillo: Array[Color] = [Paleta.ORO_LUZ, Paleta.BLANCO, Paleta.ORO_MEDIO]
	Efectos.cubitos(_visor.pivote, Vector3(0, ALTO_CAJA, 0), brillo, 30, 5.0)
	tapa.reparent(_visor.pivote)
	var destino_tapa := Vector3(-2.2, 0.0, -1.4)
	var arco := create_tween().set_parallel()
	arco.tween_property(tapa, "position:x", destino_tapa.x, 0.9)
	arco.tween_property(tapa, "position:z", destino_tapa.z, 0.9)
	arco.tween_property(tapa, "rotation:x", TAU * 2.0, 0.9)
	var altura := create_tween()
	altura.tween_property(tapa, "position:y", 3.4, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	altura.tween_property(tapa, "position:y", destino_tapa.y, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(
		Tween.EASE_IN
	)
	altura.tween_callback(Sonido.tocar.bind("caja_golpe", -10.0))
	await _esperar(0.35)

	# 6. salen las 4 piezas tapadas, una a una, y caen en fila delante
	var derecha := Vector3(1, 0, -1).normalized()  # derecha de la pantalla
	var delante := Vector3(1, 0, 1).normalized()  # hacia la cámara
	for i in 4:
		var tapada := _malla("res://assets/modelos/pieza_tapada.obj")
		tapada.position = Vector3(0, 0.4, 0)
		tapada.scale = Vector3.ONE * 0.85
		var destino := delante * 1.9 + derecha * (i - 1.5) * 1.75
		var salto: float = Constantes.REPARTO_SALTO_PIEZA_SEGUNDOS
		var tiro := create_tween().set_parallel()
		tiro.tween_property(tapada, "position:x", destino.x, salto)
		tiro.tween_property(tapada, "position:z", destino.z, salto)
		tiro.tween_property(tapada, "rotation:y", TAU, salto)
		var parabola := create_tween()
		parabola.tween_property(tapada, "position:y", 2.6, salto * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_OUT
		)
		parabola.tween_property(tapada, "position:y", 0.0, salto * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(
			Tween.EASE_IN
		)
		parabola.tween_property(tapada, "position:y", 0.25, 0.1).set_ease(Tween.EASE_OUT)
		parabola.tween_property(tapada, "position:y", 0.0, 0.1).set_ease(Tween.EASE_IN)
		Sonido.tocar("pieza_sale", -4.0, 0.9 + i * 0.08)
		await _esperar(salto * 0.6)
	await _esperar(0.9)


func _temblor_camara(fuerza: float, segundos: float) -> void:
	var camara := _visor.camara
	var tween := create_tween()
	var pasos: int = 6
	for i in pasos:
		var f: float = fuerza * (1.0 - float(i) / pasos)
		tween.tween_property(camara, "h_offset", f * (1.0 if i % 2 == 0 else -1.0), segundos / pasos)
	tween.tween_property(camara, "h_offset", 0.0, 0.03)


func _mostrar_cartas() -> void:
	var oscurecer := create_tween()
	oscurecer.tween_property(_visor, "modulate", Color(0.3, 0.3, 0.34), 0.6)
	oscurecer.parallel().tween_property(_peso, "modulate:a", 1.0, 0.6)
	for i in cartas.size():
		var carta := cartas[i]
		var destino_y: float = carta.position.y
		carta.position.y = 300.0
		carta.visible = true
		var subir := create_tween()
		subir.tween_interval(0.15 * i)
		subir.tween_callback(Sonido.tocar.bind("carta", -8.0, 0.9 + 0.06 * i))
		subir.tween_property(carta, "position:y", destino_y, 0.55).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
	await _esperar(0.15 * cartas.size() + 0.6)


# --- descubrir las piezas -------------------------------------------------------

func _al_pasar(carta: CartaPieza, dentro: bool) -> void:
	if _puede_tocar and not _revelando:
		carta.resaltar(dentro)


func _al_tocar(carta: CartaPieza) -> void:
	if not _puede_tocar or _revelando or carta.revelada:
		return
	_revelando = true
	var i: int = cartas.find(carta)
	var pieza: Pieza = _piezas[i]
	carta.resaltar(false)
	var es_la_ultima: bool = _reveladas.size() == _piezas.size() - 1
	if es_la_ultima:
		if _latido != null:
			_latido.kill()
			carta.scale = Vector2.ONE
		Sonido.tocar("tension")
		await carta.temblar(Constantes.REPARTO_ULTIMA_PIEZA_SEGUNDOS).finished
	Sonido.tocar("revelar_maestra" if pieza.es_maestra() else "revelar")
	await carta.revelar(pieza, _roles[i]).finished
	Estilo.anuncio(
		self,
		"¡%s! · NIVEL %d · %d T" % [pieza.nombre.to_upper(), pieza.nivel, pieza.peso],
		Paleta.ORO_LUZ if pieza.es_maestra() else Paleta.BLANCO,
		120,
		0.9
	)
	_reveladas.append(pieza)
	_peso_actual += pieza.peso
	_peso.poner_peso(_peso_actual, true, Constantes.REPARTO_RECUENTO_SEGUNDOS)
	var acople := _anuncio_de_acople(_reveladas)
	if acople != "":
		Sonido.tocar("acople")
		Estilo.anuncio(self, acople, Paleta.AZUL_LUZ, 146, 1.0)
	await _esperar(Constantes.REPARTO_RECUENTO_SEGUNDOS + 0.5)
	_revelando = false

	var quedan: int = _piezas.size() - _reveladas.size()
	if quedan == 1:
		_preparar_la_ultima()
	elif quedan == 0:
		_todo_descubierto()


func _preparar_la_ultima() -> void:
	Estilo.cambiar_cabecera(_cabecera, "LA ÚLTIMA PIEZA...", _pregunta_para_la_ultima(_reveladas))
	for carta in cartas:
		if not carta.revelada:
			_latido = create_tween().set_loops()
			_latido.tween_property(carta, "scale", Vector2(1.05, 1.05), 0.45).set_trans(Tween.TRANS_SINE)
			_latido.tween_property(carta, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_SINE)


func _todo_descubierto() -> void:
	Estilo.cambiar_cabecera(_cabecera, "ASÍ QUEDA", "TU TANQUE")
	_boton_seguir.visible = true
	_boton_seguir.modulate.a = 0.0
	var aparecer := create_tween()
	aparecer.tween_interval(0.4)
	aparecer.tween_property(_boton_seguir, "modulate:a", 1.0, 0.4)
	_boton_seguir.pivot_offset = _boton_seguir.size / 2.0
	var latido := create_tween().set_loops()
	latido.tween_property(_boton_seguir, "scale", Vector2(1.06, 1.06), 0.5).set_trans(Tween.TRANS_SINE)
	latido.tween_property(_boton_seguir, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE)


func _terminar() -> void:
	if _terminado:
		return
	_terminado = true
	Sonido.tocar("boton")
	terminado.emit()


## "¡ACOPLE!", "¡TRÍPODE!" o "¡DOBLE ACOPLE!" si la última pieza ha formado
## un grupo nuevo; "" si no.
func _anuncio_de_acople(reveladas: Array[Pieza]) -> String:
	var antes: Array[Pieza] = reveladas.slice(0, reveladas.size() - 1)
	var ahora := Acoples.calcular(reveladas)
	var previo := Acoples.calcular(antes)
	if ahora.tiene_turbo and not previo.tiene_turbo:
		return "¡DOBLE ACOPLE!"
	var cantidad := 0
	for pieza in reveladas:
		if pieza.nivel == reveladas.back().nivel:
			cantidad += 1
	if cantidad == 3:
		return "¡TRÍPODE!"
	if cantidad == 2:
		return "¡ACOPLE!"
	return ""


## La pregunta antes de la última pieza, según lo que te falta.
func _pregunta_para_la_ultima(reveladas: Array[Pieza]) -> String:
	var peso: int = 0
	var niveles: Dictionary = {}
	for pieza in reveladas:
		peso += pieza.peso
		niveles[pieza.nivel] = niveles.get(pieza.nivel, 0) + 1
	var falta: int = Constantes.PESO_PERFECTO - peso
	if Constantes.NIVELES_PESOS.has(falta):
		return "¿31 TONELADAS?"
	for nivel in niveles:
		if niveles[nivel] >= 2:
			return "¿DOBLE ACOPLE?"
	return "¿ACOPLE?"
