#pragma header

uniform float uRadius;
uniform float uStrength;
uniform vec2 uOffset;
uniform vec3 uColor;

float sampleA(vec2 uv, vec2 maxUV) {
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > maxUV.x || uv.y > maxUV.y)
		return 0.0;
	return flixel_texture2D(bitmap, uv).a;
}

float ring8(vec2 c, vec2 r, vec2 maxUV) {
	vec2 d = r * 0.70710678;
	return sampleA(c + vec2( r.x,  0.0), maxUV)
		+ sampleA(c + vec2(-r.x,  0.0), maxUV)
		+ sampleA(c + vec2( 0.0,  r.y), maxUV)
		+ sampleA(c + vec2( 0.0, -r.y), maxUV)
		+ sampleA(c + vec2( d.x,  d.y), maxUV)
		+ sampleA(c + vec2(-d.x,  d.y), maxUV)
		+ sampleA(c + vec2( d.x, -d.y), maxUV)
		+ sampleA(c + vec2(-d.x, -d.y), maxUV);
}

float ring8Rot(vec2 c, vec2 r, vec2 maxUV) {
	vec2 a = r * vec2(0.92387953, 0.38268343);
	vec2 b = r * vec2(0.38268343, 0.92387953);
	return sampleA(c + vec2( a.x,  a.y), maxUV)
		+ sampleA(c + vec2(-a.x,  a.y), maxUV)
		+ sampleA(c + vec2( a.x, -a.y), maxUV)
		+ sampleA(c + vec2(-a.x, -a.y), maxUV)
		+ sampleA(c + vec2( b.x,  b.y), maxUV)
		+ sampleA(c + vec2(-b.x,  b.y), maxUV)
		+ sampleA(c + vec2( b.x, -b.y), maxUV)
		+ sampleA(c + vec2(-b.x, -b.y), maxUV);
}

void main() {
	vec2 uv = openfl_TextureCoordv;
	vec4 src = flixel_texture2D(bitmap, uv);
	if (src.a >= 0.99 || uStrength <= 0.001) {
		gl_FragColor = src;
		return;
	}

	float camH = _camSize.w > 1.0 ? _camSize.w : openfl_TextureSize.y;
	float sc = camH / 720.0;
	vec2 maxUV = (_camSize.z > 1.0 && _camSize.w > 1.0)
		? (_camSize.zw / openfl_TextureSize)
		: vec2(1.0);

	vec2 suv = uv - (uOffset * sc) / openfl_TextureSize;
	vec2 px = (uRadius * sc) / openfl_TextureSize;

	float acc = sampleA(suv, maxUV);
	acc += ring8(suv, px * 0.22, maxUV) * 0.857;
	acc += ring8Rot(suv, px * 0.46, maxUV) * 0.508;
	acc += ring8(suv, px * 0.73, maxUV) * 0.182;
	acc += ring8Rot(suv, px * 1.00, maxUV) * 0.041;

	float s = clamp((acc / 13.704) * 2.15, 0.0, 1.0);
	float sh = pow(s, 0.82) * uStrength;

	vec3 outRgb = src.rgb + (uColor * sh) * (1.0 - src.a);
	float outA = src.a + sh * (1.0 - src.a);
	gl_FragColor = vec4(outRgb, outA);
}
