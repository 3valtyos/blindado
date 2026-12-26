class_name FichaTipo
extends CanvasLayer
# Ficha grande de un tipo de tanque: se abre con la «!» de su carta. Muestra
# el modelo girando, sus números, qué tiene de especial, un consejo, su
# papel y a quién gana o contra quién sufre. Se cierra con un clic, la X o ESC.

const ANCHO: int = 344
const ALTO: int = 214

var tanque: TanqueEstrategia
var _caja: Control


static func abrir(desde: Node, p_tanque: TanqueEstrategia) -> FichaTipo:
	var ficha := FichaTipo.new()
	ficha.tanque = p_tanque
	ficha.layer = 60
	desde.get_tree().root.add_child(ficha)
	return ficha


func _ready() -> void:
	var fondo := ColorRect.new()
	fondo.color = Color(Paleta.CONTORNO, 0.78)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.gui_input.connect(_al_tocar_fondo)
	add_child(fondo)

	var pantalla: Vector2 = get_viewport().get_visible_rect().size
	var maestro := tanque.es_maestro()
	var borde: Color = Paleta.ORO_MEDIO if maestro else Paleta.ACERO_LUZ
	_caja = Panel.new()
	_caja.add_theme_stylebox_override("panel", Estilo.panel(Paleta.SUELO_OSCURO, borde, 2))
	_caja.size = Vector2(ANCHO, ALTO)
	_caja.position = ((pantalla - _caja.size) / 2.0).round()
	_caja.pivot_offset = _caja.size / 2.0
	add_child(_caja)

	var franja := Estilo.franja_peligro(4)
	franja.position = Vector2(2, 2)
	franja.size = Vector2(ANCHO - 4, 4)
	_caja.add_child(franja)

	# columna izquierda: el modelo sobre un pedestal y sus números
	var pedestal := Panel.new()
	pedestal.add_theme_stylebox_override("panel", Estilo.panel(Paleta.SUELO_CLARO, Paleta.ACERO_SOMBRA))
	pedestal.position = Vector2(8, 12)
	pedestal.size = Vector2(116, 112)
	_caja.add_child(pedestal)
	var visor := VisorModelo.new()
	visor.tamano_camara = 3.4
	visor.altura_mirada = 0.55
	visor.velocidad_giro = 0.7
	visor.position = Vector2(10, 14)
	visor.size = Vector2(112, 108)
	visor.poner_nodo(TarjetaTanque.modelo(tanque, 0))
	_caja.add_child(visor)
	var datos := tanque.datos()
	var alcance: String = "%d" % datos["alcance"] if datos["alcance_min"] <= 1 else "%d-%d" % [datos["alcance_min"], datos["alcance"]]
	var y: float = 130.0
	for fila: Array in [["VIDA", str(datos["vida"]), Paleta.OLIVA_LUZ], ["DAÑO", str(datos["dano"]), Paleta.ROJO_LUZ], ["ALCANCE", alcance, Paleta.AZUL_LUZ], ["SE MUEVE", str(datos["velocidad"] + Constantes.ESTRATEGIA_MOVIMIENTO_EXTRA), Paleta.ACERO_LUZ]]:
		_texto(fila[0], Vector2(10, y), 70, Paleta.ACERO_LUZ)
		var cifra := _texto(fila[1], Vector2(10, y), 112, fila[2])
		cifra.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += 13.0
	var pie := _texto("NIVEL %d · %d t" % [tanque.nivel, tanque.peso], Vector2(10, 186), 112, Paleta.ORO_LUZ if maestro else Paleta.ARENA_LUZ)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# columna derecha: el texto
	var x: float = 134.0
	var ancho: float = ANCHO - x - 10.0
	var nombre := Estilo.etiqueta_sombra(tanque.nombre().to_upper(), Estilo.LETRA_TITULO, Paleta.ORO_LUZ if maestro else Paleta.BLANCO)
	nombre.position = Vector2(x, 8)
	_caja.add_child(nombre)
	var textos := TextosTipo.de(tanque.tipo)
	y = 38.0
	y = _bloque("ESPECIAL", textos["especial"], Vector2(x, y), ancho, Paleta.ORO_LUZ if maestro else Paleta.ARENA_LUZ)
	if maestro:
		y = _bloque("", TextosTipo.nota_maestro(), Vector2(x, y - 4), ancho, Paleta.ORO_LUZ)
	y = _bloque("CONSEJO", textos["consejo"], Vector2(x, y), ancho, Paleta.AZUL_LUZ)
	_texto("PAPEL", Vector2(x, y), ancho, Paleta.ACERO_LUZ)
	var papel := _texto(textos["papel"], Vector2(x, y), ancho, Paleta.BLANCO)
	papel.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	y += 14.0
	_texto("GANA A", Vector2(x, y), ancho, Paleta.ACERO_LUZ)
	var gana := _texto(textos["gana"], Vector2(x, y), ancho, Paleta.OLIVA_LUZ)
	gana.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	y += 13.0
	_texto("SUFRE CON", Vector2(x, y), ancho, Paleta.ACERO_LUZ)
	var sufre := _texto(textos["sufre"], Vector2(x, y), ancho, Paleta.ROJO_LUZ)
	sufre.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var cerrar := Estilo.boton("X", Paleta.ROJO_SOMBRA)
	cerrar.position = Vector2(ANCHO - 26, 10)
	cerrar.pressed.connect(cerrar_ficha)
	_caja.add_child(cerrar)

	_caja.scale = Vector2(0.6, 0.6)
	_caja.modulate.a = 0.0
	var entrada := _caja.create_tween().set_parallel()
	entrada.tween_property(_caja, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	entrada.tween_property(_caja, "modulate:a", 1.0, 0.12)
	Sonido.tocar("carta", -4.0, 1.2)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		cerrar_ficha()


func _al_tocar_fondo(event: InputEvent) -> void:
	var boton := event as InputEventMouseButton
	if boton != null and boton.pressed:
		cerrar_ficha()


func cerrar_ficha() -> void:
	if is_queued_for_deletion():
		return
	Sonido.tocar("boton", -8.0, 0.8)
	queue_free()


func _texto(texto: String, posicion: Vector2, ancho: float, color: Color) -> Label:
	var etiqueta := Estilo.etiqueta_sombra(texto, Estilo.LETRA, color)
	etiqueta.position = posicion
	etiqueta.size.x = ancho
	etiqueta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.add_child(etiqueta)
	return etiqueta


## Un título pequeño y un párrafo que se parte en líneas; devuelve la y de debajo.
func _bloque(titulo: String, texto: String, posicion: Vector2, ancho: float, color: Color) -> float:
	var y: float = posicion.y
	if not titulo.is_empty():
		_texto(titulo, Vector2(posicion.x, y), ancho, color)
		y += 12.0
	var parrafo := Estilo.etiqueta(texto, Estilo.LETRA, Paleta.BLANCO)
	parrafo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parrafo.position = Vector2(posicion.x, y)
	parrafo.size = Vector2(ancho, 0)
	parrafo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caja.add_child(parrafo)
	var lineas: int = maxi(parrafo.get_line_count(), 1)
	return y + lineas * 12.0 + 6.0
