class_name ColorAleacion
extends RefCounted
# Color de cada aleación (docs/arte.md: "Aleaciones"): cartas, Forja, balas y
# aura de los tanques usan el mismo.

const COLORES: Dictionary = {
	"hielo": Paleta.HIELO,
	"voltio": Paleta.VOLTIO,
	"plomo": Paleta.ACERO_MEDIO,
	"espejo": Paleta.ESPEJO,
	"excavadora": Paleta.EXCAVADORA,
	"soldadura": Paleta.SOLDADURA,
	"radar": Paleta.RADAR,
	"polvora": Paleta.BRASA,
	"metralla": Paleta.ORO_LUZ,
	"rebote": Paleta.AZUL_LUZ,
	"turbina": Paleta.BLANCO,
}


static func de(nombre: String) -> Color:
	return COLORES.get(nombre, Paleta.BLANCO)


## Color de texto que se lee encima de ese color.
static func texto_sobre(nombre: String) -> Color:
	return Paleta.BLANCO if nombre in ["plomo", "excavadora"] else Paleta.CONTORNO
