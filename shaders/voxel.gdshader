// Material común de todos los modelos voxel (docs/arte.md).
// - Color: cada cara apunta con su UV a una celda de assets/paleta.png.
// - Luz "toon" por escalones: 3 niveles fijos, sin degradados.
// El contorno va en el segundo pase (contorno.gdshader).
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

uniform sampler2D paleta : source_color, filter_nearest;
// Destello al recibir un impacto (0 = nada, 1 = blanco del todo).
uniform float destello : hint_range(0.0, 1.0) = 0.0;
uniform vec3 color_destello : source_color = vec3(0.949, 0.933, 0.886);
// Escalones de luz: cara iluminada, cara a media luz y cara en sombra.
uniform float luz_alta = 1.0;
uniform float luz_media = 0.78;
uniform float luz_baja = 0.58;
// Tramado a cuadros de 1 píxel: el modelo se ve "semitransparente" sin
// mezclas de color (para los muros que tapan un tanque).
uniform bool tramado = false;

void fragment() {
	if (tramado && mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0) < 0.5) {
		discard;
	}
	vec3 c = texture(paleta, UV).rgb;
	ALBEDO = mix(c, color_destello, destello);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float intensidad = ndl * ATTENUATION;
	float escalon = intensidad > 0.6 ? luz_alta : (intensidad > 0.2 ? luz_media : luz_baja);
	// Godot multiplica DIFFUSE_LIGHT por el albedo después: aquí solo va la luz.
	DIFFUSE_LIGHT = max(DIFFUSE_LIGHT, vec3(escalon));
}
