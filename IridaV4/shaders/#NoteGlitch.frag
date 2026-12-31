#pragma header

uniform float time;
uniform float amount;

float randomValue(vec2 seed) {
	return fract(sin(dot(seed, vec2(12.9898, 78.233))) * 43758.5453);
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	if (amount <= 0.0) {
		gl_FragColor = flixel_texture2D(bitmap, uv);
		return;
	}
	float frame = floor(time * 18.0);
	vec2 shake = vec2(
		(randomValue(vec2(frame, 17.0)) - 0.5) * amount * 0.32,
		(randomValue(vec2(frame, 43.0)) - 0.5) * amount * 0.2
	);
	vec2 shakenUv = clamp(uv + shake, 0.0, 1.0);
	float row = floor(shakenUv.y * 34.0);
	float slice = step(0.72, randomValue(vec2(row, frame)));
	float direction = randomValue(vec2(row + 11.0, frame + 3.0)) * 2.0 - 1.0;
	float offset = direction * amount * slice;
	float split = amount * (0.12 + slice * 0.28);

	vec2 shiftedUv = clamp(shakenUv + vec2(offset, 0.0), 0.0, 1.0);
	float red = flixel_texture2D(bitmap, clamp(shiftedUv + vec2(split, 0.0), 0.0, 1.0)).r;
	vec4 center = flixel_texture2D(bitmap, shiftedUv);
	float blue = flixel_texture2D(bitmap, clamp(shiftedUv - vec2(split, 0.0), 0.0, 1.0)).b;
	float pulse = 1.0 + slice * randomValue(vec2(frame, row + 29.0)) * 0.22;

	gl_FragColor = vec4(vec3(red, center.g, blue) * pulse, center.a);
}
