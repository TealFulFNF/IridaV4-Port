#pragma header
uniform float effectMix;
uniform float additive;
uniform float bias;
uniform float blurScale;
uniform float blurAngle;
uniform float refraction;
uniform float sampleCount;

void main() {
    vec2 uv = openfl_TextureCoordv;
    vec4 source = flixel_texture2D(bitmap, uv);
    if (effectMix <= 0.0) { gl_FragColor = source; return; }
    vec4 color = vec4(0.);
    float angle = blurAngle * 6.2831853;

    vec2 direction = vec2(sin(angle) * openfl_TextureSize.y / openfl_TextureSize.x, -cos(angle));
    float samples = sampleCount > 1.0 ? clamp(sampleCount, 2.0, 129.0) : 129.0;
    float jitter = fract(52.9829189 * fract(dot(uv * openfl_TextureSize, vec2(0.06711056, 0.00583715)))) - 0.5;
    for (int sampleIndex = 0; sampleIndex <= 128; sampleIndex++) {
        if (float(sampleIndex) >= samples) break;
        float position = clamp((float(sampleIndex) + 0.5 + jitter) / samples, 0.0, 1.0);
        float eased = position * position * (3. - 2. * position);
        vec4 tint = vec4((1. - eased) * (1. - eased), (1. - eased) * eased * 3., eased * eased, 1.);
        vec2 offset = direction * blurScale * (position * 2. - bias * 2.);
        color += flixel_texture2D(bitmap, clamp(uv + offset, vec2(0.), vec2(1.))) * mix(vec4(1.), tint, refraction);
    }
    color /= samples / mix(1., 2.65, pow(refraction, 1.8) + sin(refraction * 6.2831853) * 0.05);
    float alpha = 1. - effectMix;
    vec3 result = additive > 0.5
        ? color.rgb * clamp(alpha * 2., 0., 1.) + source.rgb * clamp(2. - alpha * 2., 0., 1.)
        : mix(color.rgb, source.rgb, alpha);
    gl_FragColor = vec4(result, source.a);
}
