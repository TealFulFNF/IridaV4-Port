#pragma header

uniform float factorControl;
uniform float radiusControl;
uniform float effectMix;

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec4 source = flixel_texture2D(bitmap, uv);
	if (effectMix <= 0.0) {
		gl_FragColor = source;
		return;
	}

	float factor = 8.0 * max(factorControl, 0.0);
	vec2 texelRadius = vec2(24.0 * max(radiusControl, 0.0)) / openfl_TextureSize.xy;
	vec3 accumulatedColor = vec3(0.0);
	float accumulatedWeight = 0.0;

	for (int i = 0; i < 32; i++) {
		float apertureDistance = sqrt(float(i) / 31.0);
		float angle = float(i) * 2.39996323;
		vec2 sampleUv = clamp(uv + vec2(cos(angle), sin(angle)) * apertureDistance * texelRadius, vec2(0.0), vec2(1.0));
		vec3 color = pow(max(flixel_texture2D(bitmap, sampleUv).rgb, vec3(0.0)), vec3(2.2));
		float luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
		float weight = (1.0 - smoothstep(0.86, 1.0, apertureDistance)) * (1.0 + luminance * luminance * factor);
		accumulatedColor += color * weight;
		accumulatedWeight += weight;
	}

	vec3 blurredColor = pow(accumulatedColor / max(accumulatedWeight, 0.0001), vec3(1.0 / 2.2));
	gl_FragColor = vec4(mix(source.rgb, blurredColor, effectMix), source.a);
}
