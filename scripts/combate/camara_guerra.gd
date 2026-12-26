class_name CamaraGuerra
extends Node3D
# El pivote de la cámara de la guerra (docs/arte.md): ortográfica a 35°/45°,
# sigue a un tanque y, si es el tuyo, se adelanta hacia la mirilla. Tiembla
# con los golpes, gira en pasos de 90° con Q/E y se mueve en pasos de píxel
# entero para que la imagen no tiemble.

const PIXELES_ALTO: float = 270.0
const TEMBLOR_MAXIMO: float = 0.45  ## unidades de desplazamiento con temblor 1.
const TEMBLOR_CAIDA: float = 2.2  ## cuánto temblor se pierde por segundo.
const ADELANTO_FACTOR: float = 0.3  ## qué parte de la distancia a la mirilla se adelanta.

var seguido: Tanque  ## a quién sigue; si desaparece, Guerra le da otro.
var jugador: Tanque  ## solo con el tuyo se adelanta hacia la mirilla.
var foco: Vector3 = Vector3.ZERO

var _temblor: float = 0.0
var _empujon: Vector3 = Vector3.ZERO
var _girando: bool = false
var _rng := RandomNumberGenerator.new()

@onready var camara: Camera3D = %Camara


func _ready() -> void:
	_rng.randomize()
	camara.size = Constantes.CAMARA_TAMANO
	add_to_group("camara_juego")


## Coloca la cámara de golpe sobre un tanque (al empezar).
func colocar_en(tanque: Tanque) -> void:
	seguido = tanque
	foco = tanque.global_position
	global_position = foco


## Retroceso de la cámara (p. ej. al disparar): se desplaza y vuelve sola.
func empujar(desplazamiento: Vector3) -> void:
	_empujon += desplazamiento


## Sacude la cámara (0 a 1; se suma al temblor que ya hubiera).
func temblar(fuerza: float) -> void:
	_temblor = clampf(_temblor + fuerza, 0.0, 1.0)


func _process(delta: float) -> void:
	if is_instance_valid(seguido):
		var objetivo := seguido.global_position
		if seguido == jugador and jugador.mando.apuntando:
			var adelanto: Vector3 = (jugador.mando.apuntar_a - objetivo) * ADELANTO_FACTOR
			adelanto.y = 0.0
			objetivo += adelanto.limit_length(Constantes.CAMARA_ADELANTO_MAXIMO)
		foco = foco.lerp(objetivo, 1.0 - exp(-Constantes.CAMARA_SUAVIDAD * delta))
	Sonido.oyente = foco
	_temblor = maxf(0.0, _temblor - TEMBLOR_CAIDA * delta)
	_empujon = _empujon.lerp(Vector3.ZERO, 1.0 - exp(-12.0 * delta))
	var sacudida := Vector3.ZERO
	if _temblor > 0.0:
		var fuerza: float = _temblor * _temblor * TEMBLOR_MAXIMO
		sacudida = Vector3(_rng.randf_range(-1, 1), 0.0, _rng.randf_range(-1, 1)) * fuerza
	# pasos de píxel entero en el plano de la cámara
	var base := camara.global_transform.basis
	var pixel: float = camara.size / PIXELES_ALTO
	var punto := foco + sacudida + _empujon
	var x: float = snappedf(punto.dot(base.x), pixel)
	var y: float = snappedf(punto.dot(base.y), pixel)
	var z: float = punto.dot(base.z)
	global_position = base.x * x + base.y * y + base.z * z


func _unhandled_key_input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo or _girando:
		return
	if tecla.physical_keycode == KEY_Q:
		_girar(Constantes.CAMARA_PASO_ROTACION_GRADOS)
	elif tecla.physical_keycode == KEY_E:
		_girar(-Constantes.CAMARA_PASO_ROTACION_GRADOS)


func _girar(grados: float) -> void:
	_girando = true
	var tween: Tween = create_tween()
	tween.tween_property(self, "rotation_degrees:y", rotation_degrees.y + grados, 0.25).set_trans(Tween.TRANS_SINE)
	tween.finished.connect(func() -> void: _girando = false)
