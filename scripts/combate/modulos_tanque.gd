class_name ModulosTanque
extends RefCounted
# Elige los módulos voxel del tanque a partir de sus cualidades
# (docs/arte.md: "Tanque modular"). Solo es aspecto: no cambia nada del juego.

const RUTA_MODELOS: String = "res://assets/modelos/"
## Lado (en voxels) de la caja de cada cañón: su eje va a la mitad.
const CANON_LADO: Dictionary = {"fino": 3, "medio": 4, "grueso": 5}


## Devuelve las rutas de los .obj de cada módulo.
## pintura: "oliva", "arena" o "acero" (cosmético). equipo: 0 azul, 1 rojo.
static func elegir(cualidades: CalculoTanque.Cualidades, pintura: String, equipo: int) -> Dictionary:
	return {
		"casco": RUTA_MODELOS + "casco_%s_%s.obj" % [tamano_casco(cualidades.blindaje), pintura],
		"canon": RUTA_MODELOS + "canon_%s.obj" % grosor_canon(cualidades.dano_por_disparo),
		"orugas": RUTA_MODELOS + "orugas_%s.obj" % tipo_orugas(cualidades.velocidad),
		"torreta": RUTA_MODELOS + "torreta_%s.obj" % ("azul" if equipo == 0 else "rojo"),
	}


static func tamano_casco(blindaje: int) -> String:
	if blindaje >= Constantes.CASCO_L_BLINDAJE_MINIMO:
		return "L"
	if blindaje >= Constantes.CASCO_M_BLINDAJE_MINIMO:
		return "M"
	return "S"


static func grosor_canon(dano: int) -> String:
	if dano >= Constantes.PESO_DANO_ALTO:
		return "grueso"
	if dano >= Constantes.PESO_DANO_MEDIO:
		return "medio"
	return "fino"


static func tipo_orugas(velocidad: float) -> String:
	return "finas" if velocidad > Constantes.VELOCIDAD_MEDIA else "anchas"


## Altura (en unidades) de la cara superior de cada casco, donde va la torreta.
## Sale de tools/voxel/generar_modelos.py (ALTURA_CASCO, en voxels de 1/8).
static func altura_casco(tamano: String) -> float:
	var voxels: Dictionary = {"S": 5, "M": 6, "L": 7}
	return voxels[tamano] / 8.0


## Desplazamiento vertical del cañón para que su eje quede a media torreta.
static func altura_canon(grosor: String) -> float:
	var voxels: Dictionary = {"fino": 0.0, "medio": -0.5, "grueso": -1.0}
	return voxels[grosor] / 8.0
