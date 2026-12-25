float3 radiance(texture2d<float> photo, float2 uv, float cycle) {
    uv.x += 0.19;
    return photo.sample(surface, uv, level(0.95)).rgb;
}
