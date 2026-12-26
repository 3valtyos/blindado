class_name LeyendaMapa
extends Control
# Con H, en la batalla: qué es cada cosa del tablero, con su color y una
# línea. H o clic la cierran.

const FILAS: Array = [
	["ROCA", Paleta.ACERO_MEDIO, "NO SE PASA Y TAPA LOS DISPAROS (NO LOS DEL MORTERO)"],
	["MURO", Paleta.ACERO_LUZ, "COMO LA ROCA, PERO TIENE %d DE VIDA Y SE ROMPE" % Constantes.ESTRATEGIA_MURO_VIDA],
	["SACOS", Paleta.ARENA_LUZ, "PEGADO A ELLOS, DESDE ESE LADO RECIBES LA MITAD"],
	["BIDÓN", Paleta.ROJO_MEDIO, "SI LE DISPARAS, %d A TODO LO DE ALREDEDOR" % Constantes.ESTRATEGIA_BIDON_DANO],
	["RAMPA", Paleta.MADERA_LUZ, "LA SALTAS Y CAES DETRÁS SIN GASTAR MÁS"],
	["BLOQUE", Paleta.ORO_MEDIO, "DISPÁRALE Y SE EMPUJA. CONTRA UN TANQUE: %d" % Constantes.ESTRATEGIA_BLOQUE_CHOQUE],
	["BARRO", Paleta.EXCAVADORA, "MOVERSE POR ÉL CUESTA EL DOBLE"],
	["RUINA", Paleta.ACERO_SOMBRA, "DENTRO RECIBES LA MITAD"],
	["MINA", Paleta.AZUL_LUZ, "TUYA (AZUL, PARPADEA). EL RIVAL NO LA VE"],
	["", Paleta.BLANCO, ""],
	["FRENTE", Paleta.ACERO_MEDIO, "DISPARO DE FRENTE: ×0,5"],
	["ESPALDA", Paleta.ORO_LUZ, "POR LA ESPALDA: ×2"],
	["PUNTOS", Paleta.AZUL_LUZ, "EN LOS RETRATOS: AZUL MUEVE · ROJO DISPARA"],
]
const ANCHO: int = 316


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	size = Vector2(ANCHO, 26 + FILAS.size() * 11)
	position = Vector2(roundi((480 - ANCHO) / 2.0), 34)
	var titulo := Estilo.etiqueta_sombra("QUÉ ES CADA COSA  (H)", Estilo.LETRA, Paleta.ORO_LUZ)
	titulo.position = Vector2(8, 5)
	add_child(titulo)
	for i in FILAS.size():
		var fila: Array = FILAS[i]
		if (fila[0] as String).is_empty():
			continue
		var nombre := Estilo.etiqueta_sombra(fila[0], Estilo.LETRA, fila[1])
		nombre.position = Vector2(20, 20 + i * 11)
		add_child(nombre)
		var texto := Estilo.etiqueta_sombra(fila[2], Estilo.LETRA, Paleta.BLANCO)
		texto.position = Vector2(70, 20 + i * 11)
		add_child(texto)


func alternar() -> void:
	visible = not visible
	Sonido.tocar("boton", -8.0, 1.4 if visible else 1.0)


func _gui_input(event: InputEvent) -> void:
	var boton := event as InputEventMouseButton
	if boton != null and boton.pressed:
		visible = false
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size).grow(1.0), Paleta.CONTORNO)
	draw_rect(Rect2(Vector2.ZERO, size), Paleta.ACERO_SOMBRA)
	draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Paleta.SUELO_OSCURO)
	for i in FILAS.size():
		if (FILAS[i][0] as String).is_empty():
			continue
		var y: float = 22 + i * 11
		draw_rect(Rect2(Vector2(8, y), Vector2(7, 7)), Paleta.CONTORNO)
		draw_rect(Rect2(Vector2(9, y + 1), Vector2(5, 5)), FILAS[i][1])
