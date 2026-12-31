// https://www.shadertoy.com/view/Xltfzj
// OG by Boboxslayer

#pragma header

uniform float iTime;
uniform float directions;
uniform float quality;
uniform float size;
uniform vec4 uFrameBounds;

void main()
{
	float Pi = 6.28318530718;
	vec2 Radius = size / openfl_TextureSize.xy;
	vec2 uv = openfl_TextureCoordv.xy;
	bool hasBounds = uFrameBounds.z > uFrameBounds.x && uFrameBounds.w > uFrameBounds.y;

	vec4 Color = flixel_texture2D(bitmap, uv);
	for (float d = 0.0; d < Pi; d += Pi / directions)
	{
		for (float i = 1.0 / quality; i < 1.001; i += 1.0 / quality)
		{
			vec2 suv = uv + vec2(cos(d), sin(d)) * Radius * i;
			if (!hasBounds || (suv.x >= uFrameBounds.x && suv.x <= uFrameBounds.z && suv.y >= uFrameBounds.y && suv.y <= uFrameBounds.w))
				Color += flixel_texture2D(bitmap, suv);
		}
	}

	Color /= quality * directions + 1.0;
	gl_FragColor = Color;
}
