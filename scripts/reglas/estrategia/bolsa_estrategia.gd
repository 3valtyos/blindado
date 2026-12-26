class_name BolsaEstrategia
extends RefCounted
# La bolsa de 40 tanques del Modo Estrategia, con el reparto de la baraja del
# Mus a 8 reyes (las mismas cantidades por Nivel que la bolsa de piezas). Con
# semilla propia para que sea reproducible.

var _tanques: Array[TanqueEstrategia] = []
var _rng := RandomNumberGenerator.new()


func _init(semilla: int = -1) -> void:
	if semilla >= 0:
		_rng.seed = semilla
	else:
		_rng.randomize()
	for i in Constantes.NIVELES_CANTIDADES.size():
		for _j in Constantes.NIVELES_CANTIDADES[i]:
			_tanques.append(TanqueEstrategia.new(i + 1))
	_barajar()


func restantes() -> int:
	return _tanques.size()


func repartir(cantidad: int) -> Array[TanqueEstrategia]:
	assert(cantidad <= _tanques.size(), "No quedan suficientes tanques en la bolsa")
	var mano: Array[TanqueEstrategia] = []
	for _i in cantidad:
		mano.append(_tanques.pop_back())
	return mano


func devolver(tanques: Array[TanqueEstrategia]) -> void:
	_tanques.append_array(tanques)
	_barajar()


## Taller: roba antes de devolver, así no te vuelve en el acto lo que tiras.
func descartar_y_robar(a_descartar: Array[TanqueEstrategia]) -> Array[TanqueEstrategia]:
	assert(a_descartar.size() <= Constantes.ESTRATEGIA_TALLER_MAXIMO, "En el Taller se cambian como mucho 2")
	var nuevos := repartir(a_descartar.size())
	devolver(a_descartar)
	return nuevos


func _barajar() -> void:
	for i in range(_tanques.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var temporal := _tanques[i]
		_tanques[i] = _tanques[j]
		_tanques[j] = temporal
