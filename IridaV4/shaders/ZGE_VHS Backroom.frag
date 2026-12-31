#pragma header
// SugarMoon / IliasHDZ: shadertoy.com/view/X3s3DH.

uniform float iTime;
uniform float noiseAmount;
uniform float streakAmount;
uniform float luminance;

vec3 toYBR(vec3 rgb) {
	float y = dot(rgb, vec3(0.2627, 0.6780, 0.0593));
	return vec3(y, (rgb.b - y) / 1.8814, (rgb.r - y) / 1.4746);
}

vec3 toRGB(vec3 ybr) {
	return vec3(ybr.x + 1.4746 * ybr.z,
		ybr.x - (0.2627 * 1.4746 / 0.6780) * ybr.z - (0.0593 * 1.8814 / 0.6780) * ybr.y,
		ybr.x + 1.8814 * ybr.y);
}

float randomValue(vec2 position) {
	return fract(sin(mod(dot(position, vec2(12.9898, 78.233)), 3.14)) * 43758.5453);
}

float noiseSample(vec2 position, float speed) {
	return mix(1.0 - 0.06 * noiseAmount, 1.0 + 0.06 * noiseAmount,
		randomValue(position / 150.0 * vec2(iTime * speed, 1.0)));
}

float pixelNoise(vec2 position, float speed) {
	vec2 cell = position / 3.0;
	vec2 low = floor(cell);
	vec2 high = ceil(cell);
	vec2 fraction = fract(cell);
	return mix(mix(noiseSample(low, speed), noiseSample(vec2(high.x, low.y), speed), fraction.x),
		mix(noiseSample(vec2(low.x, high.y), speed), noiseSample(high, speed), fraction.x), fraction.y);
}

void main() {
	vec2 uv = openfl_TextureCoordv;
	vec4 source = flixel_texture2D(bitmap, uv);
	vec2 chroma = vec2(0.0);
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			vec2 offset = vec2(float(x), float(y)) / 3.0 * 0.004;
			chroma.x += toYBR(flixel_texture2D(bitmap, clamp(uv + offset + vec2(0.005, 0.0), vec2(0.0), vec2(1.0))).rgb).y;
			chroma.y += toYBR(flixel_texture2D(bitmap, clamp(uv + offset - vec2(0.005, 0.0), vec2(0.0), vec2(1.0))).rgb).z;
		}
	}
	chroma /= 49.0;
	vec2 position = vec2(uv.x, 1.0 - uv.y) * openfl_TextureSize;
	float brightness = 0.01 + 1.2 * luminance;
	vec3 ybr = vec3(toYBR(source.rgb).x * brightness * pixelNoise(position, 1.0),
		chroma.x * pixelNoise(position, 2.0), chroma.y * pixelNoise(position, 3.0));
	gl_FragColor = vec4(toRGB(ybr / brightness), source.a);
}
