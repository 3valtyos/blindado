class_name AleacionesTanque
extends Node3D
# Lo que hacen en la guerra las aleaciones de un tanque (docs/reglamento.md:
# "Aleaciones"). Va como hijo del Tanque. Cada efecto se multiplica por las
# piezas que llevan esa aleación (×N); los frenazos tienen tope: frenar sí,
# paralizar nunca. Plomo, Turbina y el daño de Pólvora ya vienen en las
# cualidades (CalculoTanque); aquí están los efectos que pasan en combate.
# Lo que solo se ve está en EfectosAleacionTanque.

## Las que tiñen la bala, por orden de preferencia.
const TINTE_BALA: Array[String] = ["hielo", "voltio", "polvora", "rebote", "metralla"]

var tanque: Tanque
var _espejo_espera: float = 0.0
var _embestida_espera: float = 0.0
var _soldadura_acumulada: float = 0.0
## Compañero al que está reparando ahora mismo (para el rayo de Soldadura).
var soldando: Tanque


func _init(p_tanque: Tanque) -> void:
	tanque = p_tanque
	name = "Aleaciones"


func _ready() -> void:
	tanque.acierto.connect(_al_acertar)


func nivel(nombre: String) -> int:
	return tanque.cualidades.aleacion(nombre)


func color(nombre: String) -> Color:
	return ColorAleacion.de(nombre)


func _physics_process(delta: float) -> void:
	_espejo_espera = maxf(0.0, _espejo_espera - delta)
	_embestida_espera = maxf(0.0, _embestida_espera - delta)
	soldando = null
	if tanque.activo and nivel("soldadura") > 0:
		_soldar(delta)


## El Espejo está cargado: el próximo impacto rebotará.
func espejo_listo() -> bool:
	return nivel("espejo") > 0 and _espejo_espera <= 0.0


# --- disparo -----------------------------------------------------------------

## Ajusta una bala recién lanzada: tamaño (Pólvora), rebotes y color.
func preparar_bala(bala: Bala) -> void:
	bala.rebotes = nivel("rebote") * Constantes.REBOTE_POR_PIEZA
	var polvora: int = nivel("polvora")
	if polvora > 0:
		bala.scale = Vector3.ONE * (1.0 + polvora * Constantes.POLVORA_DANO_POR_PIEZA)
		bala.echar_humo()
	for nombre in TINTE_BALA:
		if nivel(nombre) > 0:
			bala.tenir(color(nombre))
			return


## Metralla: balas extra en abanico, con menos daño cada una.
func disparos_extra(transformacion: Transform3D) -> void:
	var extra: int = nivel("metralla")
	var dano: int = maxi(1, roundi(tanque.cualidades.dano_por_disparo * Constantes.METRALLA_DANO_BALA_EXTRA))
	for i in extra:
		var lado: float = 1.0 if i % 2 == 0 else -1.0
		var angulo: float = deg_to_rad(Constantes.METRALLA_ABANICO_GRADOS * (floori(i / 2.0) + 1)) * lado
		var girada := transformacion.rotated_local(Vector3.UP, angulo)
		tanque.lanzar_bala(girada, dano)


## Hielo y Voltio se pegan al rival al que das.
func _al_acertar(objetivo: Tanque) -> void:
	if not is_instance_valid(objetivo) or objetivo.integridad.esta_destruido():
		return
	var hielo: int = nivel("hielo")
	if hielo > 0:
		objetivo.frenar(
			minf(hielo * Constantes.HIELO_FRENADO_POR_PIEZA, Constantes.HIELO_FRENADO_MAXIMO),
			Constantes.HIELO_SEGUNDOS
		)
	var voltio: int = nivel("voltio")
	if voltio > 0:
		objetivo.calor.anadir(voltio * Constantes.VOLTIO_CALOR_POR_PIEZA * Constantes.CALOR_MAXIMO)
		objetivo.afectar("voltio")


# --- defensa -----------------------------------------------------------------

## Espejo: el primer impacto de cada intervalo vuelve hacia quien disparó.
## Devuelve true si la bala se ha reflejado (y el tanque no recibe daño).
func reflejar(dano: int, tirador: Node) -> bool:
	var espejo: int = nivel("espejo")
	if espejo <= 0 or _espejo_espera > 0.0 or not (tirador is Tanque) or not is_instance_valid(tirador):
		return false
	_espejo_espera = Constantes.ESPEJO_INTERVALO_SEGUNDOS / espejo
	var hacia: Vector3 = (tirador as Tanque).global_position - tanque.global_position
	hacia.y = 0.0
	var salida := Transform3D(Basis.looking_at(hacia.normalized()), tanque.canon_punta.global_position)
	tanque.lanzar_bala(salida, dano)
	(tirador as Tanque).afectar("espejo")
	Sonido.tocar_en("impacto_escudo", tanque.global_position)
	return true


# --- movimiento --------------------------------------------------------------

## Excavadora: lo que toca al moverse. Las coberturas rompibles se deshacen y
## los rivales reciben una embestida (con espera entre una y otra).
func al_chocar(colision: KinematicCollision3D) -> void:
	var excavadora: int = nivel("excavadora")
	if excavadora <= 0:
		return
	var otro := colision.get_collider()
	if otro is Cobertura and (otro as Cobertura).rompible:
		var cobertura := otro as Cobertura
		cobertura.recibir_impacto(cobertura.vida, tanque)
	elif otro is Tanque and (otro as Tanque).equipo != tanque.equipo and _embestida_espera <= 0.0:
		_embestida_espera = Constantes.EXCAVADORA_ESPERA_EMBESTIDA_SEGUNDOS
		var rival := otro as Tanque
		var empuje := rival.global_position - tanque.global_position
		rival.recibir_impacto(excavadora * Constantes.EXCAVADORA_DANO_EMBESTIDA_POR_PIEZA, tanque, empuje)
		rival.afectar("excavadora")
		Efectos.cubitos(tanque.get_parent(), colision.get_position(), [Paleta.EXCAVADORA, Paleta.ARENA_LUZ] as Array[Color], 16, 3.0)


# --- equipo ------------------------------------------------------------------

## Soldadura: repara al compañero que tengas cerca.
func _soldar(delta: float) -> void:
	var companero := _companero_cerca()
	soldando = companero
	if companero == null:
		_soldadura_acumulada = 0.0
		return
	_soldadura_acumulada += nivel("soldadura") * Constantes.SOLDADURA_REPARA_POR_SEGUNDO_POR_PIEZA * delta
	if _soldadura_acumulada >= 1.0:
		var cantidad: int = floori(_soldadura_acumulada)
		_soldadura_acumulada -= cantidad
		companero.reparar(cantidad)


func _companero_cerca() -> Tanque:
	for nodo in get_tree().get_nodes_in_group("tanques"):
		var otro := nodo as Tanque
		if otro == null or otro == tanque or otro.equipo != tanque.equipo:
			continue
		if otro.integridad.esta_destruido() or otro.integridad.vida >= otro.integridad.vida_maxima:
			continue
		if otro.global_position.distance_to(tanque.global_position) <= Constantes.SOLDADURA_DISTANCIA:
			return otro
	return null
