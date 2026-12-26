class_name TextosTipo
extends RefCounted
# Qué tiene de especial cada tipo de tanque, para la ficha que se abre con la
# «!» de su carta. Los números salen de Constantes, así no se desfasan si se
# cambia el equilibrio. "gana" y "sufre" vienen de los duelos del simulador
# (docs/informe_equilibrio_estrategia.md).


## { especial, consejo, papel, gana, sufre } de un tipo.
static func de(tipo: String) -> Dictionary:
	var datos: Dictionary = {}
	for fila: Dictionary in Constantes.ESTRATEGIA_TIPOS:
		if fila["id"] == tipo:
			datos = fila
	var mueve: int = datos.get("velocidad", 0) + Constantes.ESTRATEGIA_MOVIMIENTO_EXTRA
	match tipo:
		"explorador":
			return {
				"especial": "El más rápido: se mueve %d casillas por turno. Por la espalda hace x%s más daño, además del x%s normal." % [mueve, _num(Constantes.ESTRATEGIA_EXPLORADOR_ESPALDA), _num(Constantes.ESTRATEGIA_DANO_ESPALDA)],
				"consejo": "Rodea al enemigo, dispárale por detrás y escóndete tras unos sacos.",
				"papel": "FLANQUEAR", "gana": "FRANCOTIRADOR, CAZACARROS", "sufre": "PESADO, MORTERO, LANZAMINAS",
			}
		"lanzaminas":
			return {
				"especial": "Al empezar siembra %d minas en las casillas de delante. Quien pisa una se para y recibe %d. El rival no las ve." % [Constantes.ESTRATEGIA_MINAS, Constantes.ESTRATEGIA_MINA_DANO],
				"consejo": "Colócalo mirando por donde vendrá el rival: sus minas cierran el paso.",
				"papel": "DEFENDER", "gana": "EXPLORADOR", "sufre": "FRANCOTIRADOR, MORTERO",
			}
		"francotirador":
			return {
				"especial": "Dispara hasta a %d casillas, pero solo en línea recta por su fila o columna. Dispara un turno sí y otro no, y nunca a un tanque pegado." % datos["alcance"],
				"consejo": "Atrás, en una columna despejada. Muévete para ponerte en línea y dispara.",
				"papel": "A DISTANCIA", "gana": "LANZAMINAS, CAZACARROS", "sufre": "EXPLORADOR, MEDIO",
			}
		"ingeniero":
			return {
				"especial": "Al empezar tu fase repara %d de vida a sí mismo y a cada aliado pegado a él." % Constantes.ESTRATEGIA_INGENIERO_REPARA,
				"consejo": "Acaba cada turno pegado a tu tanque más fuerte.",
				"papel": "APOYO", "gana": "MEDIO, FRANCOTIRADOR", "sufre": "MORTERO, CAZACARROS",
			}
		"mortero":
			return {
				"especial": "Dispara por encima de rocas, muros y tanques, de %d a %d casillas, y salpica la mitad a los vecinos. Las coberturas no le frenan. De cerca no puede disparar." % [datos["alcance_min"], datos["alcance"]],
				"consejo": "Atrás del todo: castiga al que se esconde tras los sacos.",
				"papel": "DESDE ATRÁS", "gana": "PESADO, MEDIO, INGENIERO", "sufre": "CAZACARROS",
			}
		"cazacarros":
			return {
				"especial": "Pega fortísimo, pero solo hacia delante: hacia donde dio su último paso o hacia donde lo giraste al colocarlo.",
				"consejo": "Muévete para encarar al enemigo y dispara en el mismo turno.",
				"papel": "EMBOSCADA", "gana": "MORTERO, MEDIO, INGENIERO", "sufre": "EXPLORADOR, PESADO",
			}
		"medio":
			return {
				"especial": "Sin trucos: buena vida, buen daño y se mueve %d casillas por turno. Sirve en cualquier sitio." % mueve,
				"consejo": "En primera línea: avanza, dispara y ponte a cubierto.",
				"papel": "PRIMERA LÍNEA", "gana": "EXPLORADOR, FRANCOTIRADOR", "sufre": "CAZACARROS, PESADO",
			}
	return {
		"especial": "Provoca: los enemigos a %d casillas o menos que lo tengan a tiro solo pueden dispararle a él." % Constantes.ESTRATEGIA_PESADO_PROVOCA,
		"consejo": "Delante de todo, para que le disparen a él y no a los demás.",
		"papel": "TAPAR", "gana": "CASI TODOS", "sufre": "MORTERO",
	}


## La habilidad en una línea corta (para la ficha rápida de la batalla).
static func resumen(tipo: String) -> String:
	return {
		"explorador": "POR LA ESPALDA, AÚN MÁS DAÑO",
		"lanzaminas": "SUS MINAS PARAN Y HIEREN",
		"francotirador": "SOLO EN LÍNEA · UN TURNO SÍ Y OTRO NO",
		"ingeniero": "REPARA %d A SÍ Y A LOS PEGADOS" % Constantes.ESTRATEGIA_INGENIERO_REPARA,
		"mortero": "POR ENCIMA DE TODO · SALPICA",
		"cazacarros": "SOLO DISPARA HACIA DELANTE",
		"medio": "SIN TRUCOS",
		"pesado": "PROVOCA A %d: LE TIENEN QUE DISPARAR" % Constantes.ESTRATEGIA_PESADO_PROVOCA,
	}.get(tipo, "")


## Nombre que cabe en la carta (72 px).
static func nombre_corto(tanque: TanqueEstrategia) -> String:
	return "FRANCOTIR." if tanque.tipo == "francotirador" else tanque.nombre().to_upper()


## Nota de los Maestros (Explorador y Pesado) sobre los escuadrones.
static func nota_maestro() -> String:
	return "MAESTRO: en escuadrón, su ventaja cuenta x%s." % _num(Constantes.ESTRATEGIA_MAESTROS_MULTIPLICA)


static func _num(valor: float) -> String:
	return str(int(valor)) if is_equal_approx(valor, roundf(valor)) else str(valor).replace(".", ",")
