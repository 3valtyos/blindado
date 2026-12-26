class_name BarraPeso
extends Control
# Panel "PESO TOTAL": toneladas en grande y una barra de 0 a 40 t con la
# marca de las 31 t (el peso perfecto). Si se llega a 31 salta el cartel
# "¡PESO PERFECTO!".

const MAXIMO: int = 40

var _panel: PanelContainer
var _valor: Label
var _barra: BarraSegmentos
var _cartel: PanelContainer
var _peso_mostrado: float = 0.0


func _ready() -> void:
	# El panel lleva el contenido; el cartel va encima, libre (fuera del contenedor).
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", Estilo.panel(Paleta.SUELO_CLARO, Paleta.ACERO_MEDIO))
	_panel.resized.connect(func() -> void: custom_minimum_size = _panel.size)
	add_child(_panel)
	var columna := VBoxContainer.new()
	columna.add_theme_constant_override("separation", 1)
	_panel.add_child(columna)

	var fila := HBoxContainer.new()
	var titulo := Estilo.etiqueta("PESO TOTAL", Estilo.LETRA, Paleta.ACERO_LUZ)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_valor = Estilo.etiqueta("0 T", Estilo.LETRA_TITULO, Paleta.BLANCO)
	fila.add_child(titulo)
	fila.add_child(_valor)
	columna.add_child(fila)

	_barra = BarraSegmentos.new()
	_barra.segmentos = MAXIMO
	_barra.ancho_segmento = 7
	_barra.alto = 6
	_barra.marca = Constantes.PESO_PERFECTO - 1
	_barra.color_lleno = Paleta.ARENA_LUZ
	columna.add_child(_barra)

	var escala := Control.new()
	escala.custom_minimum_size = Vector2(0, 12)
	var cero := Estilo.etiqueta("0", Estilo.LETRA, Paleta.ACERO_MEDIO)
	var treinta_y_uno := Estilo.etiqueta(str(Constantes.PESO_PERFECTO), Estilo.LETRA, Paleta.ORO_MEDIO)
	treinta_y_uno.position.x = (Constantes.PESO_PERFECTO - 1) * 8 - 3
	var cuarenta := Estilo.etiqueta(str(MAXIMO), Estilo.LETRA, Paleta.ACERO_MEDIO)
	cuarenta.position.x = MAXIMO * 8 - 12
	escala.add_child(cero)
	escala.add_child(treinta_y_uno)
	escala.add_child(cuarenta)
	columna.add_child(escala)

	_cartel = Estilo.contenedor_panel(Paleta.ORO_MEDIO, Paleta.ORO_LUZ)
	_cartel.add_child(Estilo.etiqueta("¡PESO PERFECTO!", Estilo.LETRA, Paleta.CONTORNO))
	_cartel.rotation_degrees = -4.0
	_cartel.position = Vector2(90, -6)
	_cartel.visible = false
	add_child(_cartel)


## Cambia el peso; con animado, el número sube rodando.
func poner_peso(peso: int, animado: bool = true, segundos: float = Constantes.REPARTO_RECUENTO_SEGUNDOS) -> void:
	if animado:
		var tween := create_tween()
		tween.tween_method(_mostrar, _peso_mostrado, float(peso), segundos)
	else:
		_mostrar(float(peso))


func _mostrar(valor: float) -> void:
	_peso_mostrado = valor
	var entero: int = roundi(valor)
	_valor.text = "%d T" % entero
	_barra.llenos = entero
	var perfecto := entero == Constantes.PESO_PERFECTO
	_valor.add_theme_color_override("font_color", Paleta.ORO_LUZ if perfecto else Paleta.BLANCO)
	if perfecto and not _cartel.visible:
		_cartel.visible = true
		_cartel.scale = Vector2(1.6, 1.6)
		var tween := create_tween()
		tween.tween_property(_cartel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	elif not perfecto:
		_cartel.visible = false
