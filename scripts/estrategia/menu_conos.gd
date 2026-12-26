class_name MenuConos
extends Control
# Las acciones de un tanque en la batalla en un abanico de tres conos sin
# punta (sectores de anillo casi pegados) al lado del tanque, con el lado
# estrecho hacia él: MOVER (o DESHACER si ya se movió y aún no disparó),
# DISPARAR y TERMINAR. Dentro de cada uno, un plano de cine con tu tanque de
# verdad (PlanosAccion) y, en la punta, su dibujito (IconosAcciones) para
# reconocerlo de un vistazo. Al abrirse se despliegan uno tras otro; con el
# ratón encima, ese crece con un rebote, su plano se anima y sale su nombre;
# los otros encogen y se oscurecen. También con las teclas 1, 2 y 3.

signal elegido(accion: String)
signal asomado(accion: String)  ## "" cuando el ratón sale de los conos

const GRANDE: float = 1.25
const PEQUENO: float = 0.85
const PASO_ANIMACION: float = 0.09  ## segundos por fotograma del dibujo
const COLORES: Dictionary = {
	"mover": [Paleta.AZUL_SOMBRA, Paleta.AZUL_MEDIO, Paleta.AZUL_LUZ],
	"deshacer": [Paleta.ORO_SOMBRA, Paleta.ORO_MEDIO, Paleta.ORO_LUZ],
	"disparar": [Paleta.ROJO_SOMBRA, Paleta.ROJO_MEDIO, Paleta.ROJO_LUZ],
	"terminar": [Paleta.OLIVA_SOMBRA, Paleta.OLIVA_MEDIO, Paleta.OLIVA_LUZ],
}
const NOMBRES: Dictionary = {"mover": "MOVER", "deshacer": "DESHACER", "disparar": "DISPARAR", "terminar": "TERMINAR"}

var _acciones: Array[String] = ["mover", "disparar", "terminar"]
var _disponibles: Dictionary = {}  ## acción -> bool
var _encima: int = -1
var _fotograma: int = 0
var _reloj: float = 0.0
var _nombre: Label
var _numeros: Array[Label] = []
var _tween: Tween
var _planos: PlanosAccion
var _abanico := AbanicoConos.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for i in 3:
		var numero := Estilo.etiqueta_sombra(str(i + 1), Estilo.LETRA, Paleta.BLANCO)
		numero.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(numero)
		_numeros.append(numero)
	_nombre = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.BLANCO)
	_nombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nombre)
	_planos = PlanosAccion.new()
	add_child(_planos)


## Abre el abanico junto a "junto_a" (un punto de la pantalla), hacia la
## derecha salvo si no cabe, con los planos de "tanque". Con "deshacer", el
## primer cono es DESHACER.
func abrir(junto_a: Vector2, disponibles: Dictionary, tanque: TanqueEstrategia, deshacer: bool = false) -> void:
	_acciones.assign(["deshacer" if deshacer else "mover", "disparar", "terminar"])
	_disponibles = disponibles
	_encima = -1
	_abanico.tam.assign([1.0, 1.0, 1.0])
	_abanico.apertura.assign([0.0, 0.0, 0.0])
	_planos.preparar(tanque)
	_abanico.centro = junto_a.round()
	_abanico.izquierda = junto_a.x > get_viewport_rect().size.x - AbanicoConos.RADIO_FUERA * GRANDE - 50.0
	visible = true
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	for i in 3:
		_tween.tween_method(_poner_apertura.bind(i), 0.0, 1.0, 0.22).set_delay(0.05 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sonido.tocar("boton", -14.0, 1.5)
	_actualizar_textos()


## Lo lleva a otro punto sin volver a desplegarlo (si gira la cámara).
func seguir(junto_a: Vector2) -> void:
	_abanico.centro = junto_a.round()
	_actualizar_textos()
	queue_redraw()


func centro() -> Vector2:
	return _abanico.centro


func cerrar() -> void:
	visible = false
	_encima = -1
	_planos.dormir()


## ¿Está el ratón sobre algún cono? (para que no cuente como clic en el tablero)
func tapa(punto: Vector2) -> bool:
	return visible and _opcion_en(punto) >= 0


func _process(delta: float) -> void:
	if not visible:
		return
	_reloj += delta
	if _reloj >= PASO_ANIMACION:
		_reloj = 0.0
		_fotograma = (_fotograma + 1) % IconosAcciones.FOTOGRAMAS
		queue_redraw()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var raton := event as InputEventMouse
	if raton != null:
		var i := _opcion_en(raton.position)
		if i != _encima:
			_encima = i
			_fotograma = 0
			_animar()
			_planos.animar(_acciones[i] if i >= 0 and _disponibles.get(_acciones[i], false) else "")
			asomado.emit(_acciones[i] if i >= 0 else "")
		var boton := event as InputEventMouseButton
		if boton != null and boton.pressed and boton.button_index == MOUSE_BUTTON_LEFT and i >= 0:
			_elegir(i)
			get_viewport().set_input_as_handled()
		return
	var tecla := event as InputEventKey
	if tecla != null and tecla.pressed and not tecla.echo:
		var i: int = [KEY_1, KEY_2, KEY_3].find(tecla.physical_keycode)
		if i >= 0:
			_elegir(i)
			get_viewport().set_input_as_handled()


func _elegir(i: int) -> void:
	if not _disponibles.get(_acciones[i], false):
		Sonido.tocar("boton", -10.0, 0.6)
		return
	Sonido.tocar("boton", -4.0, 1.1 + 0.1 * i)
	elegido.emit(_acciones[i])


func _animar() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel()
	for i in 3:
		_tween.tween_method(_poner_apertura.bind(i), _abanico.apertura[i], 1.0, 0.1)
		var destino: float = 1.0 if _encima < 0 else (GRANDE if i == _encima else PEQUENO)
		var paso := _tween.tween_method(_poner_tam.bind(i), _abanico.tam[i], destino, 0.22 if i == _encima else 0.12)
		if i == _encima:
			paso.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _encima >= 0 and _disponibles.get(_acciones[_encima], false):
		Sonido.tocar("boton", -16.0, 1.6 + 0.1 * _encima)
		_nombre.scale = Vector2(0.5, 0.5)
		_tween.tween_property(_nombre, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_actualizar_textos()


func _poner_tam(valor: float, i: int) -> void:
	_abanico.tam[i] = valor
	_actualizar_textos()
	queue_redraw()


func _poner_apertura(valor: float, i: int) -> void:
	_abanico.apertura[i] = valor
	_actualizar_textos()
	queue_redraw()


# --- dibujo --------------------------------------------------------------------

func _draw() -> void:
	for i in 3:
		if _abanico.apertura[i] <= 0.01:
			continue
		var accion := _acciones[i]
		var activa: bool = _disponibles.get(accion, false)
		var tonos: Array = COLORES[accion]
		var encima: bool = i == _encima and activa
		var forma := _abanico.forma(i, 0.0)
		draw_colored_polygon(AbanicoConos.desplazar(forma, Vector2(0, 2)), Paleta.CONTORNO)  # sombra
		if encima:
			# halo que late alrededor
			var halo := _abanico.forma(i, 2.0)
			draw_colored_polygon(halo, tonos[2] if _fotograma % 4 < 2 else Paleta.BLANCO)
		var tinte: Color = Color.WHITE if encima else (Color(0.72, 0.72, 0.78) if activa else Color(0.3, 0.3, 0.36))
		var foco := _abanico.centro + _abanico.eje(i) * lerpf(AbanicoConos.RADIO_DENTRO, _abanico.radio_fuera(i), 0.62)
		_plano(forma, _planos.textura(accion), tinte, foco)
		# bisel: el arco de fuera del color de la acción, como un canto
		draw_polyline(_abanico.arco(i, _abanico.radio_fuera(i) - 1.0), (tonos[2] if encima else tonos[1]) if activa else Paleta.CONTORNO, 2.0)
		var borde := forma.duplicate()
		borde.append(forma[0])
		draw_polyline(borde, Paleta.BLANCO if encima else Paleta.CONTORNO, 1.0)
		# el dibujito, pequeño, en la punta: se reconoce sin mirar el plano
		var fotograma: int = 1 if accion == "disparar" else -1
		IconosAcciones.dibujar(self, accion, _abanico.centro + _abanico.eje(i) * (AbanicoConos.RADIO_DENTRO + 9.0), 1, fotograma, not activa, _abanico.izquierda)
	if _nombre.visible:
		# placa oscura bajo el nombre, para leerlo sobre el tablero
		var placa := Rect2(_nombre.position - Vector2(3, 1), _nombre.size + Vector2(6, 2))
		draw_rect(placa.grow(1.0), Paleta.CONTORNO)
		draw_rect(placa, Paleta.SUELO_OSCURO)


## Pinta la imagen del plano dentro de la forma, cubriéndola sin deformarla
## y con su centro en "foco" (la parte ancha del cono, donde cabe el tanque);
## en espejo si el abanico se abre hacia la izquierda.
func _plano(forma: PackedVector2Array, textura: Texture2D, tinte: Color, foco: Vector2) -> void:
	var tam := Vector2(PlanosAccion.TAM)
	var escala: float = 0.0
	for punto in forma:
		var desvio := (punto - foco).abs() * 2.0
		escala = maxf(escala, maxf(desvio.x / tam.x, desvio.y / tam.y))
	var cubre := tam * escala
	var origen := foco - cubre / 2.0
	var uvs := PackedVector2Array()
	var colores := PackedColorArray()
	for punto in forma:
		var uv := (punto - origen) / cubre
		uvs.append(Vector2(1.0 - uv.x, uv.y) if _abanico.izquierda else uv)
		colores.append(tinte)
	draw_polygon(forma, colores, uvs, textura)


func _opcion_en(punto: Vector2) -> int:
	return _abanico.opcion_en(punto) if visible else -1


## El número de cada cono (su tecla) en el canto, y el nombre del que tiene
## el ratón encima, más allá de su lado ancho.
func _actualizar_textos() -> void:
	for i in 3:
		var numero := _numeros[i]
		numero.size = numero.get_minimum_size()
		var donde := _abanico.centro + _abanico.eje(i) * (_abanico.radio_fuera(i) - 7.0)
		numero.position = (donde - numero.size / 2.0).round()
		numero.visible = _abanico.apertura[i] > 0.6 and i != _encima
		numero.modulate = Color.WHITE if _disponibles.get(_acciones[i], false) else Paleta.ACERO_MEDIO
	_nombre.visible = _encima >= 0
	if _encima < 0:
		return
	var accion := _acciones[_encima]
	_nombre.text = NOMBRES[accion] if _disponibles.get(accion, false) else NOMBRES[accion] + " (NO)"
	_nombre.add_theme_color_override("font_color", (COLORES[accion] as Array)[2] if _disponibles.get(accion, false) else Paleta.ACERO_MEDIO)
	_nombre.size = _nombre.get_minimum_size()
	_nombre.pivot_offset = _nombre.size / 2.0
	var punta := _abanico.centro + _abanico.eje(_encima) * (_abanico.radio_fuera(_encima) + 6.0)
	var x: float = punta.x - _nombre.size.x if _abanico.izquierda else punta.x
	_nombre.position = Vector2(x, punta.y - _nombre.size.y / 2.0).round()
