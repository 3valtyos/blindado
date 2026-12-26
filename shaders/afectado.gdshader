shader_type canvas_item;
render_mode unshaded;
// Avisos de pantalla cuando una aleación rival te hace efecto (CapaAfectado).
// Todo se calcula en píxeles de la pantalla interna (480×270) y después pasa
// por el filtro de paleta, así que queda pixelado y con los colores del juego.
// Reglas de pixel art que sigue:
// - rampas de 3 tonos (luz, medio, sombra) y contorno oscuro;
// - fundidos con tramado (Bayer 4×4), nunca transparencias suaves;
// - animación a saltos (paso = 12 fotogramas por segundo, lo pone el script);
// - la imagen de debajo se deforma (refracción), no solo se pinta encima.

uniform sampler2D pantalla : hint_screen_texture, filter_nearest;

uniform float paso = 0.0; // tiempo a saltos (12 por segundo)
// Hielo: cuánto ha crecido la escarcha desde los bordes (0 a 1).
uniform float hielo : hint_range(0.0, 1.0) = 0.0;
// Voltio: 1 al recibirlo, baja hasta 0.
uniform float voltio : hint_range(0.0, 1.0) = 0.0;
// Espejo: 1 al romperse el cristal, baja hasta 0 (las esquirlas caen).
uniform float espejo : hint_range(0.0, 1.0) = 0.0;
uniform vec2 espejo_centro = vec2(400.0, 40.0); // en píxeles
// Embestida: 1 al recibirla, baja hasta 0; dir = hacia el borde del golpe.
uniform float embestida : hint_range(0.0, 1.0) = 0.0;
uniform vec2 embestida_dir = vec2(0.0, 1.0);
// Cura: 1 al recibir reparación de un compañero (Soldadura), baja hasta 0.
uniform float cura : hint_range(0.0, 1.0) = 0.0;
// Segundos que lleva soldándote tu compañero (mueve los sopletes).
uniform float cura_tiempo = 0.0;
// Panel de calor (x, y, ancho, alto en píxeles): el Voltio lo rodea.
uniform vec4 rect_calor = vec4(0.0);

uniform vec4 c_contorno : source_color;
uniform vec4 c_blanco : source_color;
uniform vec4 c_hielo : source_color;
uniform vec4 c_azul_luz : source_color;
uniform vec4 c_azul_medio : source_color;
uniform vec4 c_azul_sombra : source_color;
uniform vec4 c_voltio : source_color;
uniform vec4 c_oro : source_color;
uniform vec4 c_oro_sombra : source_color;
uniform vec4 c_espejo : source_color;
uniform vec4 c_acero : source_color;
uniform vec4 c_tierra_luz : source_color;
uniform vec4 c_tierra : source_color;
uniform vec4 c_tierra_sombra : source_color;
uniform vec4 c_oro_luz : source_color;
uniform vec4 c_cura : source_color;
uniform vec4 c_brasa : source_color;
uniform vec4 c_rojo_sombra : source_color;
uniform vec4 c_acero_medio : source_color;
uniform vec4 c_acero_sombra : source_color;

// --- utilidades -------------------------------------------------------------

float hash1(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

vec2 hash2(vec2 p) {
	p = vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)));
	return fract(sin(p) * 43758.5453);
}

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash1(i), hash1(i + vec2(1.0, 0.0)), u.x),
		mix(hash1(i + vec2(0.0, 1.0)), hash1(i + vec2(1.0, 1.0)), u.x), u.y);
}

float fbm(vec2 p) {
	return 0.55 * ruido(p) + 0.3 * ruido(p * 2.1 + 7.3) + 0.15 * ruido(p * 4.3 + 1.7);
}

float bayer(vec2 px) {
	int x = int(mod(px.x, 4.0));
	int y = int(mod(px.y, 4.0));
	int i = x + y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[i] + 0.5) / 16.0;
}

// Voronoi: x = distancia al centro de la celda, y = distancia al borde
// (aprox. F2 - F1), zw = id de la celda.
vec4 voronoi(vec2 p) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float d1 = 8.0;
	float d2 = 8.0;
	vec2 id = n;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 r = g + hash2(n + g) - f;
			float d = dot(r, r);
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = n + g;
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec4(sqrt(d1), sqrt(d2) - sqrt(d1), id);
}

// Distancia (en píxeles) al borde más cercano de la pantalla.
float al_borde(vec2 px, vec2 tam) {
	return min(min(px.x, tam.x - px.x), min(px.y, tam.y - px.y));
}

// Zigzag de rayo: altura del camino en "a", con puntos al azar cada 4 px
// unidos en línea recta (como un rayo dibujado a mano).
float zigzag(float a, float semilla, float amplitud) {
	float k = floor(a / 4.0);
	float t = fract(a / 4.0);
	float h0 = hash1(vec2(k, semilla)) - 0.5;
	float h1 = hash1(vec2(k + 1.0, semilla)) - 0.5;
	// ondulación lenta más la quebrada
	float lento = (ruido(vec2(a * 0.04, semilla)) - 0.5) * 2.0;
	return (mix(h0, h1, t) * 0.8 + lento) * amplitud;
}

// Rayo a lo largo de una línea: 3 = núcleo, 2 = color, 1 = contorno, 0 = nada.
// a = posición a lo largo, b = distancia perpendicular a la línea base.
float rayo(float a, float b, float semilla, float amplitud, float presencia) {
	// el rayo aparece a tramos
	if (ruido(vec2(a * 0.025, semilla * 3.1)) < 1.0 - presencia) {
		return 0.0;
	}
	float d = abs(b - zigzag(a, semilla, amplitud));
	// rama secundaria, más fina y corta
	float rama = abs(b - zigzag(a * 1.7 + 31.0, semilla + 5.0, amplitud * 1.6));
	bool hay_rama = ruido(vec2(a * 0.05, semilla + 9.0)) > 0.62;
	if (d < 0.75) return 3.0;
	if (d < 1.6 || (hay_rama && rama < 0.6)) return 2.0;
	if (d < 2.6 || (hay_rama && rama < 1.6)) return 1.0;
	return 0.0;
}

// --- efectos ------------------------------------------------------------------

// Escarcha: costra de cristales facetados que crece desde los bordes. Cerca
// del borde es hielo opaco; en el frente, cristal por el que se ve la imagen
// deformada; y un filo blanco limpio delante.
vec4 efecto_hielo(vec4 col, vec2 px, vec2 tam, vec2 uv, vec2 pixel) {
	float celda = 10.0;
	vec4 v = voronoi(px / celda);
	vec2 centro = (v.zw + hash2(v.zw)) * celda;
	float dc = al_borde(centro, tam);
	vec2 a_esquina = vec2(min(centro.x, tam.x - centro.x), min(centro.y, tam.y - centro.y));
	float esquina = 1.0 - clamp(length(a_esquina) / 90.0, 0.0, 1.0);
	float alcance = hielo * (8.0 + 16.0 * fbm(centro * 0.04) + 48.0 * esquina * esquina);
	if (dc >= alcance) {
		return col;
	}
	float profundidad = dc / max(alcance, 0.001); // 0 en el borde, 1 en el frente
	vec2 normal = normalize(hash2(v.zw + 3.0) - 0.5);
	float luz = dot(normal, vec2(-0.7071, -0.7071));
	vec4 r;
	if (profundidad < 0.55) {
		// hielo opaco: faceta con 3 tonos según hacia dónde mira
		r = luz > 0.3 ? c_blanco : (luz > -0.25 ? c_hielo : c_azul_luz);
	} else {
		// cristal: la imagen deformada y teñida
		vec2 desvio = floor(normal * 3.0) * pixel;
		vec4 detras = textureLod(pantalla, uv + desvio, 0.0);
		r = vec4(mix(detras.rgb, c_hielo.rgb, 0.45), 1.0);
		// paso tramado entre opaco y cristal
		if (profundidad < 0.62 && bayer(px) < 0.5) {
			r = c_hielo;
		}
	}
	// filos entre facetas: claros arriba, oscuros abajo (relieve)
	if (v.y * celda < 1.0) {
		r = luz > 0.0 ? c_blanco : c_azul_medio;
	}
	// filo del frente
	if (profundidad > 0.86) {
		r = c_blanco;
	}
	// destellos en forma de cruz que titilan
	if (hash1(v.zw) > 0.88 && hash1(v.zw + paso) > 0.55 && profundidad < 0.55) {
		vec2 o = abs(px - floor(centro) - 0.5);
		if ((o.x < 0.6 && o.y < 2.6) || (o.y < 0.6 && o.x < 2.6)) {
			r = c_blanco;
		}
	}
	return r;
}

// Voltio: arcos que recorren los bordes a tramos y rodean el panel de calor.
vec4 efecto_voltio(vec4 col, vec2 px, vec2 tam) {
	float s = paso;
	float amp = 3.0 + 3.0 * voltio;
	float presencia = 0.2 + 0.45 * voltio;
	float nivel = 0.0;
	nivel = max(nivel, rayo(px.x, px.y - 5.0, s, amp, presencia));
	nivel = max(nivel, rayo(px.x, (tam.y - px.y) - 5.0, s + 11.0, amp, presencia));
	nivel = max(nivel, rayo(px.y, px.x - 5.0, s + 23.0, amp, presencia));
	nivel = max(nivel, rayo(px.y, (tam.x - px.x) - 5.0, s + 37.0, amp, presencia));
	if (rect_calor.z > 0.0) {
		vec4 rc = rect_calor + vec4(-3.0, -3.0, 6.0, 6.0);
		bool dentro_x = px.x > rc.x - 2.0 && px.x < rc.x + rc.z + 2.0;
		bool dentro_y = px.y > rc.y - 2.0 && px.y < rc.y + rc.w + 2.0;
		if (dentro_x) {
			nivel = max(nivel, rayo(px.x, px.y - rc.y, s + 51.0, 1.5, 0.9));
			nivel = max(nivel, rayo(px.x, px.y - (rc.y + rc.w), s + 53.0, 1.5, 0.9));
		}
		if (dentro_y) {
			nivel = max(nivel, rayo(px.y, px.x - rc.x, s + 57.0, 1.5, 0.9));
			nivel = max(nivel, rayo(px.y, px.x - (rc.x + rc.z), s + 59.0, 1.5, 0.9));
		}
	}
	if (nivel > 2.5) return c_blanco;
	if (nivel > 1.5) return c_voltio;
	if (nivel > 0.5) return c_contorno;
	// resplandor tramado pegado a los bordes: denso en el borde, ralo dentro
	float d = al_borde(px, tam);
	float brillo = (1.0 - d / 14.0) * voltio * 0.5;
	if (d < 14.0 && bayer(px) < brillo) {
		return d < 5.0 ? c_voltio : c_oro_sombra;
	}
	return col;
}

// Una grieta: 2 = filo blanco, 1 = sombra, 0 = nada. "lado" es la distancia
// con signo a la línea de la grieta.
float grieta(float lado) {
	if (abs(lado) < 0.6) return 2.0;
	if (lado > 0.6 && lado < 1.6) return 1.0;
	return 0.0;
}

// Espejo: cristal roto desde el punto del impacto (del lado del rival).
// Grietas radiales quebradas, anillos entre ellas y esquirlas que deforman
// cada una la imagen a su manera; al apagarse, las esquirlas se sueltan.
vec4 efecto_espejo(vec4 col, vec2 px, vec2 uv, vec2 pixel) {
	vec2 d = px - espejo_centro;
	float r = length(d);
	float ang = atan(d.y, d.x);
	float radio = 125.0;
	// estallido blanco en el punto del impacto los primeros instantes
	if (espejo > 0.82 && r < (espejo - 0.82) * 90.0 && bayer(px) < 0.75) {
		return c_blanco;
	}
	if (r > radio) return col;
	const float N = 11.0;
	float marca = 0.0;
	float largo_aqui = 0.0;
	// sector (esquirla) en el que cae este píxel
	float sector = floor((ang + 3.14159) / 6.28318 * N);
	for (float i = 0.0; i < N; i += 1.0) {
		float base = (i + 0.3 * (hash1(vec2(i, 1.0)) - 0.5)) / N * 6.28318 - 3.14159;
		float largo = radio * (0.4 + 0.6 * hash1(vec2(i, 2.0)));
		if (r > largo) continue;
		// la grieta se quiebra: su ángulo cambia a saltos con la distancia
		float quiebro = zigzag(r * 0.8, i * 7.0, 1.0) / max(r, 8.0) * 3.0;
		float delta = ang - base - quiebro;
		delta = mod(delta + 3.14159, 6.28318) - 3.14159;
		marca = max(marca, grieta(r * sin(delta)));
		if (abs(delta) < 3.14159 / N * 1.2) largo_aqui = max(largo_aqui, largo);
	}
	// anillos: tramos entre grietas, más juntos cerca del impacto
	for (float k = 0.0; k < 3.0; k += 1.0) {
		float rk = 14.0 + k * k * 14.0 + k * 10.0;
		if (hash1(vec2(sector, k + 4.0)) < 0.35 || rk > largo_aqui) continue;
		float ondulacion = zigzag(ang * rk, sector + k * 13.0, 1.6);
		marca = max(marca, grieta(r - rk - ondulacion));
	}
	float anillo = r < 14.0 ? 0.0 : (r < 38.0 ? 1.0 : (r < 80.0 ? 2.0 : 3.0));
	vec2 id = vec2(sector, anillo);
	// esquirlas que se sueltan al final (y se llevan sus grietas)
	if (espejo < 0.55 && hash1(id + 7.0) > espejo / 0.55) {
		return col;
	}
	if (marca > 1.5) return c_blanco;
	if (marca > 0.5) return c_contorno;
	if (r > largo_aqui) return col;
	// esquirla: la imagen desplazada y, en algunas, reflejos diagonales lisos
	// (el recurso clásico del cristal en pixel art)
	vec2 desvio = floor((hash2(id) - 0.5) * 6.0) * pixel;
	vec4 detras = textureLod(pantalla, uv + desvio, 0.0);
	float tono = hash1(id + 4.0);
	if (tono > 0.45 && r < largo_aqui * 0.9) {
		float diagonal = fract((px.x + px.y + tono * 40.0) / 16.0);
		if (diagonal < 0.12) return c_espejo;
		if (diagonal < 0.18 && tono > 0.75) return c_blanco;
	}
	// sin tinte: mezclado, la paleta lo convertiría en manchas de otro color
	return detras;
}

// Embestida: barro que entra por el borde del golpe, salpicaduras y
// grietas limpias por delante. El barro va en bloques de 2 px (más pixel art).
vec4 efecto_embestida(vec4 col, vec2 px, vec2 tam) {
	vec2 centro = tam / 2.0;
	vec2 dir = normalize(embestida_dir);
	vec2 bloque = floor(px / 2.0) * 2.0;
	float alcance_borde = abs(dir.x) * tam.x / 2.0 + abs(dir.y) * tam.y / 2.0;
	float hacia_dentro = alcance_borde - dot(bloque - centro, dir);
	float fuerza = embestida;
	float n = fbm(bloque * 0.05 + vec2(0.0, 3.0));
	float alcance = fuerza * (14.0 + 40.0 * n);
	// un poco de barro en el resto de bordes
	float otros = al_borde(bloque, tam);
	float borde_barro = max(alcance - hacia_dentro, fuerza * 6.0 * n - otros);
	if (borde_barro > 0.0) {
		float tono = fbm(bloque * 0.16);
		vec4 r = tono > 0.6 ? c_tierra_luz : (tono > 0.4 ? c_tierra : c_tierra_sombra);
		if (borde_barro < 2.0) r = c_contorno; // contorno de la mancha
		return r;
	}
	// salpicaduras sueltas delante del barro
	vec4 g = voronoi(px / 9.0);
	vec2 c_gota = (g.zw + hash2(g.zw)) * 9.0;
	float dentro_gota = alcance_borde - dot(c_gota - centro, dir);
	float r_gota = 1.0 + 2.5 * hash1(g.zw + 1.0);
	if (hash1(g.zw) > 0.55 && dentro_gota < alcance + 22.0 * fuerza && g.x * 9.0 < r_gota) {
		return g.x * 9.0 < r_gota - 1.0 ? c_tierra : c_contorno;
	}
	// grietas de trazo continuo por delante
	vec4 v = voronoi(px / 15.0);
	float zona = hacia_dentro - alcance;
	if (zona < 36.0 * fuerza && hash1(v.zw) > 0.3) {
		if (v.y * 15.0 < 0.8) return c_contorno;
		if (v.y * 15.0 < 1.6) return c_tierra_sombra;
	}
	return col;
}

// Cura (Soldadura de un compañero): dos sopletes recorren el borde de tu
// pantalla dejando un cordón de soldadura. El cordón sale al rojo blanco y se
// enfría (amarillo, naranja, rojo) hasta quedar de acero con las ondas
// típicas de la soldadura; los sopletes brillan y sueltan chispas que caen.
// Al acabar la reparación, el cordón se deshace tramado.

const float SOPLETE_VELOCIDAD = 260.0; // px por segundo
const float MARGEN_CORDON = 6.0;

// Posición a lo largo del borde (sentido horario desde arriba a la izquierda).
float a_lo_largo(vec2 px, vec2 tam) {
	vec2 lado = vec2(min(px.x, tam.x - px.x), min(px.y, tam.y - px.y));
	if (lado.y <= lado.x) {
		return px.y < tam.y * 0.5 ? px.x : tam.x + tam.y + (tam.x - px.x);
	}
	return px.x > tam.x * 0.5 ? tam.x + px.y : 2.0 * tam.x + tam.y + (tam.y - px.y);
}

// Punto del cordón en esa posición, y la dirección hacia dentro.
vec2 punto_cordon(float s, vec2 tam, out vec2 hacia_dentro) {
	float m = MARGEN_CORDON;
	vec2 r = tam - 2.0 * m;
	float p = 2.0 * (tam.x + tam.y);
	s = mod(s, p);
	if (s < tam.x) { hacia_dentro = vec2(0.0, 1.0); return vec2(clamp(s, m, tam.x - m), m); }
	s -= tam.x;
	if (s < tam.y) { hacia_dentro = vec2(-1.0, 0.0); return vec2(tam.x - m, clamp(s, m, tam.y - m)); }
	s -= tam.y;
	if (s < tam.x) { hacia_dentro = vec2(0.0, -1.0); return vec2(clamp(tam.x - s, m, tam.x - m), tam.y - m); }
	s -= tam.x;
	hacia_dentro = vec2(1.0, 0.0);
	return vec2(m, clamp(tam.y - s, m, tam.y - m));
}

// Cruz "+" centrada en o (px relativos). grande: brazos de 3 px y 7 de largo;
// si no, de 1 px y 5 de largo. 3 = brillo, 2 = cuerpo, 1 = contorno, 0 = nada.
float cruz_cura(vec2 o, bool grande) {
	vec2 a = abs(o);
	float largo = grande ? 3.0 : 2.0;
	float ancho = grande ? 1.0 : 0.0;
	if ((a.x <= ancho && a.y <= largo) || (a.y <= ancho && a.x <= largo)) {
		return (o.x <= 0.0 && o.y <= 0.0 && a.x + a.y <= ancho + 0.5) ? 3.0 : 2.0;
	}
	if ((a.x <= ancho + 1.0 && a.y <= largo + 1.0) || (a.y <= ancho + 1.0 && a.x <= largo + 1.0)) {
		return 1.0;
	}
	return 0.0;
}

vec4 efecto_cura(vec4 col, vec2 px, vec2 tam) {
	float t = cura_tiempo;
	float p = 2.0 * (tam.x + tam.y);
	float b = bayer(px);
	// al apagarse, todo se deshace tramado
	bool presente = b < cura * 1.6;
	// --- chispas y brillo de los dos sopletes --------------------------------
	for (int k = 0; k < 2; k++) {
		float s_soplete = t * SOPLETE_VELOCIDAD + float(k) * p * 0.5;
		vec2 dentro;
		vec2 soplete = floor(punto_cordon(s_soplete, tam, dentro)) + 0.5;
		float r = length(px - soplete);
		float parpadeo = hash1(vec2(paso, float(k)));
		// cruces "+" que brotan alrededor del soplete: nacen pequeñas, crecen,
		// suben un poco hacia dentro y se apagan
		if (cura > 0.3) {
			for (int i = 0; i < 6; i++) {
				float fi = float(i) + float(k) * 6.0;
				float vida_total = 0.7;
				float edad = mod(t + fi / 6.0 * vida_total, vida_total);
				vec2 h = hash2(vec2(fi, floor(t / vida_total + fi / 6.0)));
				// van con el soplete: siempre a su alrededor, nunca por la pantalla
				vec2 lateral = vec2(-dentro.y, dentro.x);
				vec2 centro = floor(soplete + dentro * (7.0 + 13.0 * h.x + edad * 12.0) + lateral * (h.y - 0.5) * 34.0) + 0.5;
				float fase = edad / vida_total;
				if (fase > 0.88) continue;
				bool grande = fase > 0.12 && fase < 0.7;
				float n = cruz_cura(floor(px) + 0.5 - centro, grande);
				if (n > 0.5) {
					if (fase < 0.06) return c_blanco; // destello al nacer
					return n > 2.5 ? c_blanco : (n > 1.5 ? c_cura : c_contorno);
				}
			}
		}
		if (cura > 0.5) {
			if (r < 2.6) return c_blanco;
			if (r < 4.5 + parpadeo * 1.5) return c_oro_luz;
			if (r < 14.0 && b < (1.0 - r / 14.0) * 0.85) return r < 8.0 ? c_oro : c_brasa;
		}
		// chispas: salen hacia dentro, abiertas, y caen
		for (int i = 0; i < 9; i++) {
			float fi = float(i) + float(k) * 9.0;
			float vida_total = 0.35 + 0.25 * hash1(vec2(fi, 3.0));
			float edad = mod(t + hash1(vec2(fi, 1.0)) * vida_total, vida_total);
			// cada chispa sale de donde estaba el soplete al nacer
			vec2 dentro_n;
			vec2 origen = punto_cordon(s_soplete - edad * SOPLETE_VELOCIDAD, tam, dentro_n);
			vec2 lateral = vec2(-dentro_n.y, dentro_n.x);
			vec2 v = dentro_n * (50.0 + 90.0 * hash1(vec2(fi, 5.0))) + lateral * (hash1(vec2(fi, 7.0)) - 0.5) * 220.0;
			vec2 pos = origen + v * edad + vec2(0.0, 260.0) * edad * edad;
			vec2 antes = origen + v * (edad - 0.025) + vec2(0.0, 260.0) * (edad - 0.025) * (edad - 0.025);
			if (cura > 0.3 && edad < vida_total * 0.95) {
				if (all(lessThan(abs(px - floor(pos)), vec2(1.1)))) {
					return edad < vida_total * 0.3 ? c_blanco : c_oro_luz;
				}
				if (all(lessThan(abs(px - floor(antes) - 0.5), vec2(1.0)))) {
					return edad < vida_total * 0.5 ? c_oro : c_brasa;
				}
			}
		}
	}
	// --- cordón ----------------------------------------------------------------
	float d = al_borde(px, tam);
	float separado = abs(d - MARGEN_CORDON);
	if (separado > 3.5 || !presente) return col;
	float s = a_lo_largo(px, tam);
	// tiempo desde que pasó el soplete más cercano por aquí
	float edad = 1e6;
	for (int k = 0; k < 2; k++) {
		float recorrido = t * SOPLETE_VELOCIDAD + float(k) * p * 0.5;
		float atras = mod(recorrido - s, p);
		if (atras <= t * SOPLETE_VELOCIDAD) edad = min(edad, atras / SOPLETE_VELOCIDAD);
	}
	if (edad > 1e5) return col; // aún no ha pasado ningún soplete
	if (separado > 2.5) return c_contorno;
	// ondas de la soldadura: medias lunas cada 3 px
	float onda = mod(s + separado, 4.0);
	if (edad < 0.05) return c_blanco;
	if (edad < 0.16) return onda < 1.5 ? c_blanco : c_oro_luz;
	if (edad < 0.32) return onda < 1.5 ? c_oro_luz : c_oro;
	if (edad < 0.55) return onda < 1.5 ? c_oro : c_brasa;
	if (edad < 0.8) return b < (edad - 0.55) / 0.25 ? c_rojo_sombra : c_brasa;
	if (edad < 1.0 && b < 1.0 - (edad - 0.8) / 0.2) return c_rojo_sombra;
	// acero frío: luz en la cresta de cada onda, sombra en el borde de abajo
	if (separado > 1.5) return c_acero_sombra;
	return onda < 1.5 ? c_acero : c_acero_medio;
}

void fragment() {
	vec2 pixel = SCREEN_PIXEL_SIZE;
	vec2 tam = 1.0 / pixel;
	vec2 px = floor(SCREEN_UV * tam) + 0.5;
	vec2 uv = SCREEN_UV;
	// golpe de la embestida: la imagen rebota y se amortigua
	if (embestida > 0.0) {
		float rebote = sin(paso * 2.6) * embestida * embestida * 5.0;
		uv -= normalize(embestida_dir) * floor(rebote) * pixel;
	}
	// fallo de señal al electrocutarte: filas desplazadas unos fotogramas
	if (voltio > 0.8) {
		float fila = floor(px.y / 5.0);
		if (hash1(vec2(fila, paso)) > 0.6) {
			uv.x += floor((hash1(vec2(fila, paso + 1.0)) - 0.5) * 10.0) * pixel.x;
		}
	}
	vec4 col = textureLod(pantalla, uv, 0.0);
	if (embestida > 0.0) col = efecto_embestida(col, px, tam);
	if (hielo > 0.0) col = efecto_hielo(col, px, tam, uv, pixel);
	if (espejo > 0.0) col = efecto_espejo(col, px, uv, pixel);
	if (voltio > 0.0) col = efecto_voltio(col, px, tam);
	if (cura > 0.0) col = efecto_cura(col, px, tam);
	COLOR = vec4(col.rgb, 1.0);
}
