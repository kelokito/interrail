shader_type spatial;
render_mode specular_disabled;

uniform vec3 base_color : source_color = vec3(0.25, 0.6, 0.8);
// Desplaza el dibujo: los minijuegos lo usan para dar sensación de avance.
uniform vec2 flow = vec2(0.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	// Se redondea a bloques pequeños para que el agua también parezca pixelada.
	vec2 p = floor((world_pos.xz + flow) * 10.0) / 10.0;
	float wave = sin(p.x * 1.7 + TIME * 0.8 + sin(p.y * 2.3) * 1.2)
			+ sin(p.y * 3.1 - TIME * 1.1 + sin(p.x * 1.3) * 1.6);
	vec3 color = mix(base_color * 0.93, base_color, step(0.0, wave));
	ALBEDO = mix(color, vec3(0.92, 0.98, 1.0), step(1.72, wave) * 0.6);
	ROUGHNESS = 1.0;
}
