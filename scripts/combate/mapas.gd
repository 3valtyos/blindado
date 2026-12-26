class_name Mapas
extends RefCounted
# Mapas de la arena, dibujados con letras: cada letra es una casilla de
# Constantes.ARENA_CELDA × ARENA_CELDA unidades. El mapa es simétrico (girado
# 180°) para que ninguna tripulación salga con ventaja.
#
#   .  suelo                    ,  suelo con hierba (solo adorno)
#   M  muro a lo largo (x)      W  muro a lo ancho (z)       (no se rompen)
#   s  sacos a lo largo         S  sacos a lo ancho          (se rompen)
#   v  valla a lo largo         V  valla a lo ancho  (paran tanques, no balas)
#   R  roca grande              r  rocas pequeñas
#   c  cajas de madera (se rompen)   b  bidones   e  erizo (para tanques, no balas)
#   B  búnker (siempre en bloques de 2×2 casillas)
#   1 2  salidas de la tripulación azul      3 4  salidas de la roja

const PRINCIPAL: Array[String] = [
	"....,.....R.....e.......",
	"..R.....,.......cc..3...",
	"....MMM...........c...4.",
	"......W..W....,.SS......",
	".rr...W..W.........e....",
	"..............RR....MM..",
	"....,.BB..v.......W.....",
	"......BB..v...ss..W.,..r",
	".W.........,..........R.",
	".W...e..MMM.r...W.......",
	"...ss......,....W..,c...",
	"..b.....R..BB.......s...",
	"...s.......BB..R.....b..",
	"...c,..W....,......ss...",
	".......W...r.MMM..e...W.",
	".R..........,.........W.",
	"r..,.W..ss...v..BB......",
	".....W.......v..BB.,....",
	"..MM....RR..............",
	"....e.........W..W...rr.",
	"......SS.,....W..W......",
	".2...c...........MMM....",
	"...1..cc.......,.....R..",
	".......e.....R.....,....",
]
