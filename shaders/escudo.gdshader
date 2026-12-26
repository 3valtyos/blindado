// Burbuja del Escudo (acople): solo se ve el borde, por escalones, sin degradados.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;

uniform vec3 color : source_color = vec3(0.498, 0.714, 0.957);
// Sube a 1 un instante cuando el escudo absorbe un impacto.
uniform float golpe : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float borde = 1.0 - abs(dot(NORMAL, VIEW));
	float a = step(0.82, borde) * 0.9 + step(0.6, borde) * 0.15;
	a += golpe * 0.35;
	ALBEDO = mix(color, vec3(0.949, 0.933, 0.886), golpe);
	ALPHA = clamp(a, 0.0, 1.0);
}
