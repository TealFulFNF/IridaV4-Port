#pragma header
// SugarMoon / Temaran: shadertoy.com/view/XtXGW7
uniform float iTime;
uniform float positionX;
uniform float positionY;
uniform float amount;
uniform float intensity;

void main() {
	vec2 uv = openfl_TextureCoordv;
	vec2 zgeUv = vec2(uv.x, 1.0 - uv.y);
	vec2 direction = vec2(positionX, positionY) - zgeUv;
	float distance = length(direction);
	float slope = cos(distance * 8.0 * intensity - iTime * 4.0);
	vec2 offset = direction / max(distance, 0.00001) * slope * 0.02 * amount;
	offset.y = -offset.y;
	gl_FragColor = flixel_texture2D(bitmap, clamp(uv + offset, vec2(0.0), vec2(1.0)));
}
