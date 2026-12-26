class_name PerfilBot
extends RefCounted
# El estilo de un bot: prudente, agresivo o de apoyo. Los números están en
# Constantes.BOT_PERFILES; aquí solo se leen con nombre y tipo.

var nombre: String = "prudente"
var distancia_min: float
var distancia_max: float
var calor_maximo: float
var vida_retirada: float
var reaccion: float
var error: float
var prediccion: float
var distancia_companero: float
var taller_vida: float
var taller_punteria: float
var taller_dano: float
var taller_velocidad: float
var taller_acoples: float
## tipo de aleación ("disparo", "defensa"...) -> cuánto le gusta en la Forja.
var forja: Dictionary = {}


static func por_nombre(p_nombre: String) -> PerfilBot:
	var clave: String = p_nombre if Constantes.BOT_PERFILES.has(p_nombre) else "prudente"
	var datos: Dictionary = Constantes.BOT_PERFILES[clave]
	var perfil := PerfilBot.new()
	perfil.nombre = clave
	perfil.distancia_min = datos["distancia_min"]
	perfil.distancia_max = datos["distancia_max"]
	perfil.calor_maximo = datos["calor_maximo"]
	perfil.vida_retirada = datos["vida_retirada"]
	perfil.reaccion = datos["reaccion"]
	perfil.error = datos["error"]
	perfil.prediccion = datos["prediccion"]
	perfil.distancia_companero = datos["distancia_companero"]
	perfil.taller_vida = datos["taller_vida"]
	perfil.taller_punteria = datos["taller_punteria"]
	perfil.taller_dano = datos["taller_dano"]
	perfil.taller_velocidad = datos["taller_velocidad"]
	perfil.taller_acoples = datos["taller_acoples"]
	for tipo in ["disparo", "defensa", "movimiento", "equipo", "informacion"]:
		perfil.forja[tipo] = datos["forja_" + tipo]
	return perfil
