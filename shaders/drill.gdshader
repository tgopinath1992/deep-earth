shader_type canvas_item;
// A spiral cone looks the same when scaled about its tip, so a looping zoom
// toward the tip reads as the drill turning.
uniform float turn = 0.0;
const float RATIO = 0.80;
vec2 at(vec2 uv, float k) { return vec2(0.5, 0.985) + (uv - vec2(0.5, 0.985)) * k; }
void fragment() {
	vec4 base = texture(TEXTURE, UV);
	float f = fract(turn);
	float k1 = pow(RATIO, f);
	float k2 = pow(RATIO, f - 1.0);
	vec4 a = texture(TEXTURE, at(UV, k1));
	vec4 b = texture(TEXTURE, at(UV, min(k2, 1.25)));
	vec4 c = mix(a, b, smoothstep(0.0, 1.0, f));
	float keep = smoothstep(0.16, 0.10, UV.y);   // the collar does not turn
	c.rgb = mix(c.rgb, base.rgb, max(keep, 1.0 - c.a));
	COLOR = vec4(c.rgb, base.a);
}
