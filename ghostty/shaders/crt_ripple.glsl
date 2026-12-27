// Retro CRT Scanlines + Scan-Beam Horizontal Line-Shift + Cathode-Ray Phosphor Burn
// Designed for Ghostty 1.4+ (preserves text crispness and premultiplied alpha transparency).

// --- CRT Scanline & Horizontal Deflection Slip Parameters ---
const float SCANLINE_STRENGTH = 0.085;    // Subtle scanline darkening (0.0 = off)
const float SCANLINE_SPACING = 3.0;       // Pixel spacing between scanlines
const float REFRESH_BAR_STRENGTH = 0.035; // Faint rolling P31 green CRT refresh gleam
const float REFRESH_BAR_SPEED = 0.14;     // Speed of rolling refresh scan beam
const float LINE_SHIFT_MAX = 0.0045;      // Max horizontal scanline misalignment along the beam
const float DEFLECT_CHROMA = 0.0010;      // Tiny R/B electron-gun misconvergence on shifted lines

// --- Cathode-Ray Phosphor Burn Parameters ---
const float AFTERGLOW_DURATION = 0.36;    // Phosphor decay time at previous cursor (seconds)
const float STRIKE_DURATION = 0.18;       // Brief electron-beam flash at new cursor (seconds)
const float AFTERGLOW_STRENGTH = 0.38;    // P31 phosphor ghost intensity at previous position
const float STRIKE_STRENGTH = 0.30;       // Localized horizontal scanline bloom on beam strike

vec2 normCoord(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

float sdfBox(vec2 p, vec2 center, vec2 halfSize) {
    vec2 d = abs(p - center) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float hash11(float p) {
    p = fract(p * 0.1031);
    p *= p + 33.33;
    p *= p + p;
    return fract(p);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 origColor = texture(iChannel0, uv);

    // 1. Rolling CRT Scan Beam + Authentic Horizontal Scanline Deflection Shift (background only)
    float barPos = fract(1.0 - iTime * REFRESH_BAR_SPEED);
    float dy = uv.y - barPos;
    if (dy > 0.5) dy -= 1.0;
    if (dy < -0.5) dy += 1.0;

    float barDist = abs(dy);
    float barEnv = exp(-barDist * 36.0);

    // Protect bright foreground text so code never wobbles while background scanlines slip
    float origLum = dot(origColor.rgb, vec3(0.2126, 0.7152, 0.0722));
    float bgMask = 1.0 - smoothstep(0.24, 0.52, origLum);

    vec4 color = origColor;
    float shiftEnv = barEnv * bgMask;
    if (shiftEnv > 0.02) {
        // Quantize vertically to discrete 3px CRT scanline bands so individual lines slip sideways
        float lineId = floor(fragCoord.y / SCANLINE_SPACING);
        float jitterTick = floor(iTime * 18.0);
        // Only a subset of scanlines inside the beam experience horizontal sync slip
        float linePick = hash11(lineId * 1.91 + jitterTick * 0.17);
        float dir = (hash11(lineId * 4.37 + 2.3) - 0.5) * 2.0;
        float lineSlip = step(0.45, linePick) * dir * LINE_SHIFT_MAX * shiftEnv;

        if (abs(lineSlip) > 0.0001) {
            float chroma = DEFLECT_CHROMA * shiftEnv;
            vec2 uvG = clamp(uv + vec2(lineSlip, 0.0), 0.0, 1.0);
            vec2 uvR = clamp(uv + vec2(lineSlip + chroma, 0.0), 0.0, 1.0);
            vec2 uvB = clamp(uv + vec2(lineSlip - chroma, 0.0), 0.0, 1.0);

            vec4 shifted = vec4(
                texture(iChannel0, uvR).r,
                texture(iChannel0, uvG).g,
                texture(iChannel0, uvB).b,
                texture(iChannel0, uvG).a
            );

            // Prevent shifted background lines from pulling bright foreground text into gaps
            float refLum = dot(shifted.rgb, vec3(0.2126, 0.7152, 0.0722));
            float safeMix = (1.0 - smoothstep(0.26, 0.50, refLum)) * smoothstep(0.02, 0.15, shiftEnv);
            color = mix(origColor, shifted, safeMix);
        }
    }

    // 2. Subtle Retro CRT Scanlines + P31 Green Phosphor Refresh Gleam
    float scanWave = 0.5 + 0.5 * sin(fragCoord.y * (6.283185 / SCANLINE_SPACING));
    color.rgb *= (1.0 - SCANLINE_STRENGTH * scanWave);

    float refreshBar = barEnv * REFRESH_BAR_STRENGTH;
    color.rgb = min(color.rgb + vec3(0.28, 1.0, 0.48) * refreshBar * color.a, vec3(1.0));

    // 3. Authentic Cathode-Ray Phosphor Burn (persistence at old pos + tight beam strike at new pos)
    float elapsed = iTime - iTimeCursorChange;
    if (iFocus > 0 && elapsed >= 0.0 && elapsed < AFTERGLOW_DURATION) {
        vec2 vu = normCoord(fragCoord, 1.0);
        vec4 cur = vec4(normCoord(iCurrentCursor.xy, 1.0), normCoord(iCurrentCursor.zw, 0.0));
        vec4 prev = vec4(normCoord(iPreviousCursor.xy, 1.0), normCoord(iPreviousCursor.zw, 0.0));

        vec2 centerCC = vec2(cur.x + cur.z * 0.5, cur.y - cur.w * 0.5);
        vec2 centerCP = vec2(prev.x + prev.z * 0.5, prev.y - prev.w * 0.5);

        if (distance(centerCC, centerCP) > 0.002) {
            vec3 phosphorGreen = vec3(0.24, 0.96, 0.45);
            vec3 strikeMint = vec3(0.72, 1.0, 0.80);

            // (a) Phosphor burn persistence lingering where the cursor just left
            float decay = exp(-elapsed * 7.5) * (1.0 - elapsed / AFTERGLOW_DURATION);
            float dPrev = sdfBox(vu, centerCP, prev.zw * 0.5);
            float prevCore = exp(-max(dPrev, 0.0) * 140.0);
            float prevHalo = exp(-max(dPrev, 0.0) * 42.0) * 0.35;
            float prevBurn = (prevCore + prevHalo) * decay * AFTERGLOW_STRENGTH * (0.75 + 0.25 * (1.0 - scanWave));

            // (b) Brief tight electron-beam strike at new cursor (horizontal scanline bleed)
            float strikeGlow = 0.0;
            if (elapsed < STRIKE_DURATION) {
                float strikeDecay = pow(1.0 - elapsed / STRIKE_DURATION, 2.2);
                vec2 rel = vu - centerCC;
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
