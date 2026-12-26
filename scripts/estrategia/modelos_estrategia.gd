class_name ModelosEstrategia
extends RefCounted
# Aspecto propio de cada tipo de tanque del Modo Estrategia: cambia las mallas
# de un Tanque normal por las de tools/voxel/modelos_estrategia.py y coloca
# torreta, cañón y punta. Solo es aspecto. Las medidas están en voxels de 1/8
# y salen de ese script (altura del casco, centro de la torreta, etc.).

const RUTA: String = "res://assets/modelos/"
const VOXEL: float = 1.0 / 8.0

## orugas, torreta (x, y, z en voxels sobre el centro del casco), cañón (eje
## del cañón: x, y de ese eje y z de su arranque, en voxels y en el tanque),
## grosor (lado de la caja del cañón) y largo (del cañón).
const MEDIDAS: Dictionary = {
	"explorador": {"orugas": "finas", "torreta": Vector3(0, 5, 0), "canon": Vector3(0, 6, -1.6), "lado": 3, "largo": 6},
	"lanzaminas": {"orugas": "anchas", "torreta": Vector3(0, 5, -3), "canon": Vector3(0, 6, -4.5), "lado": 3, "largo": 5},
	"francotirador": {"orugas": "finas", "torreta": Vector3(0, 5, -1), "canon": Vector3(0, 6.5, -4.5), "lado": 3, "largo": 12},
	"ingeniero": {"orugas": "anchas", "torreta": Vector3(0, 5, -2), "canon": Vector3(-2, 6.5, -4), "lado": 3, "largo": 4},
	"mortero": {"orugas": "anchas", "torreta": Vector3(0, 5, 1), "canon": Vector3(0, 13, -1.5), "lado": 0, "largo": 0},
	"cazacarros": {"orugas": "anchas", "torreta": Vector3(2, 8, 3), "canon": Vector3(0, 5, -6), "lado": 5, "largo": 10},
	"medio": {"orugas": "finas", "torreta": Vector3(0, 6, 1), "canon": Vector3(0, 7.5, -2.5), "lado": 4, "largo": 9},
	"pesado": {"orugas": "anchas", "torreta": Vector3(0, 7, 1), "canon": Vector3(0, 8.5, -3.5), "lado": 5, "largo": 11},
}


## Pone el aspecto del tipo a un Tanque ya montado (después de su _ready).
static func aplicar(tanque: Tanque, tipo: String, equipo: int, pintura: String) -> void:
	var medidas: Dictionary = MEDIDAS[tipo]
	var tripulacion: String = "azul" if equipo == 0 else "rojo"
	tanque.burbuja_escudo.visible = false  # en este modo no hay escudos
	tanque.malla_orugas.mesh = load(RUTA + "orugas_%s.obj" % medidas["orugas"])
	tanque.malla_casco.mesh = load(RUTA + "estr_casco_%s_%s.obj" % [tipo, pintura])
	tanque.malla_torreta.mesh = load(RUTA + "estr_torreta_%s_%s.obj" % [tipo, tripulacion])
	var ruta_canon: String = RUTA + "estr_canon_%s.obj" % tipo
	tanque.malla_canon.mesh = load(ruta_canon) if ResourceLoader.exists(ruta_canon) else null
	var en_torreta: Vector3 = medidas["torreta"] * VOXEL
	tanque.torreta.position = en_torreta
	tanque.malla_torreta.position = Vector3.ZERO
	var lado: float = medidas["lado"]
	var base_canon: Vector3 = medidas["canon"] * VOXEL
	base_canon.y -= lado / 2.0 * VOXEL  # el dato es el eje; la malla nace en su base
	tanque.malla_canon.position = base_canon - en_torreta
	tanque.canon_punta.position = Vector3(0.0, lado / 2.0 * VOXEL, -float(medidas["largo"]) * VOXEL)
