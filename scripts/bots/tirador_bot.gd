class_name TiradorBot
extends RefCounted
# La parte de BotCombate que apunta y dispara. Apunta adelantándose al rival
# (según PerfilBot.prediccion) con un error que se corrige cuanto más rato lo
# ve, y solo aprieta el gatillo si tiene línea de tiro, el cañón no está
# demasiado caliente, el cañón mira hacia allí y su compañero no está en medio.

const ANGULO_PARA_DISPARAR: float = 10.0
const ANCHO_COMPANERO: float = 1.1  ## distancia a la línea de tiro para no disparar.

var tanque: Tanque
var perfil: PerfilBot
var _rng: RandomNumberGenerator
var _error: Vector3 = Vector3.ZERO
var _cambio_error: float = 0.0


func _init(p_tanque: Tanque, p_perfil: PerfilBot, rng: RandomNumberGenerator) -> void:
	tanque = p_tanque
	perfil = p_perfil
	_rng = rng


## Hasta dónde llega una bala.
static func alcance() -> float:
	return Constantes.VELOCIDAD_BALA * Constantes.ALCANCE_BALA_SEGUNDOS


func actualizar(delta: float, objetivo: Tanque, vision: bool, tiempo_viendo: float, companero: Tanque) -> void:
	var mando := tanque.mando
	mando.disparar = false
	if not is_instance_valid(objetivo) or objetivo.integridad.esta_destruido():
		mando.apuntando = false
		return
	var al_objetivo := objetivo.global_position - tanque.global_position
	var distancia := Vector2(al_objetivo.x, al_objetivo.z).length()
	_cambio_error -= delta
	if _cambio_error <= 0.0:
		_cambio_error = _rng.randf_range(0.6, 1.2)
		# falla menos cuanto más rato lleva viéndolo
		var fallo: float = perfil.error * maxf(0.35, 1.0 - tiempo_viendo / 4.0)
		_error = Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1)) * fallo
	var vuelo: float = distancia / Constantes.VELOCIDAD_BALA
	var adelanto := objetivo.velocity * vuelo * perfil.prediccion
	adelanto.y = 0.0
	var punto := objetivo.global_position + adelanto + _error
	mando.apuntando = true
	mando.apuntar_a = punto
	if not vision or tiempo_viendo < perfil.reaccion or distancia > alcance() * 0.95:
		return
	if tanque.calor.bloqueado or (perfil.calor_maximo < 1.0 and tanque.calor.fraccion() >= perfil.calor_maximo):
		return
	var hacia := punto - tanque.global_position
	hacia.y = 0.0
	if rad_to_deg(tanque.direccion_canon().angle_to(hacia.normalized())) > ANGULO_PARA_DISPARAR:
		return
	if _companero_en_medio(companero, distancia):
		return
	mando.disparar = true


func _companero_en_medio(companero: Tanque, distancia: float) -> bool:
	if companero == null:
		return false
	var hacia := tanque.direccion_canon()
	var al_companero := companero.global_position - tanque.global_position
	al_companero.y = 0.0
	var a_lo_largo := al_companero.dot(hacia)
	if a_lo_largo <= 0.0 or a_lo_largo > distancia:
		return false
	return (al_companero - hacia * a_lo_largo).length() < ANCHO_COMPANERO
