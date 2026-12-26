// Contorno de 2 px (docs/arte.md): casco invertido. Se dibujan solo las
// caras traseras de una copia del modelo hinchada hacia fuera.
// Los modelos voxel tienen caras planas: hinchar cada cara por su normal deja
// huecos en las aristas y el contorno casi no se ve. Por eso cada vértice trae
// en su color (tools/voxel) hacia dónde empujarlo: la suma de las normales de
// las caras que lo tocan, guardada como n*0.5+0.5.
// El grosor va en píxeles de la imagen interna (480×270), así que se ve igual
// de grueso con cualquier cámara: la de la guerra, la del reparto o la del menú.
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;

uniform vec3 color : source_color = vec3(0.082, 0.075, 0.106);
uniform float grosor_pixeles = 2.0;
// Mismo tramado que voxel.gdshader: sin contorno en los píxeles vacíos.
uniform bool tramado = false;

void vertex() {
	// Se hincha en la pantalla, después de proyectar: el empuje del vértice se
	// pasa a dirección en pantalla y se desplaza grosor_pixeles píxeles.
	vec3 empuje = COLOR.rgb * 2.0 - 1.0;
	vec4 vista = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec4 recorte = PROJECTION_MATRIX * vista;
	vec3 empuje_vista = (MODELVIEW_MATRIX * vec4(empuje, 0.0)).xyz;
	vec2 empuje_pantalla = (PROJECTION_MATRIX * vec4(empuje_vista, 0.0)).xy;
	if (length(empuje_pantalla) > 0.00001) {
		recorte.xy += normalize(empuje_pantalla) * grosor_pixeles * 2.0 / VIEWPORT_SIZE * recorte.w;
	}
	POSITION = recorte;
}

void fragment() {
	if (tramado && mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) < 0.5) {
		discard;
	}
	ALBEDO = color;
}
