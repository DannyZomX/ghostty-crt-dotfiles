// Subtle Glowing Matrix Digital Rain overlay for Ghostty 1.4+
// Renders faint Catppuccin-tinted procedural glyph streams behind foreground text.

const float RAIN_INTENSITY = 0.24; // Overall rain brightness (0.12 = very faint, 0.40 = stronger)
const float RAIN_DENSITY = 0.30;   // Fraction of columns actively raining
const float RAIN_SPEED = 4.2;      // Falling speed in cells per second
const float CELL_COLUMNS = 150.0;  // Fine, delicate horizontal glyph density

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

// Fine 3x5 micro-glyph pattern inside a cell [0,1]^2
float cyberGlyph(vec2 gv, vec2 cellId, float t) {
    // Generous horizontal padding so each rain strand stays razor-thin
    if (gv.x < 0.24 || gv.x > 0.76 || gv.y < 0.16 || gv.y > 0.84) return 0.0;

    vec2 sub = floor((gv - vec2(0.24, 0.16)) / vec2(0.52, 0.68) * vec2(3.0, 5.0));
    // Slowly mutate a subset of glyphs over time
    float flipStep = floor(t * (1.2 + hash21(cellId) * 2.5));
    float seed = hash21(cellId + vec2(flipStep * 0.37, 0.0));
    float bit = hash21(sub + floor(seed * 97.0) * 1.13);

    // Higher threshold keeps micro-strokes crisp and airy instead of blocky
    return step(0.62, bit);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 texColor = texture(iChannel0, uv);

    // Build aspect-correct character grid (tall narrow cells like real terminal glyphs)
    float aspect = iResolution.x / iResolution.y;
    vec2 gridDims = vec2(CELL_COLUMNS, CELL_COLUMNS / aspect * 0.58);
    vec2 p = uv * gridDims;

    float colIdx = floor(p.x);
    float colRnd = hash11(colIdx * 1.73 + 5.1);

    // Keep most columns quiet so wallpaper & code stay clean
    if (colRnd > RAIN_DENSITY) {
        fragColor = texColor;
        return;
    }

    float speed = RAIN_SPEED * (0.65 + 0.85 * hash11(colIdx * 3.17 + 11.4));
    float phase = hash11(colIdx * 7.91 + 2.3) * 60.0;
    float streamLen = 12.0 + floor(hash11(colIdx * 5.41 + 19.7) * 16.0);
    float cycleLen = streamLen + 24.0 + floor(hash11(colIdx * 2.13 + 8.8) * 28.0);

    // Coordinate falling downward (note: fragCoord.y=0 is bottom, so invert Y)
    float rowFromTop = gridDims.y - p.y;
    float headPos = mod(iTime * speed + phase, cycleLen);
    float distBehindHead = mod(headPos - floor(rowFromTop), cycleLen);

    if (distBehindHead > streamLen) {
        fragColor = texColor;
        return;
    }

    vec2 cellId = vec2(colIdx, floor(rowFromTop));
    vec2 gv = fract(vec2(p.x, rowFromTop));
    float glyph = cyberGlyph(gv, cellId, iTime);

    if (glyph <= 0.0) {
        fragColor = texColor;
        return;
    }

    // Smooth exponential tail fade + crisp leading head glint
    float tail = pow(1.0 - distBehindHead / streamLen, 1.85);
    float isHead = step(distBehindHead, 0.99);

    // Classic vintage P31 CRT phosphor green rain with hot mint-white leading drop
    float colTintPick = hash11(colIdx * 4.23 + 3.7);
    vec3 tailCol = mix(
        vec3(0.16, 0.92, 0.40), // Deep P31 Phosphor Green
        vec3(0.32, 1.00, 0.54), // Bright CRT Emerald
        step(0.5, colTintPick)
    );
    vec3 headCol = vec3(0.82, 1.00, 0.88); // Hot phosphor pale-mint white
    vec3 rainCol = mix(tailCol * tail, headCol * 1.15, isHead);

    // Yield gracefully to bright foreground text so code stays 100% readable
    float lum = dot(texColor.rgb, vec3(0.2126, 0.7152, 0.0722));
    float bgMask = 1.0 - smoothstep(0.22, 0.48, lum);

    vec3 addRain = rainCol * glyph * RAIN_INTENSITY * bgMask;
    vec3 finalRgb = min(texColor.rgb + addRain, vec3(1.0));
    float peak = max(addRain.r, max(addRain.g, addRain.b));
    float finalAlpha = clamp(texColor.a + peak * 0.25, 0.0, 1.0);

    fragColor = vec4(finalRgb, finalAlpha);
}
