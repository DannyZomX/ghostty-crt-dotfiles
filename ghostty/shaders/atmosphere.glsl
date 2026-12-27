// Subtle Bloom + Cinematic Vignette shader for Ghostty 1.4+
// Tuned for Catppuccin Mocha & frosted-glass transparency (preserves premultiplied alpha).

const float BLOOM_STRENGTH = 0.18;    // Subtle neon glow intensity (0.0 = off)
const float BLOOM_RADIUS = 1.8;       // Glow radius in pixels
const float VIGNETTE_STRENGTH = 0.22; // Soft edge darkening (0.0 = off)

vec3 extractGlow(vec4 sampleCol) {
    float lum = dot(sampleCol.rgb, vec3(0.2126, 0.7152, 0.0722));
    float maxC = max(sampleCol.r, max(sampleCol.g, sampleCol.b));
    float minC = min(sampleCol.r, min(sampleCol.g, sampleCol.b));
    float chroma = maxC - minC;
    // Ignore dark background (#1e1e2e), gently illuminate bright & pastel glyphs
    float mask = smoothstep(0.42, 0.85, lum + chroma * 0.45);
    return sampleCol.rgb * mask;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 color = texture(iChannel0, uv);

    // 1. Subtle 8-tap radial bloom around bright/colored text
    vec2 texel = BLOOM_RADIUS / iResolution.xy;
    vec3 glow = vec3(0.0);

    // Cardinal taps (weight 0.15 each)
    glow += extractGlow(texture(iChannel0, uv + vec2( texel.x,  0.0    ))) * 0.15;
    glow += extractGlow(texture(iChannel0, uv + vec2(-texel.x,  0.0    ))) * 0.15;
    glow += extractGlow(texture(iChannel0, uv + vec2( 0.0,      texel.y))) * 0.15;
    glow += extractGlow(texture(iChannel0, uv + vec2( 0.0,     -texel.y))) * 0.15;

    // Diagonal taps (weight 0.10 each)
    vec2 diag = texel * 0.7071;
    glow += extractGlow(texture(iChannel0, uv + vec2( diag.x,  diag.y))) * 0.10;
    glow += extractGlow(texture(iChannel0, uv + vec2(-diag.x,  diag.y))) * 0.10;
    glow += extractGlow(texture(iChannel0, uv + vec2( diag.x, -diag.y))) * 0.10;
    glow += extractGlow(texture(iChannel0, uv + vec2(-diag.x, -diag.y))) * 0.10;

    vec3 bloomAdd = glow * BLOOM_STRENGTH;
    color.rgb = min(color.rgb + bloomAdd, vec3(1.0));
    float glowPeak = max(bloomAdd.r, max(bloomAdd.g, bloomAdd.b));
    color.a = clamp(color.a + glowPeak * 0.30, 0.0, 1.0);

    // 2. Soft cinematic vignette framing the window edges
    vec2 centered = uv - 0.5;
    float dist = length(centered * vec2(1.0, 1.05));
    float vig = smoothstep(0.45, 0.95, dist) * VIGNETTE_STRENGTH;
    color.rgb *= (1.0 - vig);
    color.a = clamp(color.a + vig * 0.06, 0.0, 1.0);

    fragColor = color;
}
