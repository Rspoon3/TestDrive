float snowLayer(float2 p, float phase, float cells, float rows, float radius, float depth) {
    float2 grid = p * float2(2.13, 1.0) * cells - float2(0, phase * rows);
    float2 id = floor(grid);
    id.y -= rows * floor(id.y / rows);
    id.x += cells * 43.7;
    float seed = hash(id);
    if (seed > 0.34) return 0;
    float a = tau * phase;
    float size = hash(id + 14.71);
    float2 center = float2(0.3 + 0.40 * hash(id + 1.97), 0.18 + 0.64 * hash(id + 9.13));
    center.x += 0.105 * sin(a + depth) + 0.068 * sin(a * 2.0 + size * tau);
    center.y += 0.048 * sin(a + seed * 17.0);
    float2 d = (fract(grid) - center) / (cells * radius * (0.73 + 0.54 * size));
    d.y *= 0.84;
    float alpha = exp(-dot(d, d) * 1.55);
    return alpha * (0.4 + 0.54 * size) * (0.91 + 0.09 * cos(3.0 * a + seed * 23.0));
}

float smoke(float2 uv, float a) {
    float h = (0.104 - uv.y) * 9.6;
    if (h <= 0.0 || abs(uv.x - 0.603) > 0.09) return 0;
    float wave = 7.2 * h - a;
    float x = uv.x - 0.603 - 0.029 * h * h;
    x += h * (0.008 * sin(wave) + 0.004 * sin(1.6 * wave + 0.6 * a));
    float r = x / (0.007 + 0.017 * h);
    float body = gaussian(r) * (0.7 + 0.21 * cos(wave + r) + 0.09 * sin(3.0 * wave - r));
    return 0.26 * body * smoothstep(0.0, 0.11, h) * (1.0 - smoothstep(0.42, 1.0, h));
}

float3 radiance(texture2d<float> photo, float2 uv, float cycle) {
    float3 c = photo.sample(surface, uv, level(1.75)).rgb;
    float a = tau * cycle;
    float glow = sin(2.0 * a) + 0.55 * sin(3.0 * a + 1.3) + 0.26 * sin(7.0 * a);
    float amber = smoothstep(0.22, 0.57, c.r - c.b) * smoothstep(0.16, 0.52, c.g);
    c += amber * float3(0.038, 0.044, 0.014) * glow;
    c = mix(c, float3(0.65, 0.74, 0.87), smoke(uv, a));
    float snow = 0.66 * snowLayer(uv, cycle, 18, 8, 0.0038, 0.0)
               + 0.86 * snowLayer(uv, cycle, 11, 7, 0.0054, 0.7)
               + 0.92 * snowLayer(uv, cycle, 7, 6, 0.0083, 1.3)
               + 0.57 * snowLayer(uv, cycle, 4, 5, 0.0145, 1.9);
    return mix(c, float3(0.94, 0.975, 1), saturate(snow));
}
