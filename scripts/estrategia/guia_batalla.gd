class_name GuiaBatalla
extends Control
# Pistas de la primera batalla del Modo Estrategia: un bocadillo bajo la
# franja de arriba que explica cada cosa justo cuando hace falta (elegir
# tanque, el abanico, la zona azul, el lado del impacto, el peligro...).
# Avanza con los pasos que le cuenta el mando y no vuelve atrás. Al acabar
# se guarda (Ajustes) y ya no sale más.

const PASOS: Array[Dictionary] = [
	{"cuando": "menu", "texto": "ELIGE QUÉ HACE EN EL ABANICO · OTRO TANQUE: SU RETRATO"},
	{"cuando": "mover", "texto": "LA ZONA AZUL ES HASTA DÓNDE LLEGA. LAS MIRAS: DESDE AHÍ DISPARAS"},
	{"cuando": "disparar", "texto": "DE FRENTE HACES LA MITAD; POR LA ESPALDA (LADO DORADO), EL DOBLE"},
	{"cuando": "accion", "texto": "SEÑALA UN ENEMIGO: VERÁS HASTA DÓNDE TE PUEDE DAR"},
	{"cuando": "fin_fase", "texto": "ALT (!): TODO EL PELIGRO · H (?): QUÉ ES CADA COSA DEL MAPA"},
]

var _paso: int = -1
var _texto: Label
var _latido: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_texto = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ORO_LUZ)
	_texto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_texto)


## Le cuenta que ha pasado algo ("activo", "menu", "mover"...).
func paso(cuando: String) -> void:
	if Ajustes.guia_estrategia_vista:
		return
	for i in range(_paso + 1, PASOS.size()):
		if PASOS[i]["cuando"] == cuando:
			_mostrar(i)
			return


## Se esconde en la fase del rival y vuelve en la tuya (si no ha acabado).
func esconder(si: bool) -> void:
	if si:
		visible = false
	elif _paso >= 0 and _paso < PASOS.size() - 1 and not Ajustes.guia_estrategia_vista:
		visible = true


func _mostrar(i: int) -> void:
	_paso = i
	_texto.text = PASOS[i]["texto"]
	_texto.size = _texto.get_minimum_size()
	size = _texto.size + Vector2(14, 8)
	position = Vector2(roundi((480 - size.x) / 2.0), 27)
	_texto.position = Vector2(7, 4)
	visible = true
	scale = Vector2(0.8, 0.8)
	pivot_offset = size / 2.0
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Sonido.tocar("boton", -10.0, 1.8)
	if i == PASOS.size() - 1:
		Ajustes.marcar_guia_estrategia_vista()
		var tween := create_tween()
		tween.tween_interval(6.0)
		tween.tween_callback(func() -> void: visible = false)


func _process(delta: float) -> void:
	if visible:
		_latido += delta
		queue_redraw()


func _draw() -> void:
	var borde: Color = Paleta.ORO_LUZ if fmod(_latido, 0.8) < 0.4 else Paleta.ORO_MEDIO
	draw_rect(Rect2(Vector2.ZERO, size).grow(1.0), Paleta.CONTORNO)
	draw_rect(Rect2(Vector2.ZERO, size), borde)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Paleta.SUELO_OSCURO)
