#pragma header

uniform sampler2D layer0;
uniform sampler2D layer1;
uniform sampler2D layer2;
uniform vec4 layerRect0;
uniform vec4 layerRect1;
uniform vec4 layerRect2;
uniform vec3 layerAlpha;
uniform vec3 layerMode;

vec3 composite(vec3 base, vec4 layer, float amount, float mode) {
    vec3 color = layer.rgb / max(layer.a, 0.00001);
    vec3 result;
    if (mode < 1.5) {
        result = mix(2.0 * base * color,
            1.0 - 2.0 * (1.0 - base) * (1.0 - color), step(vec3(0.5), base));
    } else if (mode < 2.5) {
        result = min(vec3(1.0), base / max(vec3(0.00001), 1.0 - color));
    } else {
        result = base * color;
    }
    return mix(base, result, layer.a * amount);
}

void main() {
    vec2 uv = openfl_TextureCoordv;
    vec4 source = flixel_texture2D(bitmap, uv);
    vec3 color = source.rgb / max(source.a, 0.00001);
    color = composite(color, texture2D(layer0, layerRect0.xy + uv * layerRect0.zw), layerAlpha.x, layerMode.x);
    color = composite(color, texture2D(layer1, layerRect1.xy + uv * layerRect1.zw), layerAlpha.y, layerMode.y);
    color = composite(color, texture2D(layer2, layerRect2.xy + uv * layerRect2.zw), layerAlpha.z, layerMode.z);
    gl_FragColor = vec4(color * source.a, source.a);
}
