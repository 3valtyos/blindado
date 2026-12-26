shader_type spatial;
render_mode unshaded, shadows_disabled, cull_back;
// Silueta medio transparente al estilo pixel art: en vez de mezclar colores,
// quita píxeles con un tramado Bayer 4×4 (fuerza 1 = entera, 0 = nada).
// La usan los fantasmas de Turbina y el polvo de Plomo.

uniform vec4 color : source_color;
uniform vec4 color_borde : source_color;
uniform float fuerza : hint_range(0.0, 1.0) = 1.0;

float bayer(vec2 px) {
	int x = int(mod(px.x, 4.0));
	int y = int(mod(px.y, 4.0));
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[x + y * 4] + 0.5) / 16.0;
}

void fragment() {
	if (bayer(FRAGCOORD.xy) >= fuerza) {
		discard;
	}
	// las caras de lado (contorno de la silueta) más claras
	float lado = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = lado > 0.55 ? color_borde.rgb : color.rgb;
}
