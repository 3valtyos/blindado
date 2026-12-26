class_name Sonido
extends Node
# Efectos cortos (assets/sonidos/*.wav, generados por
# tools/sonido/generar_sonidos.py). Un grupo fijo de reproductores; si todos
# están sonando, se reutiliza el más antiguo. El nodo es el autoload
# "Altavoz"; desde cualquier script se usa con las funciones estáticas:
#   Sonido.tocar("boton")                       -> en la UI
#   Sonido.tocar_en("disparo", posicion_mundo)  -> en la guerra, más flojo lejos

const CANALES: int = 20
const DISTANCIA_SILENCIO: float = 30.0  ## a esta distancia del oyente ya no se oye.
const VARIACION_TONO: float = 0.06

## Punto del mundo desde el que se "oye" (lo pone la cámara de la guerra).
static var oyente: Vector3 = Vector3.ZERO
static var _yo: Sonido

var _reproductores: Array[AudioStreamPlayer] = []
var _siguiente: int = 0
var _cache: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_yo = self
	_rng.randomize()
	for i in CANALES:
		var reproductor := AudioStreamPlayer.new()
		add_child(reproductor)
		_reproductores.append(reproductor)


static func tocar(nombre: String, volumen_db: float = 0.0, tono: float = 1.0) -> void:
	if is_instance_valid(_yo):
		_yo._tocar(nombre, volumen_db, tono)


## Igual que tocar(), pero baja con la distancia al oyente.
static func tocar_en(nombre: String, posicion: Vector3, volumen_db: float = 0.0, tono: float = 1.0) -> void:
	var distancia: float = Vector2(posicion.x - oyente.x, posicion.z - oyente.z).length()
	var cercania: float = clampf(1.0 - distancia / DISTANCIA_SILENCIO, 0.0, 1.0)
	if cercania > 0.0:
		tocar(nombre, volumen_db + linear_to_db(cercania), tono)


func _tocar(nombre: String, volumen_db: float, tono: float) -> void:
	var stream := _cargar(nombre)
	if stream == null:
		return
	var reproductor := _libre()
	reproductor.stream = stream
	reproductor.volume_db = volumen_db
	reproductor.pitch_scale = tono * _rng.randf_range(1.0 - VARIACION_TONO, 1.0 + VARIACION_TONO)
	reproductor.play()


func _libre() -> AudioStreamPlayer:
	for reproductor in _reproductores:
		if not reproductor.playing:
			return reproductor
	_siguiente = (_siguiente + 1) % CANALES
	return _reproductores[_siguiente]


func _cargar(nombre: String) -> AudioStream:
	if _cache.has(nombre):
		return _cache[nombre]
	var ruta := "res://assets/sonidos/%s.wav" % nombre
	var stream: AudioStream = load(ruta) if ResourceLoader.exists(ruta) else null
	_cache[nombre] = stream
	return stream
