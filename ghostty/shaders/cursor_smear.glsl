// Smooth Neovide-style cursor smear shader for Ghostty 1.4+
// Automatically adapts to the active theme cursor color and preserves background transparency.

const float DURATION = 0.16;  // Trail duration in seconds
const float OPACITY = 0.85;   // Peak trail opacity
const float MIN_DIST = 0.002; // Ignore tiny cursor jitters

float getSdfRectangle(in vec2 p, in vec2 xy, in vec2 b) {
    vec2 d = abs(p - xy) - b;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Signed distance to a convex quad (v0, v1, v2, v3)
float seg(in vec2 p, in vec2 a, in vec2 b, inout float s, float d) {
    vec2 e = b - a;
    vec2 w = p - a;
    vec2 proj = a + e * clamp(dot(w, e) / max(dot(e, e), 1e-8), 0.0, 1.0);
    float segd = dot(p - proj, p - proj);
    d = min(d, segd);

    float c0 = step(0.0, p.y - a.y);
    float c1 = 1.0 - step(0.0, p.y - b.y);
    float c2 = 1.0 - step(0.0, e.x * w.y - e.y * w.x);
    float allCond = c0 * c1 * c2;
    float noneCond = (1.0 - c0) * (1.0 - c1) * (1.0 - c2);
    float flip = mix(1.0, -1.0, step(0.5, allCond + noneCond));
    s *= flip;
    return d;
}

float getSdfParallelogram(in vec2 p, in vec2 v0, in vec2 v1, in vec2 v2, in vec2 v3) {
    float s = 1.0;
    float d = dot(p - v0, p - v0);

    d = seg(p, v0, v3, s, d);
    d = seg(p, v1, v0, s, d);
    d = seg(p, v2, v1, s, d);
    d = seg(p, v3, v2, s, d);

    return s * sqrt(d);
}

vec2 normCoord(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

float antialias(float distance) {
    return 1.0 - smoothstep(0.0, normCoord(vec2(2.0, 2.0), 0.0).x, distance);
}

float determineStartVertexFactor(vec2 a, vec2 b) {
    float condition1 = step(b.x, a.x) * step(a.y, b.y);
    float condition2 = step(a.x, b.x) * step(b.y, a.y);
    return 1.0 - max(condition1, condition2);
}

vec2 getRectangleCenter(vec4 rectangle) {
    return vec2(rectangle.x + (rectangle.z / 2.0), rectangle.y - (rectangle.w / 2.0));
}

float easeOutExpo(float x) {
    return x >= 1.0 ? 1.0 : 1.0 - pow(2.0, -10.0 * x);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 texColor = texture(iChannel0, uv);

    // Skip animation when unfocused or finished to save GPU & avoid artifacts
    float elapsed = iTime - iTimeCursorChange;
    if (iFocus <= 0 || elapsed < 0.0 || elapsed >= DURATION) {
        fragColor = texColor;
        return;
    }

    vec2 vu = normCoord(fragCoord, 1.0);
    vec4 currentCursor = vec4(normCoord(iCurrentCursor.xy, 1.0), normCoord(iCurrentCursor.zw, 0.0));
    vec4 previousCursor = vec4(normCoord(iPreviousCursor.xy, 1.0), normCoord(iPreviousCursor.zw, 0.0));

    vec2 centerCC = getRectangleCenter(currentCursor);
    vec2 centerCP = getRectangleCenter(previousCursor);
    float travelDist = distance(centerCC, centerCP);

    if (travelDist < MIN_DIST) {
        fragColor = texColor;
        return;
    }

    float progress = clamp(elapsed / DURATION, 0.0, 1.0);
    float eased = easeOutExpo(progress);

    // Smoothly retract the tail toward the current cursor
    vec4 animatedPrev = mix(previousCursor, currentCursor, eased);

    float vertexFactor = determineStartVertexFactor(currentCursor.xy, animatedPrev.xy);
    float invertedVertexFactor = 1.0 - vertexFactor;

    vec2 v0 = vec2(currentCursor.x + currentCursor.z * vertexFactor, currentCursor.y - currentCursor.w);
    vec2 v1 = vec2(currentCursor.x + currentCursor.z * invertedVertexFactor, currentCursor.y);
    vec2 v2 = vec2(animatedPrev.x + animatedPrev.z * invertedVertexFactor, animatedPrev.y);
    vec2 v3 = vec2(animatedPrev.x + animatedPrev.z * vertexFactor, animatedPrev.y - animatedPrev.w);

    float sdfCurrentCursor = getSdfRectangle(vu, centerCC, currentCursor.zw * 0.5);
    float sdfTrail = getSdfParallelogram(vu, v0, v1, v2, v3);

    // Soft trail alpha that fades out smoothly without obscuring the current cursor glyph
    float trailShape = antialias(sdfTrail);
    float outsideCurrentCursor = smoothstep(-0.001, 0.002, sdfCurrentCursor);
    float fade = (1.0 - progress * 0.65) * OPACITY;
    float trailAlpha = trailShape * outsideCurrentCursor * fade;

    // Follow theme cursor color (Catppuccin Mocha Rosewater fallback)
    vec3 trailRgb = iCurrentCursorColor.rgb;
    if (dot(trailRgb, trailRgb) < 0.001) {
        trailRgb = vec3(0.961, 0.878, 0.863);
    }

    // Premultiplied source-over compositing preserves macOS frosted-glass transparency
    vec4 trailPremul = vec4(trailRgb * trailAlpha, trailAlpha);
    fragColor = trailPremul + texColor * (1.0 - trailAlpha);
}
