#pragma header

uniform vec2 resolution;
uniform float iTime;
uniform float amount;

float randomValue(vec2 position) {
	return fract(sin(dot(position, vec2(127.1, 311.7))) * 43758.5453123);
}

float noiseValue(vec2 position) {
	vec2 baseCell = floor(position);
	vec2 cellOffset = fract(position);
	vec2 smoothedOffset = cellOffset * cellOffset * (3.0 - 2.0 * cellOffset);

	float bottomLeft = randomValue(baseCell);
	float bottomRight = randomValue(baseCell + vec2(1.0, 0.0));
	float topLeft = randomValue(baseCell + vec2(0.0, 1.0));
	float topRight = randomValue(baseCell + vec2(1.0, 1.0));

	float bottomBlend = mix(bottomLeft, bottomRight, smoothedOffset.x);
	float topBlend = mix(topLeft, topRight, smoothedOffset.x);
	return mix(bottomBlend, topBlend, smoothedOffset.y);
}

float cloudNoise(vec2 position) {
	float value = 0.0;
	float amplitude = 0.54;
	float frequency = 1.0;

	for (int index = 0; index < 3; index++) {
		value += noiseValue(position * frequency) * amplitude;
		frequency *= 2.05;
		amplitude *= 0.52;
	}

	return value;
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec4 color = flixel_texture2D(bitmap, uv);

	vec2 safeResolution = max(resolution, vec2(1.0));
	vec2 aspectUv = vec2((uv.x - 0.5) * (safeResolution.x / safeResolution.y), uv.y - 0.5);
	vec2 edgeDistance = min(uv, 1.0 - uv);

	float edgeMask = 1.0 - smoothstep(0.04, 0.32, min(edgeDistance.x, edgeDistance.y));
	float cornerMask = smoothstep(0.25, 0.84, length(aspectUv));
	float cloudMask = max(edgeMask, cornerMask * 0.78);
	if (cloudMask <= 0.001) { gl_FragColor = color; return; }

	vec2 cloudUv = vec2(uv.x * 2.3 + iTime * 0.035, uv.y * 1.55 - iTime * 0.025);
	float cloudShape = smoothstep(0.16, 0.82, cloudNoise(cloudUv));
	float cloudAmount = clamp(cloudShape * cloudMask * amount * 1.15, 0.0, 1.0);

	vec3 dreamTint = vec3(1.0, 0.96, 0.9);
	vec3 softenedColor = mix(color.rgb, color.rgb + dreamTint * 0.78, cloudAmount * 0.68);
	vec3 hazedColor = mix(softenedColor, dreamTint, cloudAmount * 0.32);

	gl_FragColor = vec4(hazedColor, color.a);
}
