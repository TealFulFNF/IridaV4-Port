#pragma header

uniform float rangeControl;
uniform float thresholdControl;
uniform float brightnessControl;
uniform float effectAlpha;

vec3 sampleEffect(vec2 uv) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return vec3(0.0);
	return flixel_texture2D(bitmap, uv).rgb;
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec4 source = flixel_texture2D(bitmap, uv);
	if (effectAlpha >= 0.999) {
		gl_FragColor = source;
		return;
	}

	float streakRange = 0.2 * rangeControl;
	float threshold3 = 3.6 * thresholdControl;
	float weightScale = ((streakRange * 2.0) / 32.0) * (10.0 * brightnessControl);
	vec3 glow = vec3(0.0);

	for (float sampleIndex = -16.0; sampleIndex <= 16.0; sampleIndex += 1.0) {
		float frac = sampleIndex / 16.0;
		float offset = frac * streakRange;
		float falloff = (1.0 - abs(frac)) * weightScale;

		vec3 diagonalA = sampleEffect(uv + vec2(offset));
		if (diagonalA.r + diagonalA.g + diagonalA.b > threshold3) glow += diagonalA * falloff;

		vec3 diagonalB = sampleEffect(uv + vec2(offset, -offset));
		if (diagonalB.r + diagonalB.g + diagonalB.b > threshold3) glow += diagonalB * falloff;
	}

	gl_FragColor = vec4(mix(source.rgb + glow, source.rgb, effectAlpha), source.a);
}
