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

// Мелкая кристаллическая рябь льда без крупного тумана
float iceRipple(vec2 uv) {
    vec2 warp = vec2(noise(uv * 45.0), noise(uv * 45.0 + vec2(5.2, 1.3)));
    return noise(uv * 90.0 + warp * 0.9);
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
    float e = 0.0005;
    float h  = iceRipple(uv);
    float hx = iceRipple(uv + vec2(e, 0.0));
    float hy = iceRipple(uv + vec2(0.0, e));

    // Острые микро-нормали мелкой ряби
    vec3 normal = normalize(vec3((h - hx) * 7.5, (h - hy) * 7.5, 1.0));
    vec3 light1 = normalize(vec3(0.42, -0.74, 0.52));
    vec3 light2 = normalize(vec3(-0.55, 0.48, 0.68));

    float diff = max(dot(normal, light1), 0.0);
    float spec1 = pow(max(dot(reflect(-light1, normal), vec3(0.0, 0.0, 1.0)), 0.0), 26.0);
    float spec2 = pow(max(dot(reflect(-light2, normal), vec3(0.0, 0.0, 1.0)), 0.0), 14.0);
    float fresnel = pow(1.0 - max(normal.z, 0.0), 2.2);

    vec3 refracted = baseColor.rgb;
    if (hasBg > 0.5 && screenSize.x > 1.0 && screenSize.y > 1.0) {
        vec2 screenPx = winRect.xy + px;
        // Чёткое мелкое преломление по граням ряби + лёгкий 8-точечный оптический блюр
        vec2 baseUv = screenPx / screenSize + normal.xy * (0.011 * intensity);
        vec2 blurRadius = vec2(8.0) / screenSize;

        vec3 acc = vec3(0.0);
        for (int i = 0; i < 8; i++) {
            float ang = float(i) * 2.3999632;
            float rad = sqrt((float(i) + 0.5) / 8.0);
            vec2 offset = vec2(cos(ang), sin(ang)) * rad * blurRadius;
            acc += texture(bgTex, clamp(baseUv + offset, vec2(0.002), vec2(0.998))).rgb;
        }
        vec3 bgCol = acc / 8.0;
        // Минимум серого тумана (0.24) — стекло прозрачное, рельефное и преломляющее
        refracted = mix(bgCol, baseColor.rgb, 0.24);
    }

    vec3 iceTint = mix(vec3(0.90, 0.97, 1.0), accentColor.rgb, 0.25);
    vec3 rgb = refracted * (0.93 + diff * 0.11) + iceTint * ((fresnel * 0.07 + spec2 * 0.04 + spec1 * 0.09) * intensity);

    float alpha = clamp((hasBg > 0.5 ? 0.86 : baseColor.a * 0.72) + spec1 * 0.08, 0.0, 0.96);
    fragColor = vec4(clamp(rgb, 0.0, 1.0), alpha) * shapeAlpha * qt_Opacity;
}
