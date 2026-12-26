class_name Calor
extends RefCounted
# Lógica pura del calor del cañón (sin nodos), para poder testearla con GUT
# y reutilizarla desde los bots. Ver docs/reglamento.md: "La modificación —
# Sobrecalentamiento".

signal sobrecalentado
signal enfriado


var calor_actual: float = 0.0
var bloqueado: bool = false
## 1 = normal; con el acople de Refrigeración vale
## Constantes.REFRIGERACION_FACTOR_ENFRIAMIENTO (el calor baja el doble de rápido).
var factor_enfriamiento: float = 1.0

var _tiempo_bloqueo_restante: float = 0.0


func disparar() -> bool:
	if bloqueado:
		return false
	calor_actual += Constantes.CALOR_POR_DISPARO
	if calor_actual >= Constantes.CALOR_MAXIMO:
		calor_actual = Constantes.CALOR_MAXIMO
		bloqueado = true
		_tiempo_bloqueo_restante = Constantes.SOBRECALENTAMIENTO_DURACION_SEGUNDOS
		sobrecalentado.emit()
	return true


## Calor que te meten desde fuera (la aleación Voltio del rival). Puede
## sobrecalentarte, como un disparo; si ya estás bloqueado, no hace nada.
func anadir(cantidad: float) -> void:
	if bloqueado or cantidad <= 0.0:
		return
	calor_actual = minf(calor_actual + cantidad, Constantes.CALOR_MAXIMO)
	if calor_actual >= Constantes.CALOR_MAXIMO:
		bloqueado = true
		_tiempo_bloqueo_restante = Constantes.SOBRECALENTAMIENTO_DURACION_SEGUNDOS
		sobrecalentado.emit()


func procesar(delta: float) -> void:
	if bloqueado:
		_tiempo_bloqueo_restante -= delta
		if _tiempo_bloqueo_restante <= 0.0:
			bloqueado = false
			calor_actual = 0.0
			enfriado.emit()
	elif calor_actual > 0.0:
		calor_actual = maxf(
			0.0, calor_actual - Constantes.CALOR_ENFRIAMIENTO_POR_SEGUNDO * factor_enfriamiento * delta
		)


func fraccion() -> float:
	return calor_actual / Constantes.CALOR_MAXIMO
