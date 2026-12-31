#pragma header

uniform float amount;
uniform float effectMix;
uniform float iTime;

float randomValue(vec2 position) {
	return fract(sin(dot(position, vec2(12.9898, 78.233))) * 43578.5453);
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec2 texelSize = 1.0 / openfl_TextureSize.xy;
	vec2 sampleDistance = texelSize * 8.0 * amount;
	vec4 blurredColor = vec4(0.0);

	for (int sampleIndex = 0; sampleIndex < 8; sampleIndex++) {
		float index = float(sampleIndex);
		vec2 seed = uv * (index + 1.0) + vec2(iTime * 0.071, iTime * 0.113);
		vec2 offset = vec2(
			randomValue(seed) * 2.0 - 1.0,
			randomValue(seed.yx + vec2(index + 8.0)) * 2.0 - 1.0
		) * sampleDistance;
		blurredColor += flixel_texture2D(bitmap, clamp(uv + offset, vec2(0.0), vec2(1.0)));
	}

	vec4 sourceColor = flixel_texture2D(bitmap, uv);
	blurredColor /= 8.0;
	gl_FragColor = mix(sourceColor, blurredColor, effectMix);
}
