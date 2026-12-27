// CRT "World Bug" Phosphor Burn-In Glitch shader for Ghostty 1.4+
// Typing-driven: stays completely calm when idle; active/fast typing occasionally
// overloads the CRT beam into a 35%-50% wide razor-thin horizontal scanline tear
// that burns P31 phosphor-green "world code" into the screen and slowly fades out.

const float TRIGGER_WINDOW = 3.5;  // Candidate window length (seconds)
const float ARMED_PROB = 0.50;     // Probability a window is armed when actively typing
const float BURN_PERSIST = 2.0;    // Seconds the green phosphor burn-in lingers after glitch
const float GLYPH_COLUMNS = 175.0; // Razor-fine leaked "world code" density
const float GLITCH_INTENSITY = 0.62; // Peak brightness of burned-in P31 green code

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

float hash21(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Fine 3x5 corrupted memory / Matrix micro-glyph
float microGlyph(vec2 gv, vec2 cellId, float stepT) {
    if (gv.x < 0.24 || gv.x > 0.76 || gv.y < 0.16 || gv.y > 0.84) return 0.0;
    vec2 sub = floor((gv - vec2(0.24, 0.16)) / vec2(0.52, 0.68) * vec2(3.0, 5.0));
    float seed = hash21(cellId + vec2(stepT * 0.41, 0.0));
    float bit = hash21(sub + floor(seed * 113.0) * 1.17);
    return step(0.60, bit);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 baseColor = texture(iChannel0, uv);

    // Fast path: if unfocused or idle for longer than burn-in decay, stay 100% calm
    if (iFocus <= 0 || (iTime - iTimeCursorChange) > (BURN_PERSIST + 0.8)) {
        fragColor = baseColor;
        return;
    }

    // Quantize time into candidate windows; anchored to bucket so continued typing won't cut off burn-in
    float bucket = floor(iTime / TRIGGER_WINDOW);
    if (hash11(bucket * 11.73 + 3.1) > ARMED_PROB) {
        fragColor = baseColor;
        return;
    }

    float triggerTime = bucket * TRIGGER_WINDOW + 0.35 + hash11(bucket * 13.73 + 2.1) * 1.1;
    float burstDur = 0.26 + hash11(bucket * 29.31 + 7.4) * 0.30; // 0.26s ~ 0.56s
    float dt = iTime - triggerTime;

    // Require active typing near/during this armed window (faster/continuous typing = higher hit rate)
    if (dt < 0.0 || dt > (burstDur + BURN_PERSIST) || iTimeCursorChange < (triggerTime - 0.35)) {
        fragColor = baseColor;
        return;
    }

    // Elongated horizontal CRT scanline tear: 35% - 50% of screen width, razor-thin height
    float halfW = 0.175 + hash11(bucket * 41.9 + 3.1) * 0.075;
    vec2 patchCenter = vec2(
        halfW + 0.05 + hash11(bucket * 7.19 + 1.3) * (1.0 - 2.0 * (halfW + 0.05)),
        0.15 + hash11(bucket * 19.37 + 5.7) * 0.70
    );
    vec2 patchHalf = vec2(
        halfW,
        0.007 + hash11(bucket * 53.1 + 8.9) * 0.010 // ~1-2 text lines tall
    );

    // Fine 3px per-scanline jagged horizontal ends (stays tightly within ~35%-50% width)
    float lineBand = floor(fragCoord.y / 3.0);
    float edgeJitter = (hash11(lineBand * 3.17 + bucket * 17.3) - 0.5) * 0.04;
    float inY = smoothstep(patchHalf.y + 0.003, patchHalf.y - 0.002, abs(uv.y - patchCenter.y));
    float inX = smoothstep(patchHalf.x + edgeJitter + 0.015, patchHalf.x + edgeJitter - 0.008, abs(uv.x - patchCenter.x));
    float patchMask = inX * inY;

    // Secondary ultra-thin horizontal CRT sync slip hairline
    float stripY = fract(patchCenter.y + 0.37);
    float inStrip = smoothstep(0.004, 0.001, abs(uv.y - stripY));

    bool isBurst = (dt < burstDur);
    vec4 color = baseColor;

    // 1. Active Glitch Burst: unstable CRT horizontal sync tear + subtle RGB misconvergence
    float flicker = 0.0;
    if (isBurst) {
        float stutter = hash11(floor(iTime * 30.0) + bucket * 5.3);
        flicker = step(0.24, stutter);

        float tearZone = max(patchMask, inStrip * 0.85) * flicker;
        if (tearZone > 0.01) {
            float shift = (hash11(lineBand * 7.1 + floor(iTime * 24.0)) - 0.5) * 0.016 * tearZone;
            float chroma = 0.0030 * tearZone;

            vec2 uvR = clamp(uv + vec2(shift + chroma, 0.0), 0.0, 1.0);
            vec2 uvG = clamp(uv + vec2(shift, 0.0), 0.0, 1.0);
            vec2 uvB = clamp(uv + vec2(shift - chroma, 0.0), 0.0, 1.0);

            color.r = texture(iChannel0, uvR).r;
            color.g = texture(iChannel0, uvG).g;
            color.b = texture(iChannel0, uvB).b;
            color.a = texture(iChannel0, uvG).a;
        }
    }

    // 2. Burned-in P31 Phosphor Green "World Code" + Slow Phosphor Persistence
    if (patchMask > 0.01) {
        float aspect = iResolution.x / iResolution.y;
        vec2 gridDims = vec2(GLYPH_COLUMNS, GLYPH_COLUMNS / aspect * 0.58);
        vec2 p = uv * gridDims;
        vec2 cellId = floor(p);
        vec2 gv = fract(p);

        // During burst, glyphs rapidly corrupt; after burst, they freeze as a burned-in ghost
        float freezeTime = isBurst ? floor(iTime * 18.0) : floor((triggerTime + burstDur) * 18.0);
        float glyph = microGlyph(gv, cellId, freezeTime);

        float envelope = 0.0;
        if (isBurst) {
            envelope = (0.45 + 0.55 * flicker);
        } else {
            float decayT = dt - burstDur;
            envelope = exp(-decayT * 2.2) * (1.0 - decayT / BURN_PERSIST) * 0.55;
        }

        // Modulate by fine CRT scanlines so the burned code sits inside the phosphor grid
        float scan = 0.72 + 0.28 * sin(fragCoord.y * 2.0944);
        float burnHaze = patchMask * envelope * 0.075 * scan;

        // Yield gently to bright foreground code so user text remains readable
        float lum = dot(color.rgb, vec3(0.2126, 0.7152, 0.0722));
        float bgMask = 1.0 - smoothstep(0.28, 0.62, lum);

        vec3 p31Green = vec3(0.22, 0.98, 0.44);
        vec3 hotMint = vec3(0.76, 1.00, 0.84);
        vec3 codeCol = mix(p31Green, hotMint, isBurst ? 0.35 * flicker : 0.0);

        vec3 addBurn = (codeCol * glyph * GLITCH_INTENSITY * envelope * scan + p31Green * burnHaze) * patchMask * bgMask;
        color.rgb = min(color.rgb + addBurn, vec3(1.0));
        float peak = max(addBurn.r, max(addBurn.g, addBurn.b));
        color.a = clamp(color.a + peak * 0.25, 0.0, 1.0);
    }

    fragColor = color;
}
