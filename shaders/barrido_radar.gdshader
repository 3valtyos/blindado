shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled;
// Barrido de Radar en el suelo: una línea que gira y deja una estela tramada,
// con el aro exterior y otro a media distancia a trazos.

uniform vec4 color : source_color;
uniform vec4 color_luz : source_color;
uniform float angulo = 0.0;
uniform float fuerza : hint_range(0.0, 1.0) = 1.0;

float bayer(vec2 px) {
	int x = int(mod(px.x, 4.0));
	int y = int(mod(px.y, 4.0));
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[x + y * 4] + 0.5) / 16.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	if (r > 1.0) {
		discard;
	}
	float a = atan(p.y, p.x);
	float detras = mod(angulo - a, 6.28318); // 0 en la línea, crece por detrás
	float b = bayer(FRAGCOORD.xy);
	float estela = 1.0 - detras / 2.4;
	bool aro = r > 0.93;
	bool aro_medio = abs(r - 0.55) < 0.035 && mod(a * 8.0, 2.0) < 1.0;
	if (detras * r < 0.05 && b < fuerza) {
		ALBEDO = color_luz.rgb;
	} else if (estela > 0.0 && b < estela * 0.55 * fuerza) {
		ALBEDO = color.rgb;
	} else if ((aro || aro_medio) && b < 0.85 * fuerza) {
		ALBEDO = aro ? color_luz.rgb : color.rgb;
	} else {
		discard;
	}
}
