#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 baseColor;
    vec4 accentColor;
    vec4 winRect;
    vec4 screenAndMouse;
    vec4 params;
    vec2 resolution;
    float hasBg;
};

layout(binding = 1) uniform sampler2D bgTex;

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float smoothNoise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
    return mix(
        mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
        mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x),
        f.y
    );
}

float roundedBoxSDF(vec2 p, vec2 b, float r) {
    vec2 q = abs(p) - b + r;
    return min(max(q.x, q.y), 0.0) + length(max(q, 0.0)) - r;
}

void main() {
    vec2 px = qt_TexCoord0 * resolution;
    vec2 halfSize = resolution * 0.5;
    float r = clamp(params.x, 0.0, min(halfSize.x, halfSize.y));
    float dist = roundedBoxSDF(px - halfSize, halfSize, r);
    float shapeAlpha = 1.0 - smoothstep(-1.0, 0.75, dist);
    if (shapeAlpha <= 0.001) discard;

    float isLiquid = params.y;
    float intensity = clamp(params.z, 0.0, 2.5);
    float adaptColor = clamp(params.w, 0.0, 1.0);
    vec2 screenSize = screenAndMouse.xy;
    vec2 mousePos = screenAndMouse.zw;

    float e = 1.2;
    float dx = roundedBoxSDF(px + vec2(e, 0.0) - halfSize, halfSize, r) - roundedBoxSDF(px - vec2(e, 0.0) - halfSize, halfSize, r);
    float dy = roundedBoxSDF(px + vec2(0.0, e) - halfSize, halfSize, r) - roundedBoxSDF(px - vec2(0.0, e) - halfSize, halfSize, r);
    vec2 edgeDir = normalize(vec2(dx, dy) + vec2(1e-5));

    float colorMixFactor = mix(1.0, adaptColor, isLiquid);
    vec3 tintedBase = mix(vec3(0.08, 0.09, 0.11), mix(baseColor.rgb, accentColor.rgb, 0.22), colorMixFactor);

    vec3 col = tintedBase;
    if (hasBg > 0.5 && screenSize.x > 1.0 && screenSize.y > 1.0) {
        vec2 baseUv = (winRect.xy + px) / screenSize;
        vec2 bStep = vec2(5.0) / screenSize;
        if (isLiquid > 0.5) {
            float bevel = smoothstep(-14.0, -0.5, dist);
            float lens = pow(bevel, 2.0) * intensity;
            vec2 toM = px - mousePos;
            float mLens = exp(-dot(toM, toM) / 1800.0);
            vec2 mRef = -normalize(toM + vec2(1e-4)) * mLens * (0.003 * intensity);
            vec2 uv = baseUv - edgeDir * (lens * 0.018) + mRef;
            vec2 disp = -edgeDir * (lens * 0.0032);

            vec3 c1 = texture(bgTex, clamp(uv + disp + bStep, vec2(0.002), vec2(0.998))).rgb;
            vec3 c2 = texture(bgTex, clamp(uv - bStep, vec2(0.002), vec2(0.998))).rgb;
            vec3 c3 = texture(bgTex, clamp(uv - disp + vec2(bStep.x, -bStep.y), vec2(0.002), vec2(0.998))).rgb;
            col = mix((c1 + c2 + c3) / 3.0, tintedBase, mix(0.32, 0.42, adaptColor));
        } else {
            vec2 uvScaled = px / max(resolution.y, 1.0);
            float n1 = smoothNoise(uvScaled * 18.0);
            float n2 = smoothNoise(uvScaled * 18.0 + vec2(3.1, 1.7));
            vec2 ripple = (vec2(n1, n2) - 0.5) * 0.006;
            vec3 s1 = texture(bgTex, clamp(baseUv + ripple + bStep, vec2(0.002), vec2(0.998))).rgb;
            vec3 s2 = texture(bgTex, clamp(baseUv + ripple - bStep, vec2(0.002), vec2(0.998))).rgb;
            col = mix((s1 + s2) * 0.5, tintedBase, 0.48);
        }
    }

    float outerRim = smoothstep(-2.4, -0.2, dist);
    float topArc = pow(max(0.0, dot(-edgeDir, normalize(vec2(-0.15, -0.98)))), 1.5);
    float botArc = pow(max(0.0, dot(-edgeDir, normalize(vec2(0.15, 0.98)))), 1.8);

    vec3 highlightTint = mix(vec3(1.0), min(accentColor.rgb * 1.3, vec3(1.0)), 0.35 * colorMixFactor);
    float spec = topArc * outerRim * (isLiquid > 0.5 ? 0.68 : 0.42)
               + botArc * outerRim * (isLiquid > 0.5 ? 0.36 : 0.10)
               + outerRim * 0.14;

    col += highlightTint * spec;
    float alpha = clamp((hasBg > 0.5 ? mix(0.78, 0.88, colorMixFactor) : 0.80) + outerRim * 0.16, 0.0, 0.98);
    fragColor = vec4(clamp(col, 0.0, 1.0), alpha) * shapeAlpha * qt_Opacity;
}
