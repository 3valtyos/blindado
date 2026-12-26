class_name BandejaColocacion
extends VBoxContainer
# Bandeja de la colocación del Modo Estrategia: un botón por tanque de tu
# mano (pulsarlo lo coge para soltarlo en el tablero), su «!» con la ficha
# del tipo y, debajo, cuántos llevas puestos, su peso y qué da ese peso, y
# el contador de escuadrones: los que ya forman (encendidos) y los que podrías
# formar juntando iguales (apagados).

signal cogido(tanque: TanqueEstrategia)

var _botones: Array[Button] = []
var _peso: Label
var _escuadrones: VBoxContainer
var _mano: Array[TanqueEstrategia] = []


func _init(mano: Array[TanqueEstrategia]) -> void:
	_mano = mano
	custom_minimum_size = Vector2(110, 0)
	add_theme_constant_override("separation", 3)
	for tanque in mano:
		var fila := HBoxContainer.new()
		fila.add_theme_constant_override("separation", 2)
		var boton := Estilo.boton("%d %s %dt" % [tanque.nivel, TextosTipo.nombre_corto(tanque), tanque.peso], Paleta.ORO_SOMBRA if tanque.es_maestro() else Paleta.ACERO_SOMBRA)
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		boton.set_meta("tanque", tanque)
		boton.button_down.connect(func() -> void: cogido.emit(tanque))
		fila.add_child(boton)
		var info := Estilo.boton("!", Paleta.ACERO_SOMBRA)
		info.tooltip_text = "¿Qué tiene de especial?"
		info.pressed.connect(func() -> void: FichaTipo.abrir(self, tanque))
		fila.add_child(info)
		add_child(fila)
		_botones.append(boton)
	_peso = Estilo.etiqueta_sombra("", Estilo.LETRA, Paleta.ARENA_LUZ)
	add_child(_peso)
	_escuadrones = VBoxContainer.new()
	_escuadrones.add_theme_constant_override("separation", 0)
	add_child(_escuadrones)


## Apaga los ya puestos, resalta el que llevas y cuenta el peso.
func actualizar(fichas: Array[ColocacionEstrategia], llevando: TanqueEstrategia) -> void:
	var tanques: Array[TanqueEstrategia] = []
	for colocacion in fichas:
		tanques.append(colocacion.tanque)
	for boton in _botones:
		var tanque: TanqueEstrategia = boton.get_meta("tanque")
		boton.disabled = tanque in tanques
		boton.modulate = Paleta.ORO_LUZ if tanque == llevando else Color.WHITE
	var peso := EjercitoEstrategia.peso(tanques)
	var texto := "%d/%d · %d t" % [fichas.size(), Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS, peso]
	if fichas.size() == Constantes.ESTRATEGIA_TANQUES_DESPLEGADOS:
		texto += {
			EjercitoEstrategia.Categoria.PERFECTO: "\n¡31! +%d %% VIDA" % BasculaPeso.porcentaje(Constantes.ESTRATEGIA_BONUS_VIDA_31),
			EjercitoEstrategia.Categoria.LIGERO: "\nLIGERO: +%d %% VIDA" % BasculaPeso.porcentaje(Constantes.ESTRATEGIA_VIDA_LIGERO),
			EjercitoEstrategia.Categoria.PESADO: "\nPESADO: %d %% VIDA" % BasculaPeso.porcentaje(Constantes.ESTRATEGIA_VIDA_PESADO),
		}[EjercitoEstrategia.categoria(peso)]
	_peso.text = texto
	_contar_escuadrones(fichas)


## Una línea por escuadrón formado («PAREJA MEDIO +15 %») y, apagadas, las
## parejas que aún podrías hacer con lo que te queda en la mano.
func _contar_escuadrones(fichas: Array[ColocacionEstrategia]) -> void:
	for hijo in _escuadrones.get_children():
		hijo.queue_free()
	var bonus := EscuadronesEstrategia.calcular(fichas)
	var formados: Dictionary = {}  ## tipo -> tamaño del grupo
	for i in fichas.size():
		var grupo: int = bonus[i]["grupo"]
		if grupo > 1:
			formados[fichas[i].tanque.tipo] = maxi(formados.get(fichas[i].tanque.tipo, 0), grupo)
	for i in fichas.size():
		var tanque := fichas[i].tanque
		if not formados.has(tanque.tipo) or formados[tanque.tipo] < 0:
			continue
		var grupo: int = formados[tanque.tipo]
		formados[tanque.tipo] = -1  # ya escrito
		var dano: float = bonus[i]["dano"]
		var texto := "%s %s +%d%%" % ["PAREJA" if grupo == 2 else "TRIO", TextosTipo.nombre_corto(tanque), roundi(dano * 100.0)]
		_linea(texto, Paleta.ORO_LUZ if tanque.es_maestro() else Paleta.SOLDADURA)
	if bonus[-1]:
		_linea("¡DUPLES! ATACAN ANTES", Paleta.ORO_LUZ)
	# los que podrías juntar: al menos 2 del mismo tipo entre mano y tablero
	var cuantos: Dictionary = {}
	for tanque in _mano:
		cuantos[tanque.tipo] = cuantos.get(tanque.tipo, 0) + 1
	var escritos: Dictionary = {}
	for tanque in _mano:
		if cuantos[tanque.tipo] >= 2 and not formados.has(tanque.tipo) and not escritos.has(tanque.tipo):
			escritos[tanque.tipo] = true
			_linea("%d %s: JUNTALOS" % [cuantos[tanque.tipo], TextosTipo.nombre_corto(tanque)], Paleta.ACERO_MEDIO)


func _linea(texto: String, color: Color) -> void:
	_escuadrones.add_child(Estilo.etiqueta_sombra(texto, Estilo.LETRA, color))
