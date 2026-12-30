shader_type canvas_item;
// A water current: its strip flows along it, its edges fade softly into the sea.
uniform sampler2D strip : repeat_enable, filter_linear;
uniform vec2 size = vec2(900.0, 200.0);
uniform vec2 strip_size = vec2(512.0, 160.0);
uniform float speed = 260.0;
uniform vec4 tint : source_color = vec4(0.75, 1.0, 1.0, 0.3);

void fragment() {
	vec2 p = UV * size;
	float way = sign(speed);
	vec2 q = vec2(p.x * way - TIME * abs(speed) * 1.4, p.y);
	float streak = texture(strip, q / strip_size).a;
	float fade = smoothstep(0.0, 130.0, p.x) * smoothstep(0.0, 130.0, size.x - p.x)
			* smoothstep(0.0, 55.0, p.y) * smoothstep(0.0, 55.0, size.y - p.y);
	COLOR = vec4(mix(tint.rgb, vec3(1.0), streak), mix(tint.a, 0.95, streak) * fade);
}
