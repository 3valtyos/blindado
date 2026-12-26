// Suelo de la arena: ajedrezado de 1×1 unidades con los dos tonos de suelo de
// la paleta, luz por escalones y los laterales de la losa más oscuros.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled;

uniform vec3 oscuro : source_color = vec3(0.173, 0.157, 0.2);
uniform vec3 claro : source_color = vec3(0.227, 0.208, 0.259);
uniform vec3 lateral : source_color = vec3(0.082, 0.075, 0.106);

varying vec3 pos_mundo;
varying vec3 normal_mundo;

void vertex() {
	pos_mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_mundo = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 celda = floor(pos_mundo.xz);
	bool par = mod(celda.x + celda.y, 2.0) < 0.5;
	vec3 c = par ? oscuro : claro;
	// los laterales de la losa (normal no vertical) van casi negros
	if (normal_mundo.y < 0.5) {
		c = lateral;
	}
	ALBEDO = c;
}

void light() {
	float luz = clamp(dot(NORMAL, LIGHT), 0.0, 1.0) * ATTENUATION;
	float escalon = luz > 0.3 ? 1.0 : 0.72;
	// Godot multiplica DIFFUSE_LIGHT por el albedo después: aquí solo va la luz.
	DIFFUSE_LIGHT = max(DIFFUSE_LIGHT, vec3(escalon));
}
