#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 baseColor;
    vec2 resolution;
    vec4 winRect;
    vec2 screenSize;
    float cornerRadius;
    float hasBg;
};

layout(binding = 1) uniform sampler2D bgTex;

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

    vec3 col = baseColor.rgb;
    if (hasBg > 0.5 && screenSize.x > 1.0 && screenSize.y > 1.0) {
        vec2 screenPx = winRect.xy + px;
        vec2 baseUv = screenPx / screenSize;
        vec2 blurRadius = vec2(28.0) / screenSize;

        vec3 acc = vec3(0.0);
        for (int i = 0; i < 12; i++) {
            float ang = float(i) * 2.3999632;
            float rad = sqrt((float(i) + 0.5) / 12.0);
            vec2 offset = vec2(cos(ang), sin(ang)) * rad * blurRadius;
            acc += texture(bgTex, clamp(baseUv + offset, vec2(0.002), vec2(0.998))).rgb;
        }
        vec3 bgCol = acc / 12.0;
        col = mix(bgCol, baseColor.rgb, 0.68);
    }

    float alpha = hasBg > 0.5 ? 0.94 : baseColor.a;
    fragColor = vec4(clamp(col, 0.0, 1.0), alpha) * shapeAlpha * qt_Opacity;
}
