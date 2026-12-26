class_name PanelColocacion
extends Control
# El panel de la derecha de la Colocación: qué tanque tienes elegido (cuánto
# se mueve y hasta dónde dispara), GIRAR y ¡LISTO!. En la batalla ya no hay
# órdenes: cada turno mandas tú a cada tanque.

signal girar_pedido
signal listo_pedido

const ANCHO: int = 110

var _info: Label
var _girar: Button
var _listo: Button


func _ready() -> void:
	position = Vector2(366, 30)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var columna := VBoxContainer.new()
	columna.custom_minimum_size = Vector2(ANCHO, 0)
	columna.add_theme_constant_override("separation", 3)
	add_child(columna)
	_info = Estilo.etiqueta("", Estilo.LETRA, Paleta.ACERO_LUZ)
	_info.autowrap_mode = TextServer.AUTOWRAP_WORD
	_info.custom_minimum_size = Vector2(ANCHO, 120)
	columna.add_child(_info)
	_girar = Estilo.boton("GIRAR (R)")
	_girar.pressed.connect(func() -> void: girar_pedido.emit())
	columna.add_child(_girar)
	_listo = Estilo.boton("¡LISTO!", Paleta.OLIVA_SOMBRA)
	_listo.add_theme_font_size_override("font_size", Estilo.LETRA_TITULO)
	_listo.position = Vector2(0, 202)
	_listo.custom_minimum_size = Vector2(ANCHO, 0)
	_listo.pressed.connect(func() -> void: listo_pedido.emit())
	add_child(_listo)


func mostrar(info: String, hay_seleccion: bool, puede_listo: bool) -> void:
	_info.text = info
	_girar.disabled = not hay_seleccion
	_listo.disabled = not puede_listo


## Lo que se cuenta del tanque elegido.
static func ficha(tanque: TanqueEstrategia) -> String:
	var datos := tanque.datos()
	var alcance := "%d" % datos["alcance"] if datos["alcance_min"] <= 1 else "%d A %d" % [datos["alcance_min"], datos["alcance"]]
	return "%s\nSE MUEVE %d\nDISPARA A %s\n\nMIRA HACIA DONDE APUNTA SU FRENTE: R LO GIRA" % [
		tanque.nombre().to_upper(), datos["velocidad"] + Constantes.ESTRATEGIA_MOVIMIENTO_EXTRA, alcance]
