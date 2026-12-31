#pragma header

uniform float amount;
uniform float threshold;
uniform float radius;
uniform float gamma;
uniform float opacity;
uniform float radiusMultiplier;
uniform float effectMix;
uniform float zgeMode;
uniform float blend;
uniform float uniformRadius;
uniform float referenceMatch;

vec3 sampleBrightColor(vec2 uv) {
	vec4 sampleColor = flixel_texture2D(bitmap, clamp(uv, 0.0, 1.0));
	vec3 color = sampleColor.rgb;
	if (zgeMode > 0.5) color /= max(sampleColor.a, 0.00001);
	float luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
	return color * sign(max(0.0, luminance - threshold));
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec4 source = flixel_texture2D(bitmap, uv);
	if (effectMix <= 0.0 || (zgeMode < 0.5 && (amount <= 0.0 || opacity <= 0.0))) {
		gl_FragColor = source;
		return;
	}

	if (zgeMode > 0.5 && referenceMatch < 0.5 && blend < 0.5 && opacity <= 0.0) {
		vec3 sourceColor = source.rgb / max(source.a, 0.00001);
		vec3 mapped = pow(max(vec3(1.0) - exp(-sourceColor * amount * 10.0), vec3(0.0)), vec3(1.0 / max(gamma * 2.2, 0.001)));
		gl_FragColor = vec4(mix(source.rgb, mapped * source.a, effectMix), source.a);
		return;
	}
	float sampleRadius = radius * radiusMultiplier;
	if (zgeMode > 0.5) {
		sampleRadius = floor(radius * (uniformRadius > 0.5 ? openfl_TextureSize.y * 0.25 : 200.0)) * radiusMultiplier;
	}
	vec2 texelRadius = vec2(sampleRadius * 0.25) / openfl_TextureSize;
	if (zgeMode > 0.5 && referenceMatch > 0.5) texelRadius *= 1.08;
	vec3 bloomColor = vec3(0.0);
	float weightSum = 0.0;
	if (zgeMode > 0.5 && referenceMatch > 0.5) {
		float jit = fract(52.9829189 * fract(dot(uv * openfl_TextureSize, vec2(0.06711056, 0.00583715)))) * 6.2831853;
		for (int sampleIndex = 0; sampleIndex < 10; sampleIndex++) {
			float sampleFraction = (float(sampleIndex) + 0.5) / 10.0;
			float sampleAngle = float(sampleIndex) * 2.39996323 + jit;
			vec2 sampleOffset = vec2(cos(sampleAngle), sin(sampleAngle)) * sqrt(sampleFraction) * 2.0;
			float weight = exp(-2.0 * sampleFraction);
			bloomColor += (sampleBrightColor(uv + sampleOffset * texelRadius) + sampleBrightColor(uv - sampleOffset * texelRadius)) * weight;
			weightSum += 2.0 * weight;
		}
	} else {
		for (int sampleY = -2; sampleY <= 2; sampleY++) {
			for (int sampleX = -2; sampleX <= 2; sampleX++) {
				if (abs(float(sampleX)) + abs(float(sampleY)) > 2.5) continue;
				vec2 sampleOffset = vec2(float(sampleX), float(sampleY));
				float weight = exp(-0.5 * dot(sampleOffset, sampleOffset));
				bloomColor += sampleBrightColor(uv + sampleOffset * texelRadius) * weight;
				weightSum += weight;
			}
		}
	}
	bloomColor /= weightSum;
	if (zgeMode > 0.5) {
		vec3 sourceColor = source.rgb / max(source.a, 0.00001);
		float exposure = amount * 10.0;
		float gammaCorrection = 1.0 / max(gamma * 2.2, 0.001);
		vec3 mapped;
		if (blend < 0.5) {

			float bloomContribution = referenceMatch > 0.5 ? 0.95 * (1.0 - clamp(opacity, 0.0, 1.0)) : opacity;
			mapped = pow(max(vec3(1.0) - exp(-(sourceColor + bloomColor * bloomContribution) * exposure), vec3(0.0)), vec3(gammaCorrection));
		} else if (blend < 1.5) {
			mapped = pow(max(vec3(1.0) - exp(-(sourceColor + bloomColor * exposure) * opacity), vec3(0.0)), vec3(gammaCorrection)) * 1.5;
		} else {
			mapped = (sourceColor + pow(max(bloomColor, vec3(0.0)), vec3(gammaCorrection)) * exposure) * opacity;
		}
		gl_FragColor = vec4(mix(source.rgb, clamp(mapped, 0.0, 1.0) * source.a, effectMix), source.a);
		return;
	}
	bloomColor = pow(max(bloomColor, vec3(0.0)), vec3(1.0 / max(gamma, 0.001)));
	vec3 result = source.rgb + bloomColor * amount * opacity;
	gl_FragColor = vec4(mix(source.rgb, result, effectMix), source.a);
}
