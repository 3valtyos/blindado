shader_type canvas_item;
// Fondo de "plano de mando": cuadrícula de puntos que se desplaza despacio,
// líneas mayores cada 4 celdas y un viñeteado tramado. Pixel a pixel.

uniform vec4 fondo : source_color;
uniform vec4 linea : source_color;
uniform vec4 punto : source_color;
uniform float celda = 12.0;
uniform vec2 velocidad = vec2(6.0, 3.0); // px por segundo

float bayer(vec2 px) {
	int x = int(mod(px.x, 4.0));
	int y = int(mod(px.y, 4.0));
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[x + y * 4] + 0.5) / 16.0;
}

void fragment() {
	vec2 tam = 1.0 / SCREEN_PIXEL_SIZE;
	vec2 px = floor(SCREEN_UV * tam);
	vec2 q = floor(px + TIME * velocidad);
	vec2 m = mod(q, celda);
	vec2 mm = mod(q, celda * 4.0);
	vec4 c = fondo;
	if (m.x < 1.0 && m.y < 1.0) c = punto;
	if ((mm.x < 1.0 || mm.y < 1.0) && mod(q.x + q.y, 2.0) < 1.0) c = linea;
	// viñeteado: tramado hacia el negro en los bordes
	vec2 centrado = (px / tam - 0.5) * 2.0;
	float v = dot(centrado, centrado) * 0.45;
	if (bayer(px) < v - 0.1) c = vec4(0.0821, 0.0742, 0.1059, 1.0);
	COLOR = c;
}
