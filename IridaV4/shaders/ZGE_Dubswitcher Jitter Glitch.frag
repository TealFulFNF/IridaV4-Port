#pragma header

uniform float iTime;
uniform float effectMix;
uniform float iterate;
uniform float strength;
uniform float sliceAngle;
uniform float sliceScale;
uniform float frameBlend;
uniform float sliceLength;

vec2 rotatePoint(vec2 point, float turns) {
	float angle = turns * 6.28318530718;
	float sine = sin(angle);
	float cosine = cos(angle);
	return mat2(cosine, -sine, sine, cosine) * point;
}

float randomValue(vec2 point) {
	return fract(sin(dot(point, vec2(14.478473612, 53.252567))) * 37482.1);
}

void calculateOffsets(vec2 slicePoint, float timeStep, float chaos, float scale, out vec2 redOffset, out vec2 greenOffset, out vec2 blueOffset) {
	vec2 timeOffset = vec2(
		sin(fract(timeStep * 233.137) * 225.532),
		sin(fract(timeStep * 135.757) * 854.234)
	);
	vec2 cell = slicePoint + timeOffset;
	float count = 0.0;

	redOffset = vec2(0.0);
	greenOffset = vec2(0.0);
	blueOffset = vec2(0.0);

	for (float iterationIndex = 0.0; iterationIndex < 10.0; iterationIndex += 1.0) {
		float iteration = iterationIndex * chaos;
		if (iteration >= 1.0)
			break;

		vec2 seed = floor(cell * scale + iteration) / scale;
		redOffset += vec2(randomValue(seed), randomValue(seed + 1.11));
		greenOffset += vec2(randomValue(seed + 2.22), randomValue(seed + 3.33));
		blueOffset += vec2(randomValue(seed + 4.44), randomValue(seed + 5.55));
		count += 1.0;
	}

	redOffset = (redOffset - count * 0.5) * chaos;
	greenOffset = (greenOffset - count * 0.5) * chaos;
	blueOffset = (blueOffset - count * 0.5) * chaos;
}

void main() {
	vec2 uv = openfl_TextureCoordv.xy;
	vec4 source = flixel_texture2D(bitmap, uv);

	if (effectMix <= 0.0 || strength <= 0.0) {
		gl_FragColor = source;
		return;
	}

	vec2 size = openfl_TextureSize;
	vec2 coordinate = uv * size;
	vec2 squarePoint = vec2(coordinate.x / size.y - size.x / size.y * 0.5, coordinate.y / size.y - 0.5);
	squarePoint = rotatePoint(squarePoint, sliceAngle) * vec2(1.0, max(0.0001, sliceLength));

	float loopTime = fract(iTime / 1000.0) * 10000.0;
	float chaos = clamp(1.0 - iterate * 0.9, 0.1, 1.0);
	float scale = (1.0 - sliceScale) * 30.0 + 0.1;
	vec2 redOffset;
	vec2 greenOffset;
	vec2 blueOffset;
	calculateOffsets(squarePoint, floor(loopTime), chaos, scale, redOffset, greenOffset, blueOffset);

	if (frameBlend > 0.0) {
		vec2 nextRed;
		vec2 nextGreen;
		vec2 nextBlue;
		calculateOffsets(squarePoint, ceil(loopTime), chaos, scale, nextRed, nextGreen, nextBlue);
		float blendAmount = fract(loopTime) * frameBlend;
		redOffset = mix(redOffset, nextRed, blendAmount);
		greenOffset = mix(greenOffset, nextGreen, blendAmount);
		blueOffset = mix(blueOffset, nextBlue, blendAmount);
	}

	vec4 result;
	redOffset *= effectMix;
	greenOffset *= effectMix;
	blueOffset *= effectMix;
	result.r = flixel_texture2D(bitmap, clamp(uv + redOffset * strength * 0.5, 0.0, 1.0)).r;
	result.g = flixel_texture2D(bitmap, clamp(uv + greenOffset * strength * 0.5, 0.0, 1.0)).g;
	result.b = flixel_texture2D(bitmap, clamp(uv + blueOffset * strength * 0.5, 0.0, 1.0)).b;
	vec2 alphaOffset = (redOffset + greenOffset + blueOffset) / 3.0;
	result.a = flixel_texture2D(bitmap, clamp(uv + alphaOffset * strength * 0.5, 0.0, 1.0)).a;

	gl_FragColor = result;
}


