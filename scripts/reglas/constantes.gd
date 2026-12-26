class_name Constantes
extends RefCounted

# ---------------------------------------------------------------------------
# Piezas y bolsa (docs/reglamento.md: "Material"). Reglas fijas: no se tocan
# sin cambiar también el reglamento.
# ---------------------------------------------------------------------------
const NIVELES_NOMBRES: Array[String] = [
	"Remache", "Perno", "Placa", "Engranaje", "Oruga", "Cañón", "Torreta", "Reactor"
]
const NIVELES_PESOS: Array[int] = [1, 4, 5, 6, 7, 10, 10, 10]
const NIVELES_CANTIDADES: Array[int] = [8, 4, 4, 4, 4, 4, 4, 8]
const TOTAL_PIEZAS_BOLSA: int = 40
const PIEZAS_POR_REPARTO: int = 4
const RONDAS_TALLER_MAXIMO: int = 2
const TALLER_DURACION_SEGUNDOS: float = 15.0

# ---------------------------------------------------------------------------
# Blindaje y Puntería (docs/reglamento.md: "Despliegue"). Por Nivel, como el
# Grande/Chica del Mus (ver la tabla de traducción del reglamento).
# ---------------------------------------------------------------------------
const BLINDAJE_MULTIPLICADOR: int = 10
const PUNTERIA_BASE: int = 10
const PUNTERIA_MINIMA: int = 1
const PUNTERIA_MAXIMA: int = 7

# ---------------------------------------------------------------------------
# Peso -> daño y velocidad (docs/reglamento.md, tabla de "Despliegue"). El
# orden 31 > 32/40 > 33-37 > <31 reproduce el orden real de "Juego" del Mus
# (31, 32, 40, 37, 36, 35, 34, 33); 38 y 39 no existen porque, igual que en
# el Mus no hay cartas de valor 8 o 9, no hay forma de sumar esas cifras con
# los pesos de las piezas (1, 4, 5, 6, 7, 10).
# Los daños sí son del reglamento; las velocidades concretas (más allá del
# orden Rápida > Media > Lenta) son balance nuestro, ajustable aquí.
# ---------------------------------------------------------------------------
const PESO_PERFECTO: int = 31
const PESO_VALORES_DANO_ALTO: Array[int] = [32, 40]
const PESO_RANGO_DANO_MEDIO_MIN: int = 33
const PESO_RANGO_DANO_MEDIO_MAX: int = 37
const PESO_MINIMO_POSIBLE: int = 4  ## 4 piezas Remache (Nivel 1, 1 t) a la vez.
const PESO_REFERENCIA_RAPIDA: int = 30  ## "cuanto más cerca de 30 t, más rápida".

const PESO_DANO_PERFECTO: int = 20
const PESO_DANO_ALTO: int = 25
const PESO_DANO_MEDIO: int = 15
const PESO_DANO_BAJO: int = 10

# Unidades de Godot por segundo, a la escala de la arena grande (48×48).
const VELOCIDAD_MEDIA: float = 4.4
const VELOCIDAD_LENTA: float = 3.5
const VELOCIDAD_RAPIDA_MAXIMA: float = 5.6  ## a 30 t exactas.
const VELOCIDAD_RAPIDA_MINIMA: float = 4.8  ## en el extremo ligero (PESO_MINIMO_POSIBLE).

# ---------------------------------------------------------------------------
# Acoples (docs/reglamento.md: "Acoples: si tienes piezas iguales..."). Reglas
# fijas, salvo que se diga lo contrario.
# ---------------------------------------------------------------------------
const ESCUDO_NORMAL: int = 30
const ESCUDO_MAESTRA: int = 50

# Ventajas de los acoples en combate (reglamento: "el calor del cañón baja el
# doble de rápido", "un acelerón cada 6 s"). La duración y la fuerza del
# acelerón son balance nuestro.
const REFRIGERACION_FACTOR_ENFRIAMIENTO: float = 2.0
const TURBO_INTERVALO_SEGUNDOS: float = 6.0
const TURBO_DURACION_SEGUNDOS: float = 0.6
const TURBO_FACTOR_VELOCIDAD: float = 2.2

# ---------------------------------------------------------------------------
# Guerra (docs/reglamento.md: "Fase 3 — Guerra de tanques").
# ---------------------------------------------------------------------------
const GUERRA_DURACION_SEGUNDOS: float = 45.0  ## lo que dura cada ronda de guerra.
# Puntería -> dispersión: con la puntería máxima la bala va recta; cada punto
# por debajo abre el cono este número de grados (balance nuestro).
const DISPERSION_GRADOS_POR_PUNTO: float = 3.0
const VELOCIDAD_BALA: float = 18.0
const ALCANCE_BALA_SEGUNDOS: float = 1.15  ## ≈ 21 unidades: algo más que media pantalla.
const CADENCIA_DISPARO_SEGUNDOS: float = 0.3
const COBERTURA_SACOS_VIDA: int = 60  ## los sacos terreros se rompen a disparos.
const COBERTURA_CAJAS_VIDA: int = 30  ## las cajas de madera, antes.

# Manejo del tanque (balance nuestro): arranca y frena en un instante corto,
# no de golpe, para que se note el peso sin volverse torpe.
const TANQUE_ACELERACION: float = 26.0  ## u/s²
const TANQUE_FRENADA: float = 34.0  ## u/s²

# Arena grande: un mapa de casillas (scripts/combate/mapas.gd).
const ARENA_CELDA: float = 2.0  ## lado de cada casilla del mapa, en unidades.
const GUERRA_CUENTA_ATRAS_SEGUNDOS: float = 3.0  ## "3, 2, 1, ¡A LA GUERRA!".

# ---------------------------------------------------------------------------
# Tiempos del reparto y del despliegue (docs/reglamento.md, fases 1 y 2).
# ---------------------------------------------------------------------------
# El reparto va con calma: la caja baja en paracaídas, se sacude, salta la
# tapa y suelta las piezas tapadas; cada pieza se descubre al tocarla.
const REPARTO_DESCENSO_CAJA_SEGUNDOS: float = 2.4  ## bajando en paracaídas.
const REPARTO_CAIDA_CAJA_SEGUNDOS: float = 0.35  ## el último tramo, ya sin paracaídas.
const REPARTO_SACUDIDAS_SEGUNDOS: float = 1.2  ## la caja tiembla antes de abrirse.
const REPARTO_SALTO_PIEZA_SEGUNDOS: float = 0.5  ## cada pieza tapada sale de la caja.
const REPARTO_PISTA_RAREZA_SEGUNDOS: float = 0.7
const REPARTO_REVELACION_SEGUNDOS: float = 1.1
const REPARTO_RECUENTO_SEGUNDOS: float = 0.6
const REPARTO_ULTIMA_PIEZA_SEGUNDOS: float = 1.6  ## tensión antes de la última.
const TALLER_ABANICO_SEGUNDOS: float = 1.0
const DESPLIEGUE_DURACION_SEGUNDOS: float = 5.0

# ---------------------------------------------------------------------------
# Aspecto del tanque según sus cualidades (solo visual, docs/arte.md:
# "Tanque modular"). Blindaje va de 20 a 160.
# ---------------------------------------------------------------------------
const CASCO_M_BLINDAJE_MINIMO: int = 80
const CASCO_L_BLINDAJE_MINIMO: int = 120

# Etiqueta de cada pieza en las cartas: las 2 más bajas cuentan para la
# Puntería y las 2 más altas para el Blindaje; si no ayudan, son "relleno".
const ROL_PUNTERIA_NIVEL_MAXIMO: int = 3
const ROL_BLINDAJE_NIVEL_MINIMO: int = 5

const CALOR_MAXIMO: float = 100.0
const CALOR_POR_DISPARO: float = 20.0
const CALOR_ENFRIAMIENTO_POR_SEGUNDO: float = 25.0

# Reglas fijas de docs/reglamento.md (no son valores de relleno):
const SOBRECALENTAMIENTO_DURACION_SEGUNDOS: float = 3.0
const VELOCIDAD_AL_DISPARAR_FACTOR: float = 0.5

# Cámara, según docs/arte.md:
const CAMARA_INCLINACION_GRADOS: float = 35.0
const CAMARA_PASO_ROTACION_GRADOS: float = 90.0
# La cámara de la guerra sigue a tu tanque y se adelanta un poco hacia donde
# apuntas (balance nuestro).
const CAMARA_TAMANO: float = 13.0  ## alto de la vista ortográfica, en unidades.
const CAMARA_SUAVIDAD: float = 7.0  ## cuanto más alto, más pegada al tanque.
const CAMARA_ADELANTO_MAXIMO: float = 3.5  ## unidades hacia la mirilla.

# Sensación de combate (docs/propuestas_diversion.md, apartado D: "Vlambeer").
## Velocidad que te da un impacto, por cada punto de daño: empuja, no paraliza.
const EMPUJE_IMPACTO_POR_DANO: float = 0.22
const PARON_ACIERTO_SEGUNDOS: float = 0.035  ## congelado breve cuando aciertas.
const PARON_DESTRUCCION_SEGUNDOS: float = 0.07
const CAMARA_LENTA_ESCALA: float = 0.25  ## ralentí al caer el último tanque de una tripulación.
const CAMARA_LENTA_SEGUNDOS: float = 0.9  ## en tiempo real.
const CAMARA_EMPUJON_DISPARO: float = 0.18  ## unidades que retrocede la cámara al disparar tú.

# Avisos de aleaciones rivales (solo se ven; no cambian ninguna regla).
# Se ven en los bordes de tu pantalla, nunca sobre los tanques.
const AVISO_VOLTIO_SEGUNDOS: float = 0.7  ## rayos tras un impacto con Voltio.
const AVISO_ESPEJO_SEGUNDOS: float = 0.8  ## esquirlas de espejo si te devuelven la bala.
const AVISO_EMBESTIDA_SEGUNDOS: float = 0.9  ## grietas y tierra si te embiste una Excavadora.
const AVISO_EMBESTIDA_TEMBLOR: float = 0.7  ## sacudida de cámara si te embisten.
const AVISO_CURA_SEGUNDOS: float = 0.9  ## soldadura en el borde de tu pantalla si un compañero te repara.
const AVISO_CURA_AGRUPAR: float = 0.4  ## las reparaciones se suman en un solo "+N".
# Cada cuánto sale cada efecto visual de las aleaciones (en segundos).
const VISUAL_TURBINA_LINEAS: float = 0.05  ## líneas de velocidad al moverse.
const VISUAL_PLOMO_POLVO: float = 0.22  ## polvo pesado de las orugas.
const VISUAL_RADAR_ONDA: float = 2.5
const VISUAL_RADAR_BARRIDO: float = 1.1  ## lo que tarda una vuelta del barrido.
const VISUAL_RADAR_RADIO: float = 4.0
const VISUAL_TURBINA_FANTASMA: float = 0.08  ## cada cuánto deja una silueta.
const VISUAL_TURBINA_FANTASMA_VIDA: float = 0.3
const VISUAL_ESPEJO_BRILLO: float = 1.4  ## mientras el reflejo está listo.

# ---------------------------------------------------------------------------
# Bots (docs/reglamento.md: "Bots desde el primer día, que elijan piezas en el
# Taller y luchen con estilos distintos (prudente, agresivo, de apoyo)").
# Todo es balance nuestro. Distancias en unidades; fracciones entre 0 y 1.
#   distancia_min/max: a qué distancia del rival le gusta pelear.
#   calor_maximo: deja de disparar al llegar a esta fracción de calor.
#   vida_retirada: con menos vida que esto, se retira a cubrirse.
#   reaccion: segundos viendo al rival antes del primer disparo.
#   error: cuánto puede fallar al apuntar (unidades, se corrige con el tiempo).
#   prediccion: cuánto adelanta el tiro al movimiento del rival.
#   distancia_companero: si es > 0, no se aleja más que esto de su compañero.
#   taller_*: cuánto le importa cada cualidad al elegir piezas en el Taller.
#   forja_*: cuánto le gusta cada tipo de aleación en la Forja.
# ---------------------------------------------------------------------------
const BOT_PERFILES: Dictionary = {
	"prudente": {
		"distancia_min": 9.0, "distancia_max": 14.0, "calor_maximo": 0.6, "vida_retirada": 0.45,
		"reaccion": 0.5, "error": 1.4, "prediccion": 0.7, "distancia_companero": 0.0,
		"taller_vida": 1.3, "taller_punteria": 0.8, "taller_dano": 0.6, "taller_velocidad": 0.5,
		"taller_acoples": 1.2,
		"forja_disparo": 0.8, "forja_defensa": 1.4, "forja_movimiento": 0.7, "forja_equipo": 1.0, "forja_informacion": 1.1,
	},
	"agresivo": {
		"distancia_min": 4.0, "distancia_max": 8.0, "calor_maximo": 1.0, "vida_retirada": 0.15,
		"reaccion": 0.35, "error": 1.6, "prediccion": 0.6, "distancia_companero": 0.0,
		"taller_vida": 0.9, "taller_punteria": 0.5, "taller_dano": 1.4, "taller_velocidad": 1.0,
		"taller_acoples": 0.8,
		"forja_disparo": 1.5, "forja_defensa": 0.7, "forja_movimiento": 1.1, "forja_equipo": 0.5, "forja_informacion": 0.6,
	},
	"apoyo": {
		"distancia_min": 7.0, "distancia_max": 11.0, "calor_maximo": 0.8, "vida_retirada": 0.3,
		"reaccion": 0.4, "error": 1.3, "prediccion": 0.8, "distancia_companero": 7.0,
		"taller_vida": 0.8, "taller_punteria": 1.3, "taller_dano": 0.7, "taller_velocidad": 1.1,
		"taller_acoples": 1.0,
		"forja_disparo": 0.9, "forja_defensa": 0.9, "forja_movimiento": 0.8, "forja_equipo": 1.6, "forja_informacion": 1.3,
	},
}
const BOT_PENSAR_SEGUNDOS: float = 0.25  ## cada cuánto revisa su plan en combate.
const BOT_TALLER_ESPERA_MINIMA: float = 2.0  ## segundos "pensando" antes de cambiar.
const BOT_TALLER_ESPERA_MAXIMA: float = 5.5
const BOT_TALLER_MUESTRAS: int = 48  ## robos simulados para valorar cada descarte.
const BOT_TALLER_MEJORA_MINIMA: float = 0.03  ## si no mejora al menos esto, no cambia.
const BOT_FORJA_BONUS_ACUMULAR: float = 0.5  ## por pieza que ya la lleva: le gusta acumular.

# ---------------------------------------------------------------------------
# Partida a rondas y Forja (docs/reglamento.md: "Rondas y Forja").
# Al mejor de 5: gana la primera tripulación que gane 3 rondas. Entre rondas,
# en la Forja, cada tanque de la tripulación que ha perdido elige una aleación
# de entre FORJA_OFERTAS y la pieza que la recibe.
# ---------------------------------------------------------------------------
const RONDAS_PARA_GANAR: int = 3
const FORJA_OFERTAS: int = 3
const FORJA_DURACION_SEGUNDOS: float = 15.0
const FORJA_BOT_ESPERA_MINIMA: float = 1.5
const FORJA_BOT_ESPERA_MAXIMA: float = 3.5
const FORJA_SALIDA_SEGUNDOS: float = 1.6  ## tras elegir todos, antes de volver a la guerra.
const RONDA_CARTEL_SEGUNDOS: float = 2.8  ## el cartel de fin de ronda, antes de la Forja.

# ---------------------------------------------------------------------------
# Aleaciones (docs/reglamento.md: "Aleaciones"). Nunca cambian Nivel ni Peso.
# Se acumulan: el efecto se multiplica por el número de piezas con esa
# aleación (×1, ×2, ×3, ×4), con topes donde haría falta para no paralizar.
# Máximo 2 aleaciones distintas activas por tanque.
# "nombre" y "texto" son lo que se ve en la Forja; "tipo" agrupa para los bots.
# ---------------------------------------------------------------------------
const ALEACIONES: Dictionary = {
	"hielo": {"nombre": "HIELO", "tipo": "disparo", "texto": "TUS BALAS FRENAN"},
	"voltio": {"nombre": "VOLTIO", "tipo": "disparo", "texto": "CALIENTAN AL RIVAL"},
	"polvora": {"nombre": "PÓLVORA", "tipo": "disparo", "texto": "MÁS DAÑO, BALA GORDA"},
	"metralla": {"nombre": "METRALLA", "tipo": "disparo", "texto": "BALAS EN ABANICO"},
	"rebote": {"nombre": "REBOTE", "tipo": "disparo", "texto": "REBOTAN EN MUROS"},
	"plomo": {"nombre": "PLOMO", "tipo": "defensa", "texto": "MÁS VIDA, MÁS LENTO"},
	"espejo": {"nombre": "ESPEJO", "tipo": "defensa", "texto": "DEVUELVE IMPACTOS"},
	"excavadora": {"nombre": "EXCAVADORA", "tipo": "movimiento", "texto": "ROMPE Y EMBISTE"},
	"turbina": {"nombre": "TURBINA", "tipo": "movimiento", "texto": "MÁS VELOCIDAD"},
	"soldadura": {"nombre": "SOLDADURA", "tipo": "equipo", "texto": "REPARA AL COMPAÑERO"},
	"radar": {"nombre": "RADAR", "tipo": "informacion", "texto": "VES SU CALOR"},
}
const ALEACIONES_MAXIMO_DISTINTAS: int = 2
## Las que no ganan nada con más piezas: no se ofrecen si ya las tienes.
const ALEACIONES_SIN_ACUMULAR: Array[String] = ["radar"]
const ALEACION_PROBABILIDAD_CAJA: float = 0.2  ## 1 de cada 5 piezas sale con aleación.

const HIELO_FRENADO_POR_PIEZA: float = 0.3  ## tus impactos frenan al rival un 30 %...
const HIELO_FRENADO_MAXIMO: float = 0.6  ## ...como mucho un 60 %: frenar sí, paralizar no.
const HIELO_SEGUNDOS: float = 2.0
const VOLTIO_CALOR_POR_PIEZA: float = 0.2  ## fracción de la barra de calor rival.
const POLVORA_DANO_POR_PIEZA: float = 0.25  ## +25 % de daño y bala más gorda.
const METRALLA_DANO_BALA_EXTRA: float = 0.5  ## cada pieza añade una bala con la mitad de daño.
const METRALLA_ABANICO_GRADOS: float = 9.0
const REBOTE_POR_PIEZA: int = 1  ## rebotes en muros por pieza.
const PLOMO_VIDA_POR_PIEZA: int = 20
const PLOMO_LENTITUD_POR_PIEZA: float = 0.1
const ESPEJO_INTERVALO_SEGUNDOS: float = 10.0  ## se divide por el número de piezas.
const EXCAVADORA_DANO_EMBESTIDA_POR_PIEZA: int = 10  ## al chocar con un tanque rival.
const EXCAVADORA_ESPERA_EMBESTIDA_SEGUNDOS: float = 1.0
const TURBINA_VELOCIDAD_POR_PIEZA: float = 0.12
const SOLDADURA_REPARA_POR_SEGUNDO_POR_PIEZA: float = 2.0
const SOLDADURA_DISTANCIA: float = 5.0
const VELOCIDAD_FACTOR_MINIMO: float = 0.6  ## Plomo nunca te deja por debajo de esto.

# ---------------------------------------------------------------------------
# Modo Estrategia (docs/modo_estrategia.md). Los tipos de tanque ocupan el
# lugar de los Niveles del Mus: mismo peso y misma cantidad en la bolsa.
# Alcance y velocidad en casillas.
# ---------------------------------------------------------------------------
const ESTRATEGIA_TIPOS: Array[Dictionary] = [
	{"id": "explorador", "nombre": "Explorador", "vida": 50, "dano": 12, "alcance_min": 1, "alcance": 2, "velocidad": 3},
	{"id": "lanzaminas", "nombre": "Lanzaminas", "vida": 80, "dano": 10, "alcance_min": 1, "alcance": 2, "velocidad": 1},
	{"id": "francotirador", "nombre": "Francotirador", "vida": 50, "dano": 30, "alcance_min": 2, "alcance": 6, "velocidad": 1},
	{"id": "ingeniero", "nombre": "Ingeniero", "vida": 70, "dano": 10, "alcance_min": 1, "alcance": 2, "velocidad": 2},
	{"id": "mortero", "nombre": "Mortero", "vida": 50, "dano": 15, "alcance_min": 3, "alcance": 5, "velocidad": 1},
	{"id": "cazacarros", "nombre": "Cazacarros", "vida": 100, "dano": 26, "alcance_min": 1, "alcance": 4, "velocidad": 1},
	{"id": "medio", "nombre": "Medio", "vida": 120, "dano": 15, "alcance_min": 1, "alcance": 3, "velocidad": 2},
	{"id": "pesado", "nombre": "Pesado", "vida": 140, "dano": 14, "alcance_min": 1, "alcance": 2, "velocidad": 1},
]
const ESTRATEGIA_TANQUES_POR_REPARTO: int = 5
const ESTRATEGIA_TANQUES_SI_PIERDES: int = 6  ## ayuda al que pierde la ronda.
const ESTRATEGIA_TANQUES_DESPLEGADOS: int = 4
const ESTRATEGIA_TALLER_MAXIMO: int = 2
const ESTRATEGIA_RONDAS_PARA_GANAR: int = 2  ## al mejor de 3.
const ESTRATEGIA_COLOCACION_SEGUNDOS: float = 60.0
const ESTRATEGIA_TABLERO: int = 10  ## casillas por lado.
const ESTRATEGIA_FILAS_PROPIAS: int = 3
const ESTRATEGIA_TURNOS_MAXIMOS: int = 12  ## cada turno: tu fase y la del rival.
const ESTRATEGIA_BONUS_VIDA_31: float = 1.10  ## +10 % de vida con 31 t exactas.
const ESTRATEGIA_VIDA_LIGERO: float = 1.35  ## ligero (menos de 31 t): +35 % de vida.
const ESTRATEGIA_VIDA_PESADO: float = 0.90  ## pesado (32 a 40 t): -10 % de vida.
const ESTRATEGIA_DANO_FRENTE: float = 0.5
const ESTRATEGIA_DANO_LADO: float = 1.0
const ESTRATEGIA_DANO_ESPALDA: float = 2.0
const ESTRATEGIA_EXPLORADOR_ESPALDA: float = 1.5  ## extra sobre el ×2 de espalda.
const ESTRATEGIA_MORTERO_VECINAS: float = 0.5
const ESTRATEGIA_PESADO_PROVOCA: int = 2  ## provoca a 2 casillas o menos.
const ESTRATEGIA_MINAS: int = 2  ## Lanzaminas: minas que siembra delante.
const ESTRATEGIA_MINA_DANO: int = 40
const ESTRATEGIA_FRANCOTIRADOR_CADA: int = 2  ## dispara un turno sí y otro no.
const ESTRATEGIA_INGENIERO_REPARA: int = 20  ## al empezar su fase, a sí mismo y a cada aliado pegado.
const ESTRATEGIA_BARRO_COSTE: int = 2  ## moverse al barro gasta 2 de velocidad.
const ESTRATEGIA_RUINA_DANO: float = 0.5  ## dentro de una ruina recibe la mitad.
const ESTRATEGIA_PAREJA_DANO: float = 0.15  ## escuadrones (como Par/Medias del Mus).
const ESTRATEGIA_TRIO_DANO: float = 0.15
const ESTRATEGIA_TRIO_VIDA: float = 0.15
const ESTRATEGIA_MAESTROS_MULTIPLICA: float = 2.0  ## pareja de Maestros: ventaja doble.
const ESTRATEGIA_INICIATIVA_DUPLES: int = 10  ## Duples: su fase va primero.
const ESTRATEGIA_MOVIMIENTO_EXTRA: int = 2  ## casillas por turno = velocidad + esto.
const ESTRATEGIA_COBERTURA_DANO: float = 0.5  ## tras una cobertura, desde ese lado.
const ESTRATEGIA_MURO_VIDA: int = 40  ## los muros se rompen a tiros.
const ESTRATEGIA_BIDON_DANO: int = 30  ## a todo lo que hay alrededor (también en diagonal).
const ESTRATEGIA_BLOQUE_CHOQUE: int = 25  ## un bloque empujado contra un tanque.
## Mapas de 10 × 10. Aquí solo está la mitad de cada uno (filas 3 y 4): la
## otra mitad es su gemela, (x, y) -> (9-x, 9-y). Obstáculos solo en la tierra
## de nadie (filas 3 a 6). Roca: no se pasa ni se dispara a través. Muro: igual,
## pero se rompe a tiros. Cobertura: no se pasa y quien está pegado recibe
## menos desde ese lado. Bidón: no se pasa y explota al dispararle. Barro:
## cuesta el doble. Ruina: dentro se recibe la mitad.
const ESTRATEGIA_MAPAS: Dictionary = {
	"cruce": {"roca": [Vector2i(2, 4)], "cobertura": [Vector2i(4, 3), Vector2i(5, 3), Vector2i(8, 3)], "ruina": [Vector2i(7, 4)], "bidon": [Vector2i(5, 4)], "rampa": [Vector2i(1, 3)]},
	"barrizal": {"barro": [Vector2i(3, 4), Vector2i(4, 4), Vector2i(5, 4), Vector2i(6, 4)], "cobertura": [Vector2i(1, 3), Vector2i(8, 3)], "muro": [Vector2i(0, 4)], "roca": [Vector2i(9, 4)], "bidon": [Vector2i(2, 3)], "rampa": [Vector2i(5, 3)]},
	"ruinas": {"ruina": [Vector2i(2, 4), Vector2i(6, 3), Vector2i(4, 4)], "muro": [Vector2i(3, 4), Vector2i(7, 4)], "cobertura": [Vector2i(1, 3), Vector2i(5, 3)], "bloque": [Vector2i(8, 4)]},
	"fabrica": {"bidon": [Vector2i(3, 4), Vector2i(7, 3)], "muro": [Vector2i(5, 4), Vector2i(1, 4)], "cobertura": [Vector2i(4, 3), Vector2i(8, 3)], "roca": [Vector2i(0, 3)], "bloque": [Vector2i(2, 3)], "rampa": [Vector2i(9, 3)]},
}
