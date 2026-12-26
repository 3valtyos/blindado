class_name PanelFinalBatalla
extends Control
# El resultado al acabar una batalla del Modo Estrategia (lo pone HudBatalla):
# ¡GANAS! / PIERDES / EMPATE, el MVP, por cuánto fue (y si fue por los
# pelos) y los botones VER JUGADA, REPETIR y SEGUIR.

signal repetir_pedido
signal seguir_pedido
signal jugada_pedida

const POR_LOS_PELOS: float = 0.12  ## margen (parte de la vida total) que cuenta como «casi»

var _resultado: Label
var _mvp: Label
var _margen: Label
var _ver_jugada: Button
var _seguir: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	var velo := ColorRect.new()
	velo.color = Color(Paleta.CONTORNO, 0.55)
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(velo)
	var placa := Panel.new()
	placa.add_theme_stylebox_override("panel", Estilo.panel(Paleta.SUELO_OSCURO, Paleta.ACERO_MEDIO, 2))
	placa.position = Vector2(80, 72)
	placa.size = Vector2(320, 100)
	add_child(placa)
	_resultado = Estilo.etiqueta_sombra("", Estilo.LETRA_TITULO, Paleta.ORO_LUZ)
	_mvp = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ORO_LUZ)
	_margen = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ARENA_LUZ)
	for pareja: Array in [[_resultado, 78.0], [_mvp, 108.0], [_margen, 122.0]]:
		var etiqueta: Label = pareja[0]
		add_child(etiqueta)
		etiqueta.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		etiqueta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		etiqueta.position.y = pareja[1]
	var botones := HBoxContainer.new()
	botones.add_theme_constant_override("separation", 8)
	botones.position = Vector2(240 - 152, 146)
	_ver_jugada = _boton(botones, "VER JUGADA", Paleta.ORO_SOMBRA, jugada_pedida)
	_boton(botones, "REPETIR", Paleta.ACERO_SOMBRA, repetir_pedido)
	_seguir = _boton(botones, "SEGUIR ->", Paleta.OLIVA_SOMBRA, seguir_pedido)
	_seguir.pressed.connect(func() -> void: _seguir.disabled = true)
	add_child(botones)


## Lo enseña con el resultado. "inicio": los datos de cada tanque al empezar
## (lado, tanque, vida); "resumen": lo de ResumenBatalla.
func mostrar(ganador: int, resumen: Dictionary, inicio: Array[Dictionary]) -> void:
	var textos: Dictionary = {0: "¡GANAS LA RONDA!", 1: "PIERDES LA RONDA", BatallaEstrategia.EMPATE: "EMPATE"}
	_resultado.text = textos[ganador]
	_resultado.add_theme_color_override("font_color", {0: Paleta.ORO_LUZ, 1: Paleta.ROJO_LUZ}.get(ganador, Paleta.ACERO_LUZ))
	var mvp: int = resumen["mvp"]
	_mvp.text = ""
	if mvp >= 0:
		var datos := inicio[mvp]
		_mvp.text = "MVP: %s %s · %d DAÑO · %d %s" % ["TU" if datos["lado"] == 0 else "SU", (datos["tanque"] as TanqueEstrategia).nombre().to_upper(), resumen["dano"][mvp], resumen["bajas"][mvp], "BAJA" if resumen["bajas"][mvp] == 1 else "BAJAS"]
	_margen.text = _texto_margen(ganador, resumen["margen"], inicio)
	_ver_jugada.disabled = resumen["clave"].is_empty()
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, "modulate:a", 1.0, 0.3)


## «Ganas por 40 de vida», «te faltaron 8»... y si fue muy justo, se dice.
static func _texto_margen(ganador: int, margen: int, inicio: Array[Dictionary]) -> String:
	if ganador == BatallaEstrategia.EMPATE:
		return "LA MISMA VIDA: ¡NADIE CEDE!"
	var total: int = 0
	for datos in inicio:
		total += int(datos["vida"])
	var justo: bool = margen <= roundi(total * POR_LOS_PELOS)
	var texto := "GANAS POR %d DE VIDA" % margen if ganador == 0 else "TE FALTARON %d DE VIDA" % margen
	return ("¡POR LOS PELOS! " if justo else "") + texto


func _boton(fila: HBoxContainer, texto: String, fondo: Color, aviso: Signal) -> Button:
	var boton := Estilo.boton(texto, fondo)
	boton.custom_minimum_size.x = 96
	boton.pressed.connect(func() -> void: aviso.emit())
	fila.add_child(boton)
	return boton
