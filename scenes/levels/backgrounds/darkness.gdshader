shader_type canvas_item;
// World 6's darker stretches: the screen dims to a deep night blue, except around lights — a soft glow
// around the cat, lit lanterns, firefly swarms, and a small glow on every hazard / enemy / coin so the
// game stays readable (never total darkness). Lights are in screen pixels: x, y, radius, strength.

uniform vec4 lights[32];
uniform int count = 0;
uniform float dark : hint_range(0.0, 1.0) = 0.0;   // how dark the stretch is right now
uniform vec2 screen = vec2(1920.0, 1080.0);
uniform vec3 night = vec3(0.02, 0.03, 0.1);

void fragment() {
	vec2 p = SCREEN_UV * screen;
	float lit = 0.0;
	for (int i = 0; i < count; i++) {
		vec4 l = lights[i];
		float d = distance(p, l.xy);
		lit = max(lit, l.w * (1.0 - smoothstep(l.z * 0.3, l.z, d)));
	}
	COLOR = vec4(night, dark * (1.0 - lit));
}
