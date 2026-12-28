// A light band across a silver or gold card's face (ItemCard._shine): only
// on its light parts, so the border and shadow stay as they are.
shader_type canvas_item;
uniform float pos = -1.0;  // the band's place along the card's diagonal, 0 to 1
uniform vec2 size = vec2(100.0);
uniform float strength = 0.55;
varying vec2 p;

void vertex() {
	p = VERTEX / size;
}

void fragment() {
	vec4 c = COLOR;  // already times the texture
	float d = (p.x + p.y * 0.5) / 1.5;
	float band = 1.0 - smoothstep(0.0, 0.08, abs(d - pos));
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	c.rgb = mix(c.rgb, vec3(1.0), band * strength * step(0.5, lum));
	COLOR = c;
}
