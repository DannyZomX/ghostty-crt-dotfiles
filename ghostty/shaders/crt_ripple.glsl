// Retro CRT Scanlines + Subtle Scan-Beam Background Refraction + Cathode-Ray Phosphor Burn
// Designed for Ghostty 1.4+ (preserves text crispness and premultiplied alpha transparency).

// --- CRT Scanline & Scan-Beam Refraction Parameters ---
const float SCANLINE_STRENGTH = 0.085;    // Subtle scanline darkening (0.0 = off)
const float SCANLINE_SPACING = 3.0;       // Pixel spacing between scanlines
const float REFRESH_BAR_STRENGTH = 0.035; // Faint rolling P31 green CRT refresh gleam
const float REFRESH_BAR_SPEED = 0.14;     // Speed of rolling refresh scan beam
const float REFRACT_STRENGTH = 0.0042;    // Subtle glass-lens background refraction along the scan beam
const float PRISM_SPLIT = 0.0009;         // Tiny R/B chromatic prism dispersion on refracted background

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

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 origColor = texture(iChannel0, uv);

    // 1. Rolling CRT Scan Beam + Subtle Glass Refraction on Background
    float barPos = fract(1.0 - iTime * REFRESH_BAR_SPEED);
    // Signed shortest wrap-around vertical distance to the scan beam
    float dy = uv.y - barPos;
    if (dy > 0.5) dy -= 1.0;
    if (dy < -0.5) dy += 1.0;

    float barDist = abs(dy);
    float barEnv = exp(-barDist * 30.0);

    // Protect bright foreground text so code stays razor-sharp while wallpaper gently refracts
    float origLum = dot(origColor.rgb, vec3(0.2126, 0.7152, 0.0722));
    float bgMask = 1.0 - smoothstep(0.24, 0.52, origLum);

    vec4 color = origColor;
    float refractAmt = barEnv * bgMask;
    if (refractAmt > 0.005) {
        // Curved glass-lens vertical refraction + tiny horizontal ripple as the beam sweeps past
        vec2 refractOffset = vec2(
            sin(uv.x * 18.0 + iTime * 2.2) * REFRACT_STRENGTH * 0.35,
            (dy / max(barDist + 0.035, 0.035)) * REFRACT_STRENGTH
        ) * refractAmt;

        vec2 uvG = clamp(uv + refractOffset, 0.0, 1.0);
        vec2 uvR = clamp(uv + refractOffset + vec2(PRISM_SPLIT * refractAmt, 0.0), 0.0, 1.0);
        vec2 uvB = clamp(uv + refractOffset - vec2(PRISM_SPLIT * refractAmt, 0.0), 0.0, 1.0);

        vec4 refracted = vec4(
            texture(iChannel0, uvR).r,
            texture(iChannel0, uvG).g,
            texture(iChannel0, uvB).b,
            texture(iChannel0, uvG).a
        );

        // Only accept refracted sample if it doesn't accidentally pull a bright text glyph into the background
        float refLum = dot(refracted.rgb, vec3(0.2126, 0.7152, 0.0722));
        float safeMix = (1.0 - smoothstep(0.26, 0.50, refLum)) * smoothstep(0.005, 0.12, refractAmt);
        color = mix(origColor, refracted, safeMix);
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
