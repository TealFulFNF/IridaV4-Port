#pragma header
uniform float iTime;

#define PI 3.1415926536
#define N 4.

vec3 pcg33(vec3 p) {
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.xxy + p.yxx) * p.zyx);
}

mat2 rot(float a) {
    float s = sin(a), c = cos(a);
    return mat2(c, s, -s, c);
}

vec3 star(vec2 uv, vec2 id) {
    vec3 r = pcg33(vec3(id, id.x + id.y));
    float size = r.z;
    uv += r.xy - 0.5;
    float d = length(uv);
    float l = size * 0.0002 / (d * d);
    float s1 = min(1.0, (0.002 / abs(uv.x)) + (0.002 / abs(uv.y)));
    uv *= rot(PI * 0.25);
    float s2 = min(1.0, (0.002 / abs(uv.x)) + (0.002 / abs(uv.y)));
    float s = (s1 * (1.0 - smoothstep(0.0, 0.25, d)) + s2 * (1.0 - smoothstep(0.0, 0.15, d))) * smoothstep(0.95, 1.0, size) * 0.5;
    float b = (l + 0.5 * s) * (1.0 - smoothstep(0.5, 1.0, d));
    float blink = (0.5 + 0.5 * sin(smoothstep(0.0, 1.0, fract(r.z * 100.0)) * iTime * 10.0)) * (smoothstep(0.0, 0.8, fract(r.z * 1000.0)) * 0.5);
    float s05 = smoothstep(0.0, 0.5, size);
    float s15 = 0.5 * (1.0 - smoothstep(0.5, 1.0, size)) + 0.5;
    return b * (1.0 - blink) * vec3(s15, (0.25 + 0.75 * s05) * s15, s05);
}

vec3 layer(vec2 uv, vec2 id) {
    vec3 col = vec3(0.0);
    for (float x = -1.0; x <= 1.0; x++)
        for (float y = -1.0; y <= 1.0; y++)
            col += star(uv - vec2(x, y), id + vec2(x, y));
    return col;
}

float happy_star(vec2 uv, float anim) {
    uv = abs(uv);
    vec2 pos = min(uv.xy / uv.yx, anim);
    float p = 2.0 - pos.x - pos.y;
    return (2.0 + p * (p * p - 1.5)) / (uv.x + uv.y);
}

float ltime;

float noise(vec2 p) {
    return sin(p.x * 10.0) * sin(p.y * (3.0 + sin(ltime / 11.0))) + 0.2;
}

float fbm(vec2 p) {
    p *= 1.1;
    float f = 0.0, amp = 0.5;
    for (int i = 0; i < 3; i++) {
        f += amp * noise(p);
        p = rot(ltime / 50.0 * float(i * i)) * p * 2.0;
        amp /= 2.2;
    }
    return f;
}

float pattern2D(vec2 p) {
    vec2 q = vec2(fbm(p + vec2(1.0)), fbm(rot(0.1 * ltime) * p + vec2(3.0)));
    vec2 r = vec2(fbm(rot(0.2) * q), fbm(q));
    return fbm(p + r);
}

vec3 mod289(vec3 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
vec4 mod289(vec4 x) { return x - floor(x * (1.0 / 289.0)) * 289.0; }
vec4 permute(vec4 x) { return mod289(((x * 34.0) + 1.0) * x); }

float snoise(vec3 v) {
    const vec2 C = vec2(1.0 / 6.0, 1.0 / 3.0);
    const vec4 D = vec4(0.0, 0.5, 1.0, 2.0);
    vec3 i = floor(v + dot(v, C.yyy));
    vec3 x0 = v - i + dot(i, C.xxx);
    vec3 g = step(x0.yzx, x0.xyz);
    vec3 l = 1.0 - g;
    vec3 i1 = min(g.xyz, l.zxy);
    vec3 i2 = max(g.xyz, l.zxy);
    vec3 x1 = x0 - i1 + C.xxx;
    vec3 x2 = x0 - i2 + C.yyy;
    vec3 x3 = x0 - D.yyy;
    i = mod289(i);
    vec4 p = permute(permute(permute(i.z + vec4(0.0, i1.z, i2.z, 1.0)) + i.y + vec4(0.0, i1.y, i2.y, 1.0)) + i.x + vec4(0.0, i1.x, i2.x, 1.0));
    vec3 ns = 0.142857142857 * D.wyz - D.xzx;
    vec4 j = p - 49.0 * floor(p * ns.z * ns.z);
    vec4 x_ = floor(j * ns.z);
    vec4 y_ = floor(j - 7.0 * x_);
    vec4 x = x_ * ns.x + ns.yyyy;
    vec4 y = y_ * ns.x + ns.yyyy;
    vec4 h = 1.0 - abs(x) - abs(y);
    vec4 b0 = vec4(x.xy, y.xy);
    vec4 b1 = vec4(x.zw, y.zw);
    vec4 s0 = floor(b0) * 2.0 + 1.0;
    vec4 s1 = floor(b1) * 2.0 + 1.0;
    vec4 sh = -step(h, vec4(0.0));
    vec4 a0 = b0.xzyw + s0.xzyw * sh.xxyy;
    vec4 a1 = b1.xzyw + s1.xzyw * sh.zzww;
    vec3 p0 = vec3(a0.xy, h.x), p1 = vec3(a0.zw, h.y), p2 = vec3(a1.xy, h.z), p3 = vec3(a1.zw, h.w);
    vec4 norm = 1.79284291400159 - 0.85373472095314 * vec4(dot(p0, p0), dot(p1, p1), dot(p2, p2), dot(p3, p3));
    p0 *= norm.x; p1 *= norm.y; p2 *= norm.z; p3 *= norm.w;
    vec4 m = max(0.6 - vec4(dot(x0, x0), dot(x1, x1), dot(x2, x2), dot(x3, x3)), 0.0);
    m = m * m;
    return 42.0 * dot(m * m, vec4(dot(p0, x0), dot(p1, x1), dot(p2, x2), dot(p3, x3)));
}

float fbm4(vec3 p, float lac, float r) {
    float amp = 1.0, total = 0.0, accum = 0.0;
    vec3 X = p;
    for (int i = 0; i < 3; i++) {
        float n = snoise(X);
        accum += amp * n;
        X *= lac + (n + 0.1) * 0.006;
        total += amp;
        amp *= r;
    }
    return accum / total;
}

float turbulence(float val) {
    float n = 1.0 - abs(val);
    return n * n;
}

void main() {
    vec2 iResolution = openfl_TextureSize;
    vec2 fragCoord = openfl_TextureCoordv * iResolution;
    vec2 uv = (2.0 * fragCoord - iResolution.xy) / iResolution.y;
    float t = iTime * 0.05;
    float t2 = iTime * 0.1 + ((0.25 + 0.05 * sin(iTime * 0.1)) / (length(uv) + 0.57)) * 2.2;
    mat2 ma = rot(t2);

    vec2 p = fragCoord / iResolution;
    ltime = iTime;
    float ctime = iTime + fbm(p / 8.0) * 40.0;
    float ftime = fract(ctime / 6.0);
    ltime = (floor(ctime / 6.0) + (1.0 - cos(ftime * 3.1415) * 0.5)) * 6.0;
    float f = pattern2D(p);

    float v1 = 0.0, v2 = 0.0, v3 = 0.0, s = 0.0;
    float sin1 = 1.8 + sin(length(uv * 13.0) + 0.5 - iTime * 0.2);
    float sin2 = 1.5 + sin(length(uv * 14.5) + 1.2 - iTime * 0.3);
    float zBase = -1.5 - sin(iTime * 0.13) * 0.1;
    for (int i = 0; i < 24; i++) {
        vec3 fp = vec3(s * uv + vec2(0.22, 0.3), s + zBase);
        for (int j = 0; j < 8; j++) fp = abs(fp) / dot(fp, fp) - 0.659;
        float dp = dot(fp, fp);
        v1 += dp * 0.0056 * sin1;
        v2 += dp * 0.0048 * sin2;
        v3 += length(fp.xy * 10.0) * 0.00112;
        s += 0.13;
    }

    float len = length(uv);
    v1 *= 1.0 - smoothstep(0.0, 0.7, len);
    v2 *= 1.0 - smoothstep(0.0, 0.5, len);
    v3 *= 1.0 - smoothstep(0.0, 0.9, len);
    vec3 col2 = vec3(v3 * (1.5 + sin(iTime * 0.2) * 0.4), (v1 + v3) * 0.3, v2)
        + (1.0 - smoothstep(0.0, 0.2, len)) * 0.85 + smoothstep(0.0, 0.6, v3) * 0.3;

    uv *= rot(t);
    vec3 col = vec3(0.0);
    for (float fi = 0.0; fi < 1.0; fi += 1.0 / N) {
        float depth = fract(fi + t);
        vec2 uv2 = uv * ma * mix(10.0, 0.1, depth) + vec2(123.45, 55.22) * fi;
        col += depth * layer(fract(uv2) - 0.5, floor(uv2)) * (1.0 - smoothstep(0.95, 1.0, depth));
    }

    vec2 st = p;
    st.x *= iResolution.x / iResolution.y;
    vec2 uv3 = (st * ma - 0.5) * 3.5;
    vec3 p3 = vec3(uv3, iTime * 0.1);
    vec3 q3 = vec3(fbm4(p3, 2.0, 0.33), fbm4(p3 + 6.0, 2.0, 0.33), 0.0);
    vec3 r3 = vec3(fbm4(p3 + q3 - 2.4, 3.0, 0.5), fbm4(p3 + q3 + 8.2, 3.0, 0.5), 0.0);
    q3.x = turbulence(q3.x);
    q3.y = turbulence(q3.y);

    vec3 color = mix(vec3(0.04, 0.04, 0.22), vec3(0.20, 0.40, 0.50), pow(length(q3), 4.0));
    color = mix(color, vec3(0.94, 0.02, 0.03), pow(length(r3), 1.4));
    color = mix(color, vec3(1.00, 0.80, 1.00), f);
    color = color * color;

    col = pow(max(col + col2, vec3(0.0)), vec3(0.4545));
    uv *= 0.5 * (cos(iTime * 2.0) - 2.5);
    float anim = sin(iTime * 12.0) * 0.1 + 1.0;
    gl_FragColor = vec4(col * (happy_star(uv, anim) * vec3(0.3, 0.2, 3.75) + color), flixel_texture2D(bitmap, openfl_TextureCoordv).a);
}
