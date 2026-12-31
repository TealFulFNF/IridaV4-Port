#pragma header

uniform float brightness;
uniform float contrast;
uniform float gamma;
uniform float hue;
uniform float saturation;
uniform float colorValue;
uniform float effectMix;

vec3 transformColor(vec3 color, float hueShift, float saturationScale, float valueScale) {
	float angle = radians(hueShift);
	float cosine = valueScale * saturationScale * cos(angle);
	float sine = valueScale * saturationScale * sin(angle);
	vec3 result;
	result.r = (0.299 * valueScale + 0.701 * cosine + 0.168 * sine) * color.r
		+ (0.587 * valueScale - 0.587 * cosine + 0.330 * sine) * color.g
		+ (0.114 * valueScale - 0.114 * cosine - 0.497 * sine) * color.b;
	result.g = (0.299 * valueScale - 0.299 * cosine - 0.328 * sine) * color.r
		+ (0.587 * valueScale + 0.413 * cosine + 0.035 * sine) * color.g
		+ (0.114 * valueScale - 0.114 * cosine + 0.292 * sine) * color.b;
	result.b = (0.299 * valueScale - 0.300 * cosine + 1.250 * sine) * color.r
		+ (0.587 * valueScale - 0.588 * cosine - 1.050 * sine) * color.g
		+ (0.114 * valueScale + 0.886 * cosine - 0.203 * sine) * color.b;
	return clamp(result, 0.0, 1.0);
}

void main() {
	vec4 source = flixel_texture2D(bitmap, openfl_TextureCoordv);
	if (source.a <= 0.0 || effectMix <= 0.0) {
		gl_FragColor = source;
		return;
	}

	vec3 color = source.rgb / source.a;
	float contrastFactor = (1.015873015873 * (contrast + 1.0)) / max(0.015873015873, 1.015873015873 - contrast);
	color = clamp(contrastFactor * (color - 0.5) + 0.5, 0.0, 1.0);
	color = transformColor(color, hue, saturation, colorValue);
	color = pow(color, vec3(1.0 / max(gamma, 0.001)));
	color = clamp(color + brightness, 0.0, 1.0);

	gl_FragColor = vec4(mix(source.rgb / source.a, color, effectMix) * source.a, source.a);
}