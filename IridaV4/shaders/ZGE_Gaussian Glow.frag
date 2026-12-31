#pragma header

uniform float thresholdControl;
uniform float intensityControl;
uniform float blurSizeControl;
uniform float effectMix;

vec3 sampleBrightColor(vec2 uv, float threshold, float intensity) {
	if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) return vec3(0.0);
	return max((flixel_texture2D(bitmap, uv).rgb - threshold) * intensity, vec3(0.0));
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec4 source = flixel_texture2D(bitmap, uv);
	if (effectMix <= 0.0) {
		gl_FragColor = source;
		return;
	}

	float threshold = 0.8 * thresholdControl;
	float intensity = 6.0 * intensityControl;
	float blurSize = 0.06 * blurSizeControl;
	vec3 glow = vec3(0.0);

	for (int ring = 1; ring <= 4; ring++) {
		float distanceFromCenter = blurSize * float(ring + 1) / 4.0;
		for (int division = 0; division < 16; division++) {
			float angle = 0.39269908 * float(division);
			glow += sampleBrightColor(uv + vec2(cos(angle), sin(angle)) * distanceFromCenter, threshold, intensity);
		}
	}

	glow = (glow / 64.0) * intensity;
	gl_FragColor = vec4(mix(source.rgb, source.rgb + glow, effectMix), source.a);
}
