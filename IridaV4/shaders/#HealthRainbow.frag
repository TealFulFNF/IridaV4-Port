#pragma header

uniform float phase;
uniform float boundary;
uniform float preserveOutline;

vec3 hsv2rgb(vec3 c) {
    vec3 p = abs(fract(c.xxx + vec3(1.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0);
    return c.z * mix(vec3(1.0), clamp(p - 1.0, 0.0, 1.0), c.y);
}

void main() {
    vec4 source = flixel_texture2D(bitmap, openfl_TextureCoordv);
    if (source.a <= 0.001) {
        gl_FragColor = vec4(0.0);
        return;
    }
    vec3 color = hsv2rgb(vec3(fract((openfl_TextureCoordv.x / max(boundary, 0.0001)) * 2.25 - phase), 1.0, 1.0));
    if (preserveOutline > 0.5) {
        vec3 straight = source.rgb / source.a;
        float lum = dot(straight, vec3(0.299, 0.587, 0.114));
        vec3 outRgb = mix(vec3(0.0), color, smoothstep(0.15, 0.55, lum));
        gl_FragColor = vec4(outRgb * source.a, source.a);
    } else {
        gl_FragColor = vec4(color * source.a, source.a);
    }
}
