// Soft Shimmering Floating Particles overlay for Ghostty 1.4+
// Designed to float gently over wallpapers while automatically yielding to foreground text.

const float PARTICLE_INTENSITY = 0.55; // Overall brightness of particles (0.2 = subtle, 0.8 = vivid)
const float DRIFT_SPEED = 0.045;       // Gentle upward floating speed

float hash21(vec2 p) {
    p = fract(p * vec2(234.34, 435.345));
    p += dot(p, p + 34.23);
    return fract(p.x * p.y);
}

vec2 hash22(vec2 p) {
    float n = hash21(p);
    return vec2(n, hash21(p + n * 17.31));
}

// Catppuccin Mocha warm/pastel shimmer palette (Rosewater, Yellow, Peach, Lavender)
vec3 particlePalette(float id) {
    if (id < 0.30) return vec3(0.976, 0.886, 0.686); // Yellow #f9e2af
    if (id < 0.60) return vec3(0.980, 0.702, 0.529); // Peach  #fab387
    if (id < 0.85) return vec3(0.961, 0.878, 0.863); // Rosewater #f5e0dc
    return vec3(0.706, 0.745, 0.996);                // Lavender #b4befe
}

// Render one parallax layer of drifting glowing motes (single-cell O(1) lookup, very GPU-light)
vec3 particleLayer(vec2 uv, float scale, float speedMul, float sizeMul, float seedOffset, float t) {
    vec2 p = uv * scale;
    // Gentle upward float + slight breeze
    p.y -= t * DRIFT_SPEED * speedMul * scale;
    p.x -= t * DRIFT_SPEED * 0.22 * speedMul * scale;

    vec2 id = floor(p);
    vec2 gv = fract(p);

    vec2 rnd = hash22(id + seedOffset);
    float presence = hash21(id + seedOffset + 9.17);
    // Keep density tasteful (~42% of cells have a mote)
    if (presence < 0.58) return vec3(0.0);

    // Keep particle safely inside [0.22, 0.78] so glow never clips cell borders
    float phase = rnd.x * 6.28318;
    vec2 center = vec2(
        0.5 + 0.24 * sin(t * (0.45 + rnd.y * 0.45) + phase),
        0.5 + 0.20 * cos(t * (0.35 + rnd.x * 0.35) + phase * 1.3)
    );

    float d = length(gv - center);

    // Twinkle breathing curve
    float twinkle = 0.35 + 0.65 * (0.5 + 0.5 * sin(t * (1.2 + rnd.y * 1.8) + phase * 2.1));

    // Soft bright core + delicate halo
    float r = (0.045 + 0.045 * rnd.x) * sizeMul;
    float core = smoothstep(r, 0.0, d);
    float halo = exp(-d * (14.0 / sizeMul)) * 0.45;
    float glow = (core * 0.9 + halo) * twinkle;

    // Fade softly near cell edge to guarantee zero seams
    float edgeFade = smoothstep(0.48, 0.28, d);
    vec3 col = particlePalette(fract(rnd.x * 3.7 + rnd.y));
    return col * glow * edgeFade;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 texColor = texture(iChannel0, uv);

    // Aspect-corrected coordinates so particles stay perfectly circular
    vec2 aspectUv = (fragCoord.xy - 0.5 * iResolution.xy) / iResolution.y;

    float t = iTime;
    vec3 particles = vec3(0.0);
    // Layer 1: distant fine stardust
    particles += particleLayer(aspectUv, 14.0, 0.55, 0.75, 11.3, t) * 0.55;
    // Layer 2: mid-ground warm drifting motes
    particles += particleLayer(aspectUv, 8.5,  0.90, 1.00, 37.9, t) * 0.85;
    // Layer 3: near-ground soft bokeh glints
    particles += particleLayer(aspectUv, 5.2,  1.30, 1.25, 73.1, t) * 0.70;

    // Attenuate over bright foreground text so code stays razor-sharp
    float lum = dot(texColor.rgb, vec3(0.2126, 0.7152, 0.0722));
    float bgMask = 1.0 - smoothstep(0.24, 0.52, lum);

    vec3 addGlow = particles * PARTICLE_INTENSITY * bgMask;
    vec3 finalRgb = min(texColor.rgb + addGlow, vec3(1.0));
    float glowPeak = max(addGlow.r, max(addGlow.g, addGlow.b));
    float finalAlpha = clamp(texColor.a + glowPeak * 0.25, 0.0, 1.0);

    fragColor = vec4(finalRgb, finalAlpha);
}
