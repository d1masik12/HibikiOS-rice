#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    vec4 baseColor;
    vec4 accentColor;
    vec4 winRect;
    vec4 screenAndMouse; // xy = screenSize, zw = mousePos
    vec4 params;         // x = cornerRadius, y = time, z = intensity, w = adaptColor
    vec2 resolution;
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
    float r = clamp(params.x, 0.0, min(halfSize.x, halfSize.y));
    float dist = roundedBoxSDF(px - halfSize, halfSize, r);
    float shapeAlpha = 1.0 - smoothstep(-1.0, 0.75, dist);
    if (shapeAlpha <= 0.001) discard;

    float time = params.y;
    float intensity = clamp(params.z, 0.0, 2.5);
    float adaptColor = clamp(params.w, 0.0, 1.0);
    vec2 screenSize = screenAndMouse.xy;
    vec2 mousePos = screenAndMouse.zw;

    float e = 1.5;
    float dx = roundedBoxSDF(px + vec2(e, 0.0) - halfSize, halfSize, r) - roundedBoxSDF(px - vec2(e, 0.0) - halfSize, halfSize, r);
    float dy = roundedBoxSDF(px + vec2(0.0, e) - halfSize, halfSize, r) - roundedBoxSDF(px - vec2(0.0, e) - halfSize, halfSize, r);
    vec2 edgeDir = normalize(vec2(dx, dy) + vec2(1e-5));

    float bevel = smoothstep(-28.0, -0.5, dist);
    float lensCurve = pow(bevel, 2.2) * intensity;

    vec2 uvNorm = px / max(resolution.y, 1.0);
    vec2 flow = vec2(sin(uvNorm.y * 5.0 + time), cos(uvNorm.x * 5.0 + time * 0.9)) * (0.0006 * intensity);

    vec2 toMouse = px - mousePos;
    float mDist = length(toMouse);
    float mLens = exp(-(mDist * mDist) / 5500.0);
    vec2 mRefract = -normalize(toMouse + vec2(1e-4)) * mLens * (0.004 * intensity);

    vec2 refractVec = -edgeDir * (lensCurve * 0.024) + flow + mRefract;

    vec3 neutralBase = vec3(0.07, 0.07, 0.08);
    vec3 activeBase = mix(neutralBase, baseColor.rgb, adaptColor);
    float baseMix = mix(0.42, 0.45, adaptColor);

    vec3 col = activeBase;
    if (hasBg > 0.5 && screenSize.x > 1.0 && screenSize.y > 1.0) {
        vec2 baseUv = (winRect.xy + px) / screenSize + refractVec;
        vec2 disp = -edgeDir * (lensCurve * 0.0038);
        vec2 blurR = vec2(10.0) / screenSize;

        vec3 acc = vec3(0.0);
        for (int i = 0; i < 8; i++) {
            float ang = float(i) * 2.3999632;
            float rad = sqrt((float(i) + 0.5) / 8.0);
            vec2 off = vec2(cos(ang), sin(ang)) * rad * blurR;
            float cr = texture(bgTex, clamp(baseUv + off + disp, vec2(0.002), vec2(0.998))).r;
            float cg = texture(bgTex, clamp(baseUv + off, vec2(0.002), vec2(0.998))).g;
            float cb = texture(bgTex, clamp(baseUv + off - disp, vec2(0.002), vec2(0.998))).b;
            acc += vec3(cr, cg, cb);
        }
        col = mix(acc / 8.0, activeBase, baseMix);
    }

    float outerRim = smoothstep(-3.0, -0.3, dist);
    float innerBand = smoothstep(-14.0, -3.2, dist) * (1.0 - smoothstep(-3.2, -1.0, dist));
    float topArc = pow(max(0.0, dot(-edgeDir, normalize(vec2(-0.20, -0.98)))), 1.5);
    float botArc = pow(max(0.0, dot(-edgeDir, normalize(vec2(0.18, 0.98)))), 1.7);

    float specTop = topArc * (outerRim * 0.65 + innerBand * 0.22);
    float specBot = botArc * (outerRim * 0.34 + innerBand * 0.18);
    float edgeFresnel = outerRim * 0.18;
    float cursorGlow = mLens * (0.12 * intensity);

    vec3 tint = mix(vec3(1.0, 1.0, 1.0), accentColor.rgb, 0.25 * adaptColor);
    col += tint * (specTop + specBot + edgeFresnel + cursorGlow);

    float alpha = clamp((hasBg > 0.5 ? mix(0.80, 0.86, adaptColor) : 0.70) + outerRim * 0.16, 0.0, 0.98);
    fragColor = vec4(clamp(col, 0.0, 1.0), alpha) * shapeAlpha * qt_Opacity;
}
