// Último paso del pipeline de pixel art (docs/arte.md): fuerza cada píxel de
// la imagen final al color más cercano de assets/paleta.png. Se aplica a toda
// la pantalla desde el autoload Postproceso (scenes/ui/postproceso.tscn).
shader_type canvas_item;

uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
// Sin source_color: la pantalla y la paleta se comparan en el mismo espacio (sRGB).
uniform sampler2D paleta : filter_nearest;
uniform int colores = 32;
// Los colores de aleación solo deben salir donde se pintan a propósito: no
// se usan como destino del redondeo para que una sombra no se vuelva "Radar".
uniform int primer_color_aleacion = 25;
uniform bool activo = true;

void fragment() {
	vec3 c = texture(pantalla, SCREEN_UV).rgb;
	if (activo) {
		vec3 mejor = c;
		float distancia = 1e9;
		for (int i = 0; i < colores; i++) {
			if (i >= primer_color_aleacion) {
				break;
			}
			vec3 p = texelFetch(paleta, ivec2(i, 0), 0).rgb;
			vec3 d = c - p;
			// distancia ponderada: el ojo nota más el verde que el azul
			float dd = dot(d * d, vec3(0.30, 0.59, 0.11));
			if (dd < distancia) {
				distancia = dd;
				mejor = p;
			}
		}
		// Los colores de aleación pasan tal cual si ya son exactos.
		for (int i = primer_color_aleacion; i < colores; i++) {
			vec3 p = texelFetch(paleta, ivec2(i, 0), 0).rgb;
			vec3 d = c - p;
			if (dot(d, d) < 0.0004) {
				mejor = p;
			}
		}
		c = mejor;
	}
	COLOR = vec4(c, 1.0);
}
