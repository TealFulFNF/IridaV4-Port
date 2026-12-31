#pragma header

uniform float distortion;

float decay(float d, float strength) {
    float decayFactor = mix(1.0, 2.5, clamp(strength, 0.0, 2.0));
    return mix(exp2(-d * d * decayFactor - 0.3), 0.05 / (d * d * d * 0.45 + 0.055), 0.65) * 0.99;
}

float sqd(vec2 a, vec2 b) {
    a -= b;
    a *= vec2(1.25, 1.8) * 0.905;
    float d = max(abs(a.x), abs(a.y));
    return mix(d, length(a * vec2(1.05, 1.0)) * 0.85, 0.3);
}

void main() {
    vec4 texColor = flixel_texture2D(bitmap, openfl_TextureCoordv);
    if (distortion <= 0.001) {
        vec3 crtColor = pow(max(texColor.rgb, vec3(0.0)), vec3(1.18)) * 0.92 * vec3(1.22, 0.98, 0.98);
        gl_FragColor = vec4(crtColor, texColor.a);
        return;
    }

    float currentDistortion = max(distortion, 0.001);
    vec2 screenPixel = openfl_TextureCoordv * openfl_TextureSize;
    vec2 p = screenPixel / (4.0 * currentDistortion) - 0.25;
    p.y += mod(screenPixel.x, 2.0) < 1.0 ? 0.03 : -0.03;
    p.y += mod(screenPixel.x, 4.0) < 2.0 ? 0.02 : -0.02;

    vec2 baseTap = floor(p) + 0.5;
    vec2 pR = p + vec2(0.0, 0.2);
    vec2 pG = p + vec2(0.25, 0.0);
    vec2 pB = p + vec2(-0.25, 0.0);

    vec3 w = vec3(0.0);
    for (int i = -1; i <= 1; i++) {
        for (int j = -1; j <= 1; j++) {
            vec2 tap = baseTap + vec2(float(i), float(j));
            w.r += decay(sqd(tap, pR), currentDistortion);
            w.g += decay(sqd(tap, pG), currentDistortion);
            w.b += decay(sqd(tap, pB), currentDistortion);
        }
    }

    vec3 crtColor = pow(max(texColor.rgb, vec3(0.0)), vec3(1.18)) * 0.78 * w * vec3(1.22, 0.98, 0.98);
    gl_FragColor = vec4(crtColor, texColor.a);
}
