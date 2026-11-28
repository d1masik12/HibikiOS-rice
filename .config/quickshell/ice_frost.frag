#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 baseColor;
    vec4 accentColor;
    vec4 accentAlt;
    vec2 resolution;
    vec4 winRect;
    vec2 screenSize;
    float intensity;
    float cornerRadius;
    float hasBg;
};

layout(binding = 1) uniform sampler2D bgTex;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float smoothFbm(vec2 p) {
    float v = 0.0;
    float amp = 0.5;
    mat2 rot = mat2(0.8, 0.6, -0.6, 0.8);
    for (int i = 0; i < 3; i++) {
        v += amp * noise(p);
        p = rot * p * 2.05;
        amp *= 0.5;
    }
    return v;
}

float iceHeight(vec2 uv) {
    vec2 warp = vec2(smoothFbm(uv * 11.0), smoothFbm(uv * 11.0 + vec2(4.2, 1.7)));
    float waves = smoothFbm(uv * 20.0 + 1.3 * warp) * 0.50;
    float micro = noise(uv * 68.0 + warp * 2.4) * 0.50;
    return waves + micro;
}

float roundedBoxSDF(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
    vec2 px = qt_TexCoord0 * resolution;
    vec2 halfSize = resolution * 0.5;
    float r = clamp(cornerRadius, 0.0, min(halfSize.x, halfSize.y));
    float dist = roundedBoxSDF(px - halfSize, halfSize, r);
    float shapeAlpha = 1.0 - smoothstep(-1.0, 0.75, dist);
    if (shapeAlpha <= 0.001) discard;

    vec2 uv = px / max(resolution.y, 1.0);
    float e = 0.00075;
    float h  = iceHeight(uv);
    float hx = iceHeight(uv + vec2(e, 0.0));
    float hy = iceHeight(uv + vec2(0.0, e));

    vec3 normal = normalize(vec3((h - hx) * 14.0, (h - hy) * 14.0, 1.0));
    vec3 light1 = normalize(vec3(0.45, -0.72, 0.55));
    float diff = max(dot(normal, light1), 0.0);
    float spec1 = pow(max(dot(reflect(-light1, normal), vec3(0.0, 0.0, 1.0)), 0.0), 18.0);
    float fresnel = pow(1.0 - max(normal.z, 0.0), 2.3);

    vec3 refracted = baseColor.rgb;
    if (hasBg > 0.5 && screenSize.x > 1.0 && screenSize.y > 1.0) {
        vec2 screenPx = winRect.xy + px;
        vec2 baseUv = screenPx / screenSize + normal.xy * (0.015 * intensity);
        vec2 blurRadius = vec2(32.0) / screenSize;

        vec3 acc = vec3(0.0);
        for (int i = 0; i < 12; i++) {
            float ang = float(i) * 2.3999632;
            float rad = sqrt((float(i) + 0.5) / 12.0);
            vec2 offset = vec2(cos(ang), sin(ang)) * rad * blurRadius;
            acc += texture(bgTex, clamp(baseUv + offset, vec2(0.002), vec2(0.998))).rgb;
        }
        vec3 bgCol = acc / 12.0;
        refracted = mix(bgCol, baseColor.rgb, 0.62);
    }

    vec3 iceTint = mix(vec3(0.87, 0.96, 1.0), accentColor.rgb, 0.28);
    vec3 rgb = refracted * (0.88 + diff * 0.18) + iceTint * ((fresnel * 0.13 + spec1 * 0.20) * intensity);

    float alpha = clamp((hasBg > 0.5 ? 0.94 : baseColor.a * 0.85) + spec1 * 0.05, 0.0, 0.98);
    fragColor = vec4(clamp(rgb, 0.0, 1.0), alpha) * shapeAlpha * qt_Opacity;
}
