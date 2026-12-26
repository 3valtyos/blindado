class_name Bolsa
extends RefCounted
# La bolsa de 40 piezas: la crea, la baraja y reparte. Usa una semilla propia
# (no el RNG global) para que el barajado sea reproducible en los tests.


var _piezas: Array[Pieza] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()


func _init(semilla: int = -1) -> void:
	if semilla >= 0:
		_rng.seed = semilla
	else:
		_rng.randomize()
	_llenar()


func piezas_restantes() -> int:
	return _piezas.size()


func repartir(cantidad: int) -> Array[Pieza]:
	assert(cantidad <= _piezas.size(), "No quedan suficientes piezas en la bolsa")
	var repartidas: Array[Pieza] = []
	for _i in cantidad:
		repartidas.append(_piezas.pop_back())
	return repartidas


func devolver(piezas: Array[Pieza]) -> void:
	_piezas.append_array(piezas)
	_barajar()


func descartar_y_robar(a_descartar: Array[Pieza]) -> Array[Pieza]:
	# Roba antes de devolver: así no puedes recibir en el acto la misma
	# pieza que acabas de descartar (sí puede volver a salirte en la
	# siguiente ronda de Taller, una vez reincorporada a la bolsa).
	var nuevas: Array[Pieza] = repartir(a_descartar.size())
	devolver(a_descartar)
	return nuevas


func _llenar() -> void:
	_piezas.clear()
	for i in Constantes.NIVELES_NOMBRES.size():
		var nivel: int = i + 1
		for _j in Constantes.NIVELES_CANTIDADES[i]:
			var pieza := Pieza.new(nivel, Constantes.NIVELES_PESOS[i], Constantes.NIVELES_NOMBRES[i])
			pieza.aleacion = Aleaciones.sortear_para_caja(_rng)
			_piezas.append(pieza)
	_barajar()


func _barajar() -> void:
	for i in range(_piezas.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var temporal: Pieza = _piezas[i]
		_piezas[i] = _piezas[j]
		_piezas[j] = temporal
