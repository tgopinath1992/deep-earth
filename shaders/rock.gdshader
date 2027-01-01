shader_type canvas_item;
// The whole underground view: two rock layers, the dug shaft and the rig's light.
uniform sampler2D tex_a : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D tex_b : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 size = vec2(720.0, 700.0);
uniform float scroll = 0.0;      // world pixels above the top of the view
uniform float boundary = 1e9;    // world y where tex_b begins
uniform float face = 460.0;      // screen y of the rock face
uniform float shaft = 150.0;     // half width of the shaft
uniform vec3 tint : source_color = vec3(1.0);
uniform float heat = 0.0;
uniform float motion = 1.0;

vec2 mirror(vec2 p) { return abs(fract(p * 0.5) * 2.0 - 1.0); }
float wave(float y) { return sin(y * 0.031) * 9.0 + sin(y * 0.083 + 1.7) * 5.0 + sin(y * 0.21) * 2.0; }

void fragment() {
	vec2 p = UV * size;
	float cx = size.x * 0.5;
	float wy = p.y + scroll;
	if (wy < 0.0) { discard; }
	vec2 q = vec2(p.x, wy);
	q.x += sin(wy * 0.03 + TIME * 2.2) * heat * 3.0 * motion;
	// Two differently scaled copies, blended by a slow mask, hide the repeat.
	vec2 uv = mirror(q / vec2(640.0, 480.0));
	vec2 uv2 = mirror((q * mat2(vec2(0.94, 0.12), vec2(-0.12, 0.94)) + vec2(333.0, 171.0)) / vec2(560.0, 420.0));
	float m = smoothstep(-0.25, 0.25, sin(q.x * 0.0071 + sin(q.y * 0.0043) * 2.0) + sin(q.y * 0.0062 + 1.0) * 0.6);
	float edge = boundary + sin(p.x * 0.02) * 12.0 + sin(p.x * 0.057) * 6.0;
	vec3 rock = mix(mix(texture(tex_a, uv).rgb, texture(tex_a, uv2).rgb, m), mix(texture(tex_b, uv).rgb, texture(tex_b, uv2).rgb, m), smoothstep(-5.0, 5.0, wy - edge));
	rock *= 1.0 - 0.45 * exp(-abs(wy - edge) * 0.09);

	float dx = abs(p.x - cx);
	float side = shaft + wave(wy);
	float bowl = face + 26.0 * (1.0 - clamp(dx / shaft, 0.0, 1.0)) - 20.0 + sin(p.x * 0.09) * 3.0;
	float inside = smoothstep(3.0, -3.0, dx - side) * smoothstep(3.0, -3.0, p.y - bowl);
	float depth_in = clamp((side - dx) / 70.0, 0.0, 1.0);
	vec3 tunnel = rock * mix(0.10, 0.30, depth_in);
	float rim = exp(-abs(dx - side) * 0.12) * step(p.y, bowl) + exp(-abs(p.y - bowl) * 0.14) * step(dx, side);

	float glow = exp(-length((p - vec2(cx, face - 20.0)) / vec2(330.0, 250.0)) * 1.6);
	vec3 lamp = mix(vec3(1.0, 0.86, 0.6), tint, 0.35);
	vec3 col = rock * (0.50 + glow * 1.15 * lamp);
	col = mix(col, tunnel + lamp * glow * 0.20, inside);
	col += lamp * rim * (0.10 + glow * 0.45) * 0.6;
	float v = length((UV - vec2(0.5, 0.55)) * vec2(1.0, 0.9));
	col *= 1.0 - smoothstep(0.45, 0.95, v) * 0.5;
	COLOR = vec4(col, 1.0);
}
