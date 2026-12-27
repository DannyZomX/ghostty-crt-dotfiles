// Retro CRT Scanlines + Cathode-Ray Phosphor Burn shader for Ghostty 1.4+
// Replaces flashy ripples with subtle, authentic CRT electron-beam strike & phosphor persistence.

// --- CRT Scanline Parameters ---
const float SCANLINE_STRENGTH = 0.085;    // Subtle scanline darkening (0.0 = off)
const float SCANLINE_SPACING = 3.0;       // Pixel spacing between scanlines
const float REFRESH_BAR_STRENGTH = 0.030; // Faint rolling CRT refresh gleam
const float REFRESH_BAR_SPEED = 0.14;     // Speed of rolling refresh gleam

// --- Cathode-Ray Phosphor Burn Parameters ---
const float AFTERGLOW_DURATION = 0.36;    // Phosphor decay time at previous cursor (seconds)
const float STRIKE_DURATION = 0.18;       // Brief electron-beam flash at new cursor (seconds)
const float AFTERGLOW_STRENGTH = 0.38;    // Warm phosphor ghost intensity at previous position
const float STRIKE_STRENGTH = 0.30;       // Localized horizontal scanline bloom on beam strike

vec2 normCoord(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

// Signed distance to axis-aligned rectangle centered at `center` with half-size `halfSize`
float sdfBox(vec2 p, vec2 center, vec2 halfSize) {
    vec2 d = abs(p - center) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 color = texture(iChannel0, uv);

    // 1. Subtle Retro CRT Scanlines
    float scanWave = 0.5 + 0.5 * sin(fragCoord.y * (6.283185 / SCANLINE_SPACING));
    color.rgb *= (1.0 - SCANLINE_STRENGTH * scanWave);

    // Faint slow-gliding P31 green CRT phosphor refresh gleam
    float barPos = fract(1.0 - iTime * REFRESH_BAR_SPEED);
    float barDist = abs(uv.y - barPos);
    barDist = min(barDist, 1.0 - barDist);
    float refreshBar = exp(-barDist * 28.0) * REFRESH_BAR_STRENGTH;
    color.rgb = min(color.rgb + vec3(0.28, 1.0, 0.48) * refreshBar * color.a, vec3(1.0));

    // 2. Authentic Cathode-Ray Phosphor Burn (persistence at old pos + tight beam strike at new pos)
    float elapsed = iTime - iTimeCursorChange;
    if (iFocus > 0 && elapsed >= 0.0 && elapsed < AFTERGLOW_DURATION) {
        vec2 vu = normCoord(fragCoord, 1.0);
        vec4 cur = vec4(normCoord(iCurrentCursor.xy, 1.0), normCoord(iCurrentCursor.zw, 0.0));
        vec4 prev = vec4(normCoord(iPreviousCursor.xy, 1.0), normCoord(iPreviousCursor.zw, 0.0));

        vec2 centerCC = vec2(cur.x + cur.z * 0.5, cur.y - cur.w * 0.5);
        vec2 centerCP = vec2(prev.x + prev.z * 0.5, prev.y - prev.w * 0.5);

        if (distance(centerCC, centerCP) > 0.002) {
            // Authentic vintage P31 CRT phosphor green palette
            vec3 phosphorGreen = vec3(0.24, 0.96, 0.45);
            vec3 strikeMint = vec3(0.72, 1.0, 0.80);

            // (a) Phosphor burn persistence lingering where the cursor just left
            float decay = exp(-elapsed * 7.5) * (1.0 - elapsed / AFTERGLOW_DURATION);
            float dPrev = sdfBox(vu, centerCP, prev.zw * 0.5);
            // Soft phosphor halo hugging the old cursor shape
            float prevCore = exp(-max(dPrev, 0.0) * 140.0);
            float prevHalo = exp(-max(dPrev, 0.0) * 42.0) * 0.35;
            // Slightly modulate by scanlines so the burn sits "inside" the CRT phosphor grid
            float prevBurn = (prevCore + prevHalo) * decay * AFTERGLOW_STRENGTH * (0.75 + 0.25 * (1.0 - scanWave));

            // (b) Brief tight electron-beam strike at new cursor (horizontal scanline bleed)
            float strikeGlow = 0.0;
            if (elapsed < STRIKE_DURATION) {
                float strikeDecay = pow(1.0 - elapsed / STRIKE_DURATION, 2.2);
                vec2 rel = vu - centerCC;
                // Anisotropic glow: slightly wider horizontally along the scanline, tight vertically
                vec2 scaledRel = vec2(rel.x * 0.55, rel.y * 1.45);
                float strikeDist = length(scaledRel);
                strikeGlow = exp(-strikeDist * 65.0) * strikeDecay * STRIKE_STRENGTH;
            }

            vec3 addBurn = phosphorGreen * prevBurn + strikeMint * strikeGlow;
            color.rgb = min(color.rgb + addBurn, vec3(1.0));
            float peak = max(addBurn.r, max(addBurn.g, addBurn.b));
            color.a = clamp(color.a + peak * 0.25, 0.0, 1.0);
        }
    }

    fragColor = color;
}
